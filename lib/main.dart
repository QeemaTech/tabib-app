import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tabib_app/core/app_services/sokect_io_service.dart';
import 'package:tabib_app/core/base_state/mybloc_observer.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:tabib_app/core/calls/call_background_handler.dart';
import 'package:tabib_app/core/calls/call_notification_tap_handler.dart';
import 'package:tabib_app/core/calls/callkit_event_handler.dart';
import 'package:tabib_app/core/calls/callkit_service.dart';
import 'package:tabib_app/core/calls/incoming_call_manager.dart';
import 'package:tabib_app/core/cache_helper/app_local_storage.dart';
import 'package:tabib_app/core/cache_helper/cached_user_role.dart';
import 'package:tabib_app/core/cache_helper/local_keys.dart';
import 'package:tabib_app/core/di/di.dart';
import 'package:tabib_app/core/routes/initial_app_route.dart';
import 'package:tabib_app/core/routes/routes.dart';
import 'package:tabib_app/core/services/fcm_service.dart';
import 'package:tabib_app/core/services/local_notification_service.dart';
import 'package:tabib_app/features/doctor_flow/auth/domain/repo/auth_repo.dart';
import 'package:tabib_app/features/patient_flow/auth/domain/repo/auth_repo.dart';
import 'package:tabib_app/tabib_app.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Background/killed: data-only call pushes -> native ringing UI.
  FirebaseMessaging.onBackgroundMessage(firebaseCallBackgroundHandler);
  // Killed: Decline on the native ringing UI -> REST reject.
  unawaited(FlutterCallkitIncoming.onBackgroundMessage(callkitBackgroundHandler));
  await EasyLocalization.ensureInitialized();
  Bloc.observer = MyBlocObserver();
  configureDependencies();
  // Rings on any screen when a call:incoming arrives (socket/FCM -> bus).
  getIt<IncomingCallManager>().start();
  getIt<CallkitEventHandler>().start();
  // Taps on iOS incoming-call / missed-call notifications.
  CallNotificationTapHandler.start();

  unawaited(() async {
    await LocalNotificationService.initLocalNotification();
    await FcmService.initFcmService();
  }());
  FcmService.listenForTokenRefresh((token) async {
    if (token.isEmpty) {
      return;
    }
    final accessToken = await AppLocalStorage.getSecuredString(
      key: LocalKeys.token,
    );
    if (accessToken.isEmpty) {
      return;
    }
    final role = CachedUserRole.uiRole;
    if (role == 'doctor' || role == 'doc') {
      await getIt<DoctorAuthRepo>().registerDevice();
      return;
    }
    await getIt<PatientAuthRepo>().registerDevice();
  });

  final initialAppRoute = await initRouteApp();
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('so')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      useOnlyLangCode: true,
      child: TabibApp(initialAppRoute: initialAppRoute),
    ),
  );

  if (initialAppRoute.route == AppRoutes.mainLayoutView) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // App launched by tapping Accept on the native ringing screen.
      unawaited(getIt<CallkitEventHandler>().handleLaunchAccept());
      unawaited(CallNotificationTapHandler.handleInitialMessage());
      unawaited(CallkitService.ensureFullScreenPermission());
    });
  }
}

Future<InitialAppRoute> initRouteApp() async {
  final token = await AppLocalStorage.getSecuredString(key: LocalKeys.token);
  if (token.isNotEmpty) {
    SocketIoService(token: token).connect();
    final savedRole = await AppLocalStorage.getSecuredString(
      key: LocalKeys.role,
    );
    final role = savedRole.isNotEmpty ? savedRole : 'user';
    CachedUserRole.uiRole = role;
    return InitialAppRoute(route: AppRoutes.mainLayoutView, role: role);
  }
  return const InitialAppRoute(route: AppRoutes.welcomeView);
}
