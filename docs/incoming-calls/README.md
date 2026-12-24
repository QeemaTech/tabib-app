# Incoming Calls — Implementation Plan

Source spec: [FLUTTER-INCOMING-CALLS.md](../../FLUTTER-INCOMING-CALLS.md)

## Goal

When a doctor or patient starts a call, the other side's phone **rings**:
- App open → in-app ringing screen (via Socket.IO `call:incoming`).
- App in background / killed (Android) → full-screen native ringing UI (via FCM data-only).
- iOS killed → normal notification with sound (known Apple limit).

And the caller sees a proper **"Calling…"** state that reacts to accepted / rejected / timeout.

## Implementation status (2026-12-20)

All 7 phases are implemented. 26 unit/widget tests in `test/core/calls/` pass,
`flutter analyze` is clean on the new code, and an Android debug APK builds.
**Not yet verified on real devices** — run the QA matrix in Phase 7.

| Phase | Status | Main files |
|-------|--------|------------|
| 1 | ✅ | `lib/core/calls/models/` |
| 2 | ✅ | `core/calls/call_actions.dart`, both `calls` repos |
| 3 | ✅ | `core/calls/call_event_bus.dart`, `app_services/sokect_io_service.dart` |
| 4 | ✅ | `core/calls/incoming_call_manager.dart`, `core/calls/presentation/` |
| 5 | ✅ | both `video_call_view_model.dart` / `video_call_view.dart` |
| 6 | ✅ | `core/calls/callkit_service.dart`, `call_background_handler.dart`, `callkit_event_handler.dart` |
| 7 | ✅ | `core/calls/call_notification_tap_handler.dart`, `ios/Runner/Info.plist` |

### Differences from the plan

- **Android channel:** `flutter_callkit_incoming` always uses its own channel
  (`callkit_incoming_channel_id_v2`, id not configurable). Call pushes are
  data-only, so the server's `CALL_ANDROID_CHANNEL_ID` does not affect the
  ringing UI. `tabeeb_incoming_call` is still created for any call notification
  sent with a `notification` block.
- **Native ringing is Android-only.** iOS uses the in-app ringing screen while
  open, and the server's normal notification otherwise (tap → ringing screen if
  still ringing, else the notifications list).
- **Caller waiting tone** (Phase 5, optional) not added — needs a sound file.

### Open items

- Battery-optimisation prompt for Xiaomi/Huawei/Oppo (needs
  `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, restricted on Google Play).
- Decline from a killed app uses the stored access token without refresh; if it
  expired, the caller waits for the 45 s timeout instead of seeing "Declined".
- Somali strings (`so.json`, `callkit_service.dart`) need a native-speaker check.
- iOS real ringing (PushKit + VoIP) — see Phase 7 "Future".

## Where we are today (audit)

| Area | Current state | Gap |
|------|---------------|-----|
| Socket ([sokect_io_service.dart](../../lib/core/app_services/sokect_io_service.dart)) | Connects on app start, listens to `chat:*` only | No `call:*` listeners, no `call:reject` / `call:cancel` emits |
| FCM ([fcm_service.dart](../../lib/core/services/fcm_service.dart)) | `onMessage` shows local notif only if `message.notification != null` | Data-only call messages are **silently ignored**; no `onBackgroundMessage` |
| Local notifications ([local_notification_service.dart](../../lib/core/services/local_notification_service.dart)) | One default channel | No `tabeeb_incoming_call` channel |
| Calls feature (doctor + patient, duplicated) | `startCall` → Agora token → join | No ringing / waiting / reject / cancel states; no reject/cancel endpoints |
| Navigation | Named routes, no global `navigatorKey` | Can't open a ringing screen from a service |
| AndroidManifest | Agora + notification permissions | Missing `USE_FULL_SCREEN_INTENT`, `FOREGROUND_SERVICE`, `WAKE_LOCK` |
| Dependencies | `socket_io_client`, `firebase_messaging`, `agora_rtc_engine`, `flutter_local_notifications` | Need `flutter_callkit_incoming` (+ optionally a ringtone player) |

## Phases

Each phase is small, testable on its own, and explains **what / why / how** below.

| # | Phase | Result you can see |
|---|-------|--------------------|
| 1 | [Call event model & parser](#phase-1--call-event-model--parser) | One Dart model parses both Socket and FCM payloads |
| 2 | [Calls API: reject / cancel](#phase-2--calls-api-reject--cancel) | REST fallbacks available in the repo layer |
| 3 | [Socket call events + CallEventBus](#phase-3--socket-call-events--calleventbus) | Every `call:*` event arrives in one app-wide stream |
| 4 | [Incoming call manager + in-app ringing screen](#phase-4--incoming-call-manager--in-app-ringing-screen) | App open → phone rings, Accept/Decline work |
| 5 | [Caller side: "Calling…" state](#phase-5--caller-side-calling-state) | Caller waits, sees accepted / declined / no answer |
| 6 | [Android background ringing (FCM + CallKit)](#phase-6--android-background-ringing-fcm-data-only--callkit) | App closed → full-screen ringing on Android |
| 7 | [iOS fallback, missed calls, QA](#phase-7--ios-fallback-missed-calls--qa) | iOS behaves as spec'd; full test checklist passes |

### Why this order?

1. **Model first** — every later phase consumes it; getting parsing right once (incl. FCM's "all values are strings") avoids bugs in 3 places.
2. **API before UI** — the ringing screen needs reject/cancel to exist.
3. **Foreground before background** — Socket path is easy to debug with logs; background/killed state is the hardest part and reuses everything above.
4. **iOS + QA last** — iOS is a reduced-scope fallback, and QA needs everything wired.

## Architecture decision: shared `core/calls` module

Both doctor and patient **receive** calls, so incoming-call logic lives in a
role-agnostic place instead of being copied into both `features/*/calls` folders:

```text
lib/core/calls/
  models/call_event.dart            ← Phase 1
  call_event_bus.dart               ← Phase 3
  incoming_call_manager.dart        ← Phase 4
  call_ringtone_service.dart        ← Phase 4
  callkit_service.dart              ← Phase 6
  call_background_handler.dart      ← Phase 6
lib/core/calls/presentation/
  incoming_call_view.dart           ← Phase 4
```

The role-specific `features/{doctor,patient}_flow/calls` keep owning the **active
call screen** (Agora), and only gain reject/cancel + the caller "waiting" state.

## Server-side settings to confirm with backend

- `CALL_RING_TIMEOUT_SECONDS` (default 45)
- `CALL_ANDROID_CHANNEL_ID` = `tabeeb_incoming_call` — must match the app.
- `npx prisma db push` done on the deployed server (`answered_at` column).

---

## Phase 1 — Call Event Model & Parser

### What we build

A single, role-agnostic model for every call signal the server sends:

- `lib/core/calls/models/call_event_type.dart` — enum
  `incoming, accepted, rejected, cancelled, timeout, ended`
- `lib/core/calls/models/call_event.dart` — `CallEvent` (Equatable) with:
  `type, callId, appointmentId, channelName, callType (VOICE|VIDEO), callerUserId,
  callerName, callerAvatar, callerRole (DOCTOR|PATIENT), startedAt,
  ringTimeoutSeconds, expiresAt, reason`
- Two factories:
  - `CallEvent.fromSocket(String eventName, Map data)`
  - `CallEvent.fromFcm(Map<String, dynamic> data)` — reads event name from `data['event']`
  - both delegate to one private `_parse(...)`.

### Why

- The spec says the payload is **identical** on Socket and FCM → one parser, not two.
- **FCM turns every value into a string** (`"45"` not `45`). If we parse in
  several places, someone will forget `int.parse` and crash in the background
  isolate, where crashes are invisible. Centralising it removes that bug class.
- Background handlers (Phase 6) run in a **separate isolate** without DI/BLoC —
  the model must be plain Dart with no dependencies on `getIt`, context, etc.

### How

1. Create the enum with a mapper from both naming styles:
   `call:incoming` (socket / FCM `event`) and `call.incoming` (FCM `type`).
2. Tolerant helpers:
   ```dart
   int _int(Object? v, int fallback) =>
       v is int ? v : int.tryParse('$v') ?? fallback;
   DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v');
   String _str(Object? v) => v?.toString() ?? '';
   ```
3. Computed getters used by later phases:
   - `bool get isVideo => callType == 'VIDEO'`
   - `bool get isStopEvent` → cancelled / timeout / rejected / ended
   - `Duration get remainingRing` → `expiresAt - now`, clamped ≥ 0
     (fallback to `ringTimeoutSeconds` when `expiresAt` is missing).
4. `toMap()` so the event can be stored in CallKit `extra` and restored after the
   app is relaunched from a killed state (Phase 6).
5. Unit tests in `test/core/calls/call_event_test.dart`:
   - socket payload (ints) and FCM payload (strings) produce equal objects
   - missing `expiresAt` → uses `ringTimeoutSeconds`
   - unknown event name → returns `null` (never throws)

### Rules

- `callerName` is display-ready (already contains «د.») — **never** prepend a title.
- `channelName` comes only from the server — never generate one.
- Parsing must **never throw**; unknown/invalid → `null` and log.

### Done when

- `flutter test test/core/calls` passes.
- No feature code yet depends on it (that's Phase 3+).

---

## Phase 2 — Calls API: Reject / Cancel

### What we build

New REST endpoints wired through the existing Retrofit → DataSource → Repo layers,
for **both** doctor and patient flows:

| Endpoint | Used by | Purpose |
|----------|---------|---------|
| `POST /calls/{callId}/reject` | Receiver | Decline a ringing call |
| `POST /calls/{callId}/cancel` | Caller | Hang up before the other side answers |
| `POST /calls/appointment/{appointmentId}/start` *(exists)* | Receiver | **Accept** = same endpoint as start |
| `POST /calls/{callId}/end` *(exists)* | Both | End an answered call |

### Why

- The spec says REST must **always** be available as a fallback: when the app is
  in background showing the ringing UI, the socket is often disconnected, so
  `call:reject` over socket would be lost and the caller would keep waiting.
- There is **no new accept endpoint** — accepting is calling `startCall`; the
  server detects the second participant and emits `call:accepted`. So accept needs
  no API work, only correct navigation (Phase 4).

### How

1. [api_constant.dart](../../lib/core/api/api_constant.dart):
   ```dart
   static const String rejectCall = "/calls/{callId}/reject";
   static const String cancelCall = "/calls/{callId}/cancel";
   ```
   While here, fix `unregisterDevice = "auth/register-device"` → missing leading `/`.
2. [api_client.dart](../../lib/core/api/api_client.dart): add
   `rejectDoctorCall / rejectPatientCall / cancelDoctorCall / cancelPatientCall`
   (follow the existing `endCall` pattern; reuse the end-call response model if the
   server returns the same shape — confirm with backend).
3. Data source + repo (`features/{doctor,patient}_flow/calls/...`):
   `Future<Result<void>> rejectCall(String callId)` and `cancelCall(String callId)`.
4. Run `dart run build_runner build --delete-conflicting-outputs`.
5. Add a tiny role-agnostic facade for `core/calls` to use without knowing the role:
   ```dart
   // lib/core/calls/call_actions.dart
   Future<void> rejectCall(String callId)  // picks Doctor/Patient repo via CachedUserRole
   Future<void> cancelCall(String callId)
   ```

### Rules to encode

- Caller must use **cancel**, never reject (server returns `FORBIDDEN`).
- If the call was already answered, `cancel` behaves like `end` server-side —
  the client does not need special handling.
- Errors here are logged, never shown as blocking dialogs on a ringing screen.

### Done when

- Calling each new repo method against the dev server returns success
  (test with a call started from Postman / a second device).

---

## Phase 3 — Socket Call Events + CallEventBus

### What we build

1. `SocketIoService` listens to the 6 call events and can emit 2:
   - listen: `call:incoming, call:accepted, call:rejected, call:cancelled, call:timeout, call:ended`
   - emit: `call:reject {callId}`, `call:cancel {callId}`
2. `lib/core/calls/call_event_bus.dart` — a `@lazySingleton` with a
   `Stream<CallEvent>` (broadcast). **Both** Socket and FCM push into it.

### Why

- Today the socket only knows chat. Without these listeners `call:incoming`
  arrives and nobody hears it.
- The existing socket uses **single callback fields** (`onMessage = ...`). Each
  screen overwrites the previous one and `clearCallbacks()` wipes them. That's OK
  for one chat screen but wrong for calls, where the ringing manager, the active
  call screen and the caller's waiting screen all listen at the same time.
  A broadcast stream lets many listeners subscribe/unsubscribe safely.
- A single bus means the rest of the app doesn't care **which path** (Socket or
  FCM) delivered the event — and duplicates can be dropped in one place.

### How

1. In [sokect_io_service.dart](../../lib/core/app_services/sokect_io_service.dart)
   `_registerListeners()`:
   ```dart
   for (final name in const ['call:incoming','call:accepted','call:rejected',
                             'call:cancelled','call:timeout','call:ended']) {
     socket.on(name, (data) {
       if (data is Map) {
         final e = CallEvent.fromSocket(name, Map<String, dynamic>.from(data));
         if (e != null) CallEventBus.instance.add(e);
       }
     });
   }
   ```
   Do **not** put these in `clearCallbacks()` — they must survive chat screens
   closing.
2. Add `rejectCall(callId)` / `cancelCall(callId)` emit methods.
3. `CallEventBus`:
   - `add(CallEvent e)` — **dedupe** by `(callId, type)` for ~60s, because the same
     event arrives on both Socket and FCM when the app is open.
   - `Stream<CallEvent> get stream`
   - `Stream<CallEvent> forCall(String callId)` helper.
4. **Socket must be connected right after login**, not only on cold start.
   Today it's connected only in `initRouteApp()` ([main.dart](../../lib/main.dart)).
   Add `SocketIoService(token: ...).connect()` to the doctor + patient login
   success paths, and `SocketIoService.close()` on logout.
   (Note: `SocketIoService` is a factory singleton that keeps the **first** token —
   on re-login call `close()` first or use `updateToken()`.)
5. Remove or clearly mark the commented-out duplicate
   [core/services/socket_io_service.dart](../../lib/core/services/socket_io_service.dart)
   to avoid confusion about which one is live.

### Done when

- With the app open, starting a call from another device logs
  `CallEvent(incoming, callId=...)` once (not twice) from the bus.
- Logging out and in as a different user still receives events.

---

## Phase 4 — Incoming Call Manager + In-App Ringing Screen

### What we build

- `lib/core/calls/incoming_call_manager.dart` — listens to `CallEventBus`, owns
  "is something ringing right now?" state, starts/stops ringtone, opens/closes UI.
- `lib/core/calls/call_ringtone_service.dart` — loop ringtone + vibration.
- `lib/core/calls/presentation/incoming_call_view.dart` — full-screen UI:
  caller avatar, `callerName`, VOICE/VIDEO label, countdown, **Accept** / **Decline**.
- A global `navigatorKey` on `MaterialApp`.

### Why

- Ringing is **app-wide**: it must appear whatever screen the user is on
  (home, chat, settings). So it can't live inside one feature's cubit — it needs a
  long-lived manager plus a global navigator.
- The manager is the single source of truth for "current ringing call", which
  prevents bugs like two ringing screens or a ringtone that never stops.

### How

1. **navigatorKey** — in [tabib_app.dart](../../lib/tabib_app.dart):
   `MaterialApp(navigatorKey: AppNavigator.key, ...)`.
2. **Route** — add `AppRoutes.incomingCallView` and register it in the route
   generator for both roles.
3. **IncomingCallManager** (`@lazySingleton`, started once after login):
   ```text
   on incoming:
     if already ringing/in a call → (optional) auto-reject as busy; return
     save current = event
     start ringtone + local timer(event.remainingRing)
     push incomingCallView(event)
   on cancelled / timeout / ended for current.callId:
     stop ringtone, pop ringing screen, clear current
   local timer fires (server timeout missed):
     same as timeout locally (server is the source of truth)
   ```
4. **Accept**:
   - stop ringtone, pop ringing screen
   - `pushReplacement(AppRoutes.videoCallView, VideoCallArgs(appointmentId,
     callType, peerName: callerName))` — the existing call screen already calls
     `startCall` → which **is** the accept on the server. No new API.
   - Add `callId`/`channelName` to `VideoCallArgs` (optional fields) for logging.
5. **Decline**:
   - stop ringtone, pop screen
   - `socket.rejectCall(callId)`; if socket not connected → REST
     `rejectCall(callId)` (Phase 2). Simplest robust option: **always call REST**,
     socket emit is a bonus.
6. **Ringtone**: add `assets/sounds/ringtone.mp3` and a player
   (`audioplayers` or `flutter_ringtone_player` to use the system ringtone).
   Stop it in every exit path (accept, decline, cancel, timeout, dispose).
7. **Translations** (`ar/en/so`): `calls.incomingVideo`, `calls.incomingVoice`,
   `calls.accept`, `calls.decline`, `calls.missed`.
8. **Permissions** — request mic/camera on Accept (already handled by
   `agoraRtcService.ensurePermissions` inside the call screen).

### Edge cases

- User accepts at the same moment the server times out → server decides
  (conditional `updateMany`); if `startCall` fails, show "call ended" and pop.
- `call:incoming` while user is already in an Agora call → don't push a second
  screen.
- App resumed from background while ringing UI shown by CallKit (Phase 6) →
  manager must not open a duplicate Flutter screen (check `current.callId`).

### Done when

- App open on device B, device A starts a call → B rings within ~1s.
- B declines → A gets `call:rejected` (verified in Phase 5).
- A cancels → B's ringing stops immediately.
- Nobody answers → after 45s both stop; B gets one "missed call" notification.

---

## Phase 5 — Caller Side: "Calling…" State

### What we build

Extend the existing call cubits
([patient](../../lib/features/patient_flow/calls/presentation/view_model/video_call_view_model.dart),
doctor equivalent) with a **ringing/waiting** phase:

```text
connecting → ringing (waiting for peer) → inCall → ended
                    ├─ call:accepted   → inCall
                    ├─ call:rejected   → ended(reason: REJECTED)
                    ├─ call:timeout    → ended(reason: NO_ANSWER)
                    └─ user taps hangup → cancel (not end) → ended(CANCELLED)
```

### Why

- Today the caller joins Agora and just sees an empty remote view with no feedback
  on whether the other person is being rung, declined, or never answered.
- Hanging up before an answer must call **cancel**, not **end**: otherwise the
  receiver's phone keeps ringing until timeout, and the server can't mark it
  correctly.
- The caller joining Agora **while ringing** is fine (the token is already
  issued) — the remote video appears as soon as the peer accepts and joins.

### How

1. `VideoCallState`: add `CallPhase phase` (`connecting, ringing, inCall, ended`)
   and `String? endReason`.
2. After a successful `startCall` + Agora join:
   - if `session` says it was already answered / peer already in channel
     (e.g. receiver side) → `inCall`
   - else → `ringing` and subscribe `CallEventBus.forCall(callId)`.
   - Also treat Agora `onRemoteUserJoined` as `inCall` (covers missed socket event).
3. Event handling in the cubit:
   - `accepted` → `inCall`, stop waiting tone
   - `rejected` / `timeout` → leave Agora, `ended` with reason → show
     `call_ended_sheet` with a localized message ("Declined" / "No answer")
   - `ended` → existing end flow
4. Hang-up button:
   ```dart
   phase == ringing ? callActions.cancelCall(callId) : callsRepo.endCall(callId)
   ```
5. Waiting tone ("tuut… tuut…") — optional, reuse `CallRingtoneService` with a
   different asset.
6. UI: in `ringing`, show peer header + "Calling…/Ringing…" label instead of the
   remote video placeholder.
7. Do it for **both** doctor and patient cubits (they're duplicated; keep the
   change symmetric, or extract the shared state logic into a mixin in `core/calls`).

### Done when

- A calls B; B declines → A sees "Declined" and the screen closes.
- A calls B; B doesn't answer → after 45s A sees "No answer".
- A calls B, A hangs up at 5s → B stops ringing immediately.
- A calls B, B accepts → A's label switches to the timer/remote video.

---

## Phase 6 — Android Background Ringing (FCM data-only + CallKit)

### What we build

- `flutter_callkit_incoming` integration (native full-screen ringing UI, works on
  lock screen and when the app is killed).
- A top-level `@pragma('vm:entry-point')` FCM background handler.
- Foreground FCM handling for data-only messages.
- Cold-start handling: user tapped **Accept** while the app was dead.

### Why

- When the app is in background or killed, the socket is gone. The only thing
  that can wake the app is FCM. The server sends it **data-only** (no
  `notification` key) precisely so our code runs and can show a ringing UI —
  a `notification` message is drawn by the OS and our code never runs.
- A Flutter screen can't show itself over the lock screen from a killed state;
  a native full-screen-intent UI can. `flutter_callkit_incoming` gives us that on
  Android (and CallKit on iOS later) with one API.
- Currently [fcm_service.dart](../../lib/core/services/fcm_service.dart) ignores
  messages without `notification` → **all call pushes are dropped today**.

### How

1. **Dependencies**: `flutter_callkit_incoming` in `pubspec.yaml`.
2. **AndroidManifest** ([AndroidManifest.xml](../../android/app/src/main/AndroidManifest.xml)):
   ```xml
   <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT"/>
   <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
   <uses-permission android:name="android.permission.WAKE_LOCK"/>
   ```
   On Android 14+, full-screen intent must be granted by the user — use
   `FlutterCallkitIncoming.requestFullIntentPermission()` once after login.
3. **Channel**: create `tabeeb_incoming_call` with `Importance.max` + ringtone in
   `LocalNotificationService.initLocalNotification()`. Pass the same channel /
   ringtone to CallKit's `AndroidParams`. Must match server `CALL_ANDROID_CHANNEL_ID`.
4. **`lib/core/calls/call_background_handler.dart`** (top-level function):
   ```dart
   @pragma('vm:entry-point')
   Future<void> firebaseBackgroundHandler(RemoteMessage m) async {
     await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
     final e = CallEvent.fromFcm(m.data);
     if (e == null) return;
     if (e.type == CallEventType.incoming) {
       await CallkitService.showIncoming(e);          // stores e.toMap() in extra
     } else if (e.isStopEvent) {
       await CallkitService.end(e.callId);            // stop ringing UI
     }
   }
   ```
   Register in `main()` **before** `runApp`:
   `FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);`
   No `getIt`, no BLoC, no context in this isolate — only plain services.
5. **Foreground FCM** — in `FcmService.onMessage`: if `data['event']` starts with
   `call:` → `CallEventBus.add(CallEvent.fromFcm(...))` (the bus dedupes with the
   socket copy) and **return** before the regular-notification code.
6. **`CallkitService`** (`lib/core/calls/callkit_service.dart`):
   - `showIncoming(CallEvent)`: id = `callId`, `nameCaller` = `callerName`,
     `avatar`, `type` 0/1 voice/video, `duration` = remaining ring ms, `extra` = map.
   - `end(callId)`, `endAll()`.
   - Listen to `FlutterCallkitIncoming.onEvent`:
     - `actionCallAccept` → navigate to `videoCallView` with args from `extra`
     - `actionCallDecline` → **REST** `rejectCall(callId)` (socket likely dead)
     - `actionCallTimeout` → nothing (server sends `call:timeout` + missed notif)
7. **Cold start after Accept**: in `initRouteApp()` call
   `FlutterCallkitIncoming.activeCalls()`; if an accepted call exists, open the
   app straight into the call screen (after auth token is loaded).
8. **Foreground with CallKit**: decide one UI to avoid double ringing — recommended:
   use CallKit UI for **all** states (foreground too) and make Phase 4's Flutter
   screen the fallback, *or* keep the Flutter screen in foreground and CallKit only
   in background. Pick one in `IncomingCallManager` using
   `AppLifecycleState`.
9. **Battery optimisation** (Xiaomi/Huawei/Oppo): add a one-time prompt to
   whitelist the app; otherwise FCM may be delayed when killed.

### Done when (real device, release build)

- App **backgrounded** → call rings full-screen, Accept opens the call.
- App **killed** (swiped away) → same.
- Screen **locked** → rings over lock screen.
- Caller cancels while B's phone rings in background → ringing stops.
- Decline from lock screen → caller sees "Declined".

---

## Phase 7 — iOS Fallback, Missed Calls & QA

### What we build

1. iOS: handle the server's **regular** push ("Incoming video call — Dr. X is
   calling you") — tap opens the app and joins/rings correctly.
2. Missed-call notification (`type: call.missed`) opens the right place.
3. Full manual QA matrix + troubleshooting notes.

### Why

- Apple doesn't allow a normal background push to show a call screen; without
  **PushKit + VoIP certificate + CallKit** iOS cannot ring when killed. The server
  already sends iOS a normal notification instead. Our job is to make tapping it
  useful, not to fake ringing.
- ⚠️ We **must not** half-implement PushKit: if a VoIP push arrives and we don't
  report a CallKit call, iOS revokes the app's VoIP token. That's a separate,
  backend + mobile project (listed under "Future").

### How

### iOS
1. App open → socket path from Phase 3/4 works normally on iOS (Flutter ringing
   screen).
2. Notification tap (`FirebaseMessaging.onMessageOpenedApp` + `getInitialMessage`):
   - if `data.type == call.incoming` and `expiresAt` is still in the future →
     open `IncomingCallView` (Phase 4) so the user can accept.
   - if expired → open appointment / show "missed call" toast.
3. Ensure `Info.plist` has mic/camera usage strings and `UIBackgroundModes`
   includes `remote-notification` + `audio`.

### Missed calls
- `type: call.missed` arrives as a normal visible notification and is stored in
  the notification center → in the notifications list, map it to an icon + a tap
  that opens the related appointment (both doctor and patient notification
  features).

### QA matrix (both roles as caller and receiver)

| # | Receiver state | Action | Expected |
|---|---------------|--------|----------|
| 1 | Foreground | Accept | Both in call, caller label → in call |
| 2 | Foreground | Decline | Caller sees "Declined" |
| 3 | Foreground | Caller cancels | Ringing stops instantly |
| 4 | Foreground | No answer 45s | Both stop; 1 missed-call notif |
| 5 | Background (Android) | Accept | Full-screen ring → call |
| 6 | Killed (Android) | Accept | App cold-starts into call |
| 7 | Locked (Android) | Decline | Caller sees "Declined" |
| 8 | Killed (Android) | Caller cancels | Native ring UI disappears |
| 9 | Killed (iOS) | — | Normal notification with sound |
| 10 | Any | Socket off, Decline | REST reject still works |
| 11 | In another call | Incoming | No second ringing screen |
| 12 | FCM payload | — | `ringTimeoutSeconds: "45"` parsed OK |

### Troubleshooting (from the spec)
- No `call:incoming` at all → socket not connected after login (Phase 3 step 4).
- Socket yes, push no → device not registered (`POST /auth/register-device`) or
  Firebase not configured on server.
- Push yes, no full-screen (Android) → channel missing / not `max` /
  full-screen-intent permission denied.
- Ringing doesn't stop → stop events not handled in background handler.

### Future (out of scope)
- iOS real ringing: PushKit + VoIP cert + `voipToken` on `Device` + APNs path on
  backend + `flutter_callkit_incoming` iOS VoIP setup.

### Done when
- All QA rows pass on one real Android (preferably Xiaomi/Samsung) and one iPhone.
