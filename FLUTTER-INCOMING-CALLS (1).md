# Flutter — المكالمات الواردة والرنين

دليل ربط **شاشة المكالمة الواردة** (الرنين) في تطبيق المريض/الطبيب مع Tabeeb Backend.

- **Socket.IO:** حدث لحظي `call:incoming` — يعمل والتطبيق في المقدمة.
- **FCM data-only:** يوقظ التطبيق في الخلفية ليعرض شاشة رنين كاملة.

> المكالمة نفسها (الصوت/الفيديو) عبر **Agora** — راجع [FLUTTER-CONSULTATION-FLOW.md](./FLUTTER-CONSULTATION-FLOW.md) §3
> الإشعارات العامة: [FLUTTER-NOTIFICATIONS.md](./FLUTTER-NOTIFICATIONS.md)
> اتصال Socket المشترك: [FLUTTER-SOCKET-IO.md](./FLUTTER-SOCKET-IO.md)

---

## 1. المشكلة التي يحلّها هذا النظام

قبل هذا التحديث، عند بدء مكالمة كان السيرفر يرسل `call:peer-joined` إلى غرفة
`call:{channelName}` — **وهي غرفة لم ينضم إليها الطرف المستقبِل بعد**. النتيجة:
الطرف الآخر لا يصله أي شيء إطلاقاً، ويجب على الطرفين فتح التطبيق والدخول يدوياً
قبل أن يرى أحدهما الآخر.

الآن يُخطَر المستقبِل على **مسارين في نفس اللحظة**:

| المسار | متى يعمل | الغرض |
|--------|----------|--------|
| **Socket.IO** على غرفة `user:{userId}` | التطبيق مفتوح | إشعار فوري |
| **FCM data-only** (بدون `notification`) | التطبيق في الخلفية أو مغلق | إيقاظ التطبيق لعرض شاشة الرنين |

> ⚠️ **لماذا data-only؟** رسالة FCM التي تحتوي مفتاح `notification` يتولّاها **نظام التشغيل**
> ويعرضها في شريط الإشعارات، **ولا يُنفَّذ أي كود من التطبيق** وهو في الخلفية — أي أن
> شاشة الرنين تصبح مستحيلة. لذلك رسائل المكالمات تُرسَل **بدون** هذا المفتاح إطلاقاً،
> مع `priority: high` و `ttl: 0`.

---

## 2. الأحداث

| الحدث | إلى | المطلوب في التطبيق |
|-------|-----|---------------------|
| `call:incoming` | المستقبِل | **ابدأ الرنين** واعرض شاشة المكالمة الواردة |
| `call:accepted` | المتصل | الطرف الآخر ردّ — أوقف نغمة الانتظار وافتح شاشة المكالمة |
| `call:rejected` | المتصل | **أغلق الشاشة** — `reason: "REJECTED"` |
| `call:cancelled` | المستقبِل | **أوقف الرنين** — `reason: "CANCELLED"` |
| `call:timeout` | **الطرفان** | **أوقف الرنين** — `reason: "NO_ANSWER"` |

كل الأحداث تصل عبر **المسارين** (Socket + FCM). أحداث الإيقاف الأربعة تُرسَل كـ
**data صامتة** — لا تُنشئ إشعاراً مرئياً، لأن وظيفتها الوحيدة إغلاق واجهة رنين قد
تكون معروضة على جهاز لا يملك اتصال Socket حيّاً.

---

## 3. الـ Payload

**نفس الشكل بالضبط في Socket و FCM**، لتستخدم parser واحداً للاثنين:

```json
{
  "type": "call.incoming",
  "callId": "uuid",
  "appointmentId": "uuid",
  "channelName": "tabeeb_xxx",
  "callType": "VIDEO",
  "callerUserId": "uuid",
  "callerName": "د. أحمد علي",
  "callerAvatar": "https://...",
  "callerRole": "DOCTOR",
  "startedAt": "2026-12-16T10:00:00.000Z",
  "ringTimeoutSeconds": 45,
  "expiresAt": "2026-12-16T10:00:45.000Z"
}
```

| الحقل | الاستخدام |
|-------|-----------|
| `callId` | مطلوب في الرفض والإلغاء |
| `channelName` | اسم قناة Agora — **لا تولّده بنفسك** |
| `callType` | `VOICE` أو `VIDEO` — يحدد شكل الشاشة |
| `callerName` | جاهز للعرض، ويتضمّن «د.» للأطباء — **لا تضف اللقب مرة أخرى** |
| `callerRole` | `DOCTOR` أو `PATIENT` |
| `expiresAt` | متى يتوقف الرنين تلقائياً |

> ⚠️ **FCM يحوّل كل القيم إلى نصوص.** في رسالة الـ push تصل `ringTimeoutSeconds`
> كـ `"45"` وليس `45`. استخدم `int.parse()`. في Socket تصل رقماً عادياً.
> حقل `event` يُضاف في رسائل FCM فقط ويحمل اسم الحدث.

---

## 4. التسلسل الكامل

```text
المتصل                          السيرفر                        المستقبِل
  │                                │                                │
  ├─ POST /calls/appointment/{id}/start ──────────────────────────▶ │
  │   (أو call:join عبر Socket)    │                                │
  │ ◀── call:joined + Agora token ─┤                                │
  │                                ├─ call:incoming (Socket) ─────▶ │  ← يبدأ الرنين
  │                                ├─ FCM data-only ──────────────▶ │
  │                                │                                │
  │                                │ ◀─ POST .../start (قبول) ──────┤
  │ ◀── call:accepted ─────────────┤                                │
  │                                │                                │
  │ ══════════ المكالمة عبر Agora على نفس channelName ═════════════ │
  │                                │                                │
  │ ─ POST /calls/{callId}/end ───▶│── call:ended ────────────────▶ │
```

---

## 4.1 نداء البدء — الطلب والرد الكامل

هذا هو النداء الوحيد الذي يبدأ المكالمة **ويردّ عليها**، وردّه يحمل كل ما يحتاجه
التطبيق للانضمام إلى قناة Agora.

### الطلب

```http
POST /api/v1/calls/appointment/{appointmentId}/start
Authorization: Bearer <token>
Content-Type: application/json

{ "type": "VOICE" }
```

الحقل يُقبل باسمين: **`type`** أو **`callType`** — كلاهما يعمل، والقيم `VOICE` أو
`VIDEO`. إن لم تُرسل أيّاً منهما فالافتراضي `VIDEO`.

### الرد الناجح — `201`

```jsonc
{
  "success": true,
  "data": {
    "id": "58b15bcf-9852-42a7-b5cd-f0e8955ad45c",   // callId
    "appointmentId": "e17b5b62-1d71-45a3-b5d2-a49f68530dc9",
    "channelName": "call_58b15bcf-9852-42a7-b5cd-f0e8955ad45c",
    "callType": "VOICE",
    "status": "ACTIVE",
    "startedAt": "2026-12-24T10:12:10.614Z",
    "endedAt": null,
    "durationSeconds": null,

    // ↓ بيانات الانضمام إلى Agora
    "rtcProvider": "AGORA",
    "appId": "60dd3248a85f4709aa87bc820ebbc4d0",
    "token": "007eJxTYGDYsy/QgfH486uLHGRmeX9mmbqtsm5G1WolmZJNglvsvsxTYDAzSEkxNjKxSLQwTTMxN7BMTLQwT0q2MDJITUpKNkkx+PVeJ5vrn072hiNWzIwMjAwsDIwMIMAEJpnBJAuY1GRITszJiTe1SDI0TUpO07W0MDXSNTFKNNdNMk1O0U0zSLWwNDVNTDExTWZlMDe2sLQEAMx9K1k=",
    "uid": 73899,
    "expiresAt": 1798110730,

    "remainingSeconds": 3600
  }
}
```

| الحقل | الاستخدام في التطبيق |
|-------|----------------------|
| `channelName` | اسم قناة Agora — **الطرفان يستخدمان نفس القيمة** |
| `appId` | Agora App ID |
| `token` | توكن Agora الخاص بهذا المستخدم وهذه القناة فقط |
| `uid` | معرّف المستخدم الرقمي داخل Agora — مُولَّد من الـ userId |
| `expiresAt` | انتهاء صلاحية التوكن (**Unix seconds**، وليس ISO) |
| `remainingSeconds` | ما تبقّى من رصيد مدة المكالمة لهذا الموعد |
| `id` | الـ `callId` المستخدم في `/end` و `/reject` و `/cancel` |

> ⚠️ إن كان `token` يساوي `null` فإعدادات Agora غير مضبوطة على السيرفر
> (`AGORA_APP_ID` / `AGORA_APP_CERTIFICATE`). النداء ينجح لكن الانضمام سيفشل.

### الأخطاء المتوقّعة

| HTTP | code | المعنى وما يفعله التطبيق |
|------|------|--------------------------|
| `404` | `NF_001` | الموعد غير موجود |
| `403` | `AUTH_403` | المستخدم ليس طرفاً في هذا الموعد |
| `400` | `APT_003` | `الموعد غير نشط` — الحالة ليست `CONFIRMED` ولا `IN_PROGRESS` |
| `400` | `APT_003` | `يجب تأكيد الموعد وإتمام الدفع أولاً` — **لا توجد دفعة `COMPLETED`** |
| `400` | `APT_003` | `نافذة المكالمة غير متاحة أو انتهت المدة` — خارج وقت الجلسة أو نفد الرصيد |
| `422` | `VAL_001` | قيمة `type` ليست `VOICE` أو `VIDEO` |

**نافذة المكالمة** تفتح قبل `sessionStartsAt` بـ **15 دقيقة** وتُغلق بانتهاء
`durationCallMinutes`. قبل ذلك النداء مرفوض حتى لو كان الموعد مؤكّداً ومدفوعاً —
فلا تُظهر زر الاتصال خارج النافذة. القيم جاهزة في `accessWindows` ضمن تفاصيل الموعد.

---

## 5. الرد على المكالمة

**لا يوجد endpoint جديد للقبول.** استدعِ **نفس** endpoint البدء — سيُرجع لك Agora
token الخاص بك، ويُعلم المتصل تلقائياً بـ `call:accepted`:

```text
POST /calls/appointment/{appointmentId}/start
{ "callType": "VIDEO" }
```

السيرفر يتعرّف على أن الطرف الداخل ليس صاحب المكالمة، فيسجّل الرد ويوقف مهلة الرنين.

---

## 6. الرفض والإلغاء

| الحالة | Socket | REST (احتياطي) |
|--------|--------|----------------|
| المستقبِل يرفض | `call:reject` `{ callId }` | `POST /calls/{callId}/reject` |
| المتصل يلغي قبل الرد | `call:cancel` `{ callId }` | `POST /calls/{callId}/cancel` |

> استخدم REST **دائماً كخطة بديلة** — الرفض يجب أن يعمل حتى لو انقطع الـ Socket،
> وهذه حالة شائعة عندما يكون التطبيق في الخلفية يعرض شاشة الرنين.

**قواعد مهمة:**
- المتصل **لا يستطيع** استخدام `reject` على مكالمته (يُرفض بـ `FORBIDDEN`) — استخدم `cancel`.
- إذا كانت المكالمة قد **رُدّ عليها بالفعل**، فـ `cancel` يتحوّل تلقائياً إلى إنهاء عادي.
- كلا الطرفين يمكنه الإنهاء بعد الرد عبر `POST /calls/{callId}/end`.

---

## 7. مهلة الرنين

بعد `ringTimeoutSeconds` (افتراضي **45 ثانية**) بدون رد، السيرفر:

1. يضع حالة المكالمة `MISSED`
2. يرسل `call:timeout` **للطرفين**
3. يحفظ إشعار **«مكالمة فائتة»** للمستقبِل في مركز الإشعارات (`type: "call.missed"`)

المكالمة الفائتة تُنتج **إشعاراً مرئياً واحداً فقط** — أحداث الإيقاف صامتة حتى لا
يصل للمستخدم إشعاران عن نفس المكالمة.

---

## 8. المطلوب في تطبيق Flutter

### أندرويد — رنين حقيقي في الخلفية ✅

**١. صلاحيات في `AndroidManifest.xml`:**
```xml
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
```

**٢. قناة إشعارات مخصّصة** باسم يطابق إعداد السيرفر:
```text
channelId : tabeeb_incoming_call
importance: max
sound     : نغمة رنين
```
> الاسم قابل للضبط من السيرفر عبر `CALL_ANDROID_CHANNEL_ID` — تأكد من تطابقه.

**٣. استقبال الرسالة في الخلفية:**
```dart
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  final data = message.data;
  if (data['event'] != 'call:incoming') {
    // أحداث الإيقاف: أغلق شاشة الرنين إن كانت معروضة
    return;
  }
  // اعرض شاشة المكالمة الواردة (full-screen intent)
}

FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
```

**٤. يُنصَح بمكتبة** `flutter_callkit_incoming` لإدارة شاشة الرنين على المنصتين.

**٥. تسجيل الجهاز** بعد تسجيل الدخول — وإلا لن يصل أي push:
```text
POST /auth/register-device
{ "fcmToken": "...", "platform": "ANDROID" }
```

### iOS — ⛔ حدّ معروف

> **iOS لن يرنّ والتطبيق مغلق.** آبل لا تسمح لرسالة push في الخلفية بعرض شاشة
> مكالمة، وتقوم بتأجيلها أو خنقها أو إسقاطها تماماً.

لذلك يرسل السيرفر لأجهزة iOS **إشعاراً عادياً بصوت** («مكالمة فيديو واردة — د. أحمد
يتصل بك الآن») بدلاً من رسالة data. المستخدم يعرف أن هناك مكالمة، لكن بدون شاشة رنين.

**الرنين الحقيقي على iOS يتطلّب (غير منفَّذ بعد):**
- **PushKit + CallKit**
- شهادة **VoIP** منفصلة من Apple Developer
- عمود `voipToken` في جدول `Device` ومسار إرسال منفصل عبر APNs مباشرة

⚠️ تحذير من آبل: إذا أُرسلت رسالة VoIP ولم تُعرَض شاشة مكالمة عبر CallKit فعلياً،
يوقف النظام توكن التطبيق. يجب تنفيذ طرف الموبايل بشكل صحيح قبل تفعيل هذا المسار.

---

## 9. إعدادات السيرفر

### ⚠️ مطلوب عند النشر: عمود `answered_at`

هذه الميزة أضافت العمود `call_sessions.answered_at`. **نشر الكود وحده لا يكفي** —
إن لم تُطبَّق الـ schema على قاعدة البيانات، فإن `callSession.create` تفشل وكل محاولة
لبدء مكالمة تُرجع `500 / SRV_001 / خطأ في الخادم` بلا أي تفصيل.

المشروع لا يملك مجلد `prisma/migrations`؛ يستخدم `db push`. لذلك
`prisma migrate deploy` يطبع **«No pending migrations to apply»** ولا يفعل شيئاً —
رسالة مضلّلة لا تعني أن القاعدة محدّثة.

```bash
cd <repo>/backend          # من مجلد backend تحديداً، وإلا سحب npx نسخة prisma خاطئة
npx prisma migrate diff \
  --from-url "$DATABASE_URL" \
  --to-schema-datamodel prisma/schema.prisma --script   # اعرض التغيير أولاً
npx prisma db push
pm2 restart all
```

للتحقق: `node scripts/prod-readiness-check.js`

```bash
# مهلة الرنين بالثواني قبل اعتبار المكالمة فائتة
CALL_RING_TIMEOUT_SECONDS=45

# قناة إشعارات أندرويد — يجب أن ينشئها التطبيق بنفس الاسم
CALL_ANDROID_CHANNEL_ID=tabeeb_incoming_call
```

كلاهما اختياري وله قيمة افتراضية معقولة.

---

## 10. أخطاء شائعة

| العرض | السبب المحتمل | الحل |
|--------|----------------|------|
| لا يصل `call:incoming` إطلاقاً | التطبيق لم يفتح Socket بعد تسجيل الدخول | افتح Socket مباشرة بعد الـ login وأبقِه مفتوحاً |
| يصل عبر Socket فقط وليس push | `fcmToken` غير مسجّل، أو Firebase غير مضبوط على السيرفر | `POST /auth/register-device` + تحقق من لوج `Firebase Admin initialized for FCM` |
| يصل الـ push لكن بدون شاشة رنين (أندرويد) | القناة غير منشأة أو `importance` ليست `max`، أو صلاحية full-screen intent ناقصة | راجع §8 |
| الرنين لا يتوقف عند الإلغاء | التطبيق لا يستمع لأحداث الإيقاف في الخلفية | عالج `call:cancelled` و `call:timeout` داخل `onBackgroundMessage` |
| iOS لا يرنّ | **حدّ معروف** وليس عطلاً | راجع §8 — يتطلّب PushKit |
| `ringTimeoutSeconds` يسبب خطأ نوع | وصلت كنص `"45"` من FCM | `int.parse()` |
| `FORBIDDEN` عند الرفض | المتصل حاول رفض مكالمته | استخدم `cancel` بدل `reject` |
| المكالمة تُعلَّم فائتة رغم الرد | إعادة تشغيل السيرفر أثناء الرنين | مؤقت الرنين في الذاكرة — الحالة في الداتابيز هي المرجع |

---

## 11. ملاحظات للمطوّرين على الباكند

- طبقة الإرسال في [`src/socket/call.realtime.js`](../backend/src/socket/call.realtime.js) — **لا شيء فيها يُسمح له برمي استثناء**: فشل إشعار يجب ألا يكسر مكالمة تعمل.
- `io.to()` **معاد تعريفه** في [`src/socket/index.js`](../backend/src/socket/index.js) ويُتيح `emit` فقط — لا تستدعِ أي دالة غرفة أخرى على الكائن الذي يُرجعه.
- الرد ومهلة الرنين يتنافسان على نفس الصف، وكلاهما يطالب به عبر `updateMany` مشروط
  (`status: ACTIVE, answeredAt: null`) — الأول فقط يفوز، فلا تُسجَّل مكالمة مردود عليها كفائتة.
- `sendPushToUser` **متوافق مع الخلف**: صيغته بمعاملين لم تتغيّر، وكل المستدعين الحاليين
  ما زالوا يرسلون إشعاراً عادياً.
