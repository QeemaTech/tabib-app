import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:tabib_app/core/calls/call_event_bus.dart';
import 'package:tabib_app/core/calls/models/call_event.dart';
import 'package:tabib_app/core/calls/models/call_event_type.dart';

class SocketIoService {
  static const String baseUrl = 'https://tabeeb.nodeteam.site';

  String token;
  IO.Socket? _socket;
  String? _activeConsultationId;

  static SocketIoService? _instance;

  bool get isConnected => _socket?.connected ?? false;

  String? get activeConsultationId => _activeConsultationId;

  SocketIoService._internal({required this.token});

  /// Returns the singleton. If it already exists with a different token
  /// (new login without logout, token refresh), the token is updated so the
  /// next [connect] uses it.
  factory SocketIoService({required String token}) {
    final existing = _instance;
    if (existing == null) {
      return _instance = SocketIoService._internal(token: token);
    }
    if (existing.token != token) existing.updateToken(token);
    return existing;
  }

  static SocketIoService get instance {
    assert(_instance != null, 'SocketIoService has not been initialized yet!');
    return _instance!;
  }

  static bool get isInitialized => _instance != null;

  static void close() {
    _instance?.disconnect();
  }

  VoidCallback? onConnect;
  VoidCallback? onDisconnect;
  void Function(dynamic error)? onError;
  void Function(Map<String, dynamic> payload)? onJoined;
  void Function(Map<String, dynamic> message)? onMessage;
  void Function(Map<String, dynamic> message)? onMessageSent;
  void Function(Map<String, dynamic> payload)? onMessageDelivered;
  void Function(Map<String, dynamic> payload)? onTyping;
  void Function(Map<String, dynamic> payload)? onRead;
  void Function(Map<String, dynamic> payload)? onReadAll;

  /// Opens the connection. Safe to call again: a previous socket is disposed
  /// first, so listeners are never registered twice (which would deliver every
  /// event twice).
  void connect() {
    try {
      final previous = _socket;
      _socket = null;
      if (previous != null) {
        previous.clearListeners();
        previous.disconnect();
        previous.dispose();
      }

      _socket = IO.io(
        baseUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth({'token': token})
            .setPath('/socket.io')
            .enableForceNew()
            .enableAutoConnect()
            .enableReconnection()
            .build(),
      );

      _registerListeners();
    } catch (e) {
      onError?.call(e.toString());
    }
  }

  void setActiveConsultation(String consultationId) {
    _activeConsultationId = consultationId;
  }

  void clearActiveConsultation() {
    _activeConsultationId = null;
  }

  void clearCallbacks() {
    onConnect = null;
    onDisconnect = null;
    onError = null;
    onJoined = null;
    onMessage = null;
    onMessageSent = null;
    onMessageDelivered = null;
    onTyping = null;
    onRead = null;
    onReadAll = null;
  }

  void _registerListeners() {
    final socket = _socket;
    if (socket == null) return;

    socket.onConnect((_) {
      if (kDebugMode) log('Socket Connected: ${socket.id}');
      final consultationId = _activeConsultationId;
      if (consultationId != null && consultationId.isNotEmpty) {
        joinChat(consultationId);
      }
      onConnect?.call();
    });

    socket.onDisconnect((_) {
      if (kDebugMode) log('Socket Disconnected');
      onDisconnect?.call();
    });

    socket.onConnectError((error) {
      if (kDebugMode) log('Socket Connect Error: $error');
      onError?.call(error);
    });

    socket.onError((error) {
      if (kDebugMode) log('Socket Error: $error');
      onError?.call(error);
    });

    socket.on('chat:joined', (payload) {
      if (payload is Map) {
        onJoined?.call(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('chat:sent', (message) {
      if (message is Map) {
        onMessageSent?.call(Map<String, dynamic>.from(message));
      }
    });

    socket.on('chat:message', (message) {
      if (message is Map) {
        onMessage?.call(Map<String, dynamic>.from(message));
      }
    });

    socket.on('chat:delivered', (payload) {
      if (payload is Map) {
        onMessageDelivered?.call(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('chat:typing', (payload) {
      if (payload is Map) {
        onTyping?.call(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('chat:read', (payload) {
      if (payload is Map) {
        onRead?.call(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('chat:readAll', (payload) {
      if (payload is Map) {
        onReadAll?.call(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('chat:error', (error) {
      onError?.call(error);
    });

    // Call signals go to CallEventBus, not to callback fields: several screens
    // listen at once, and clearCallbacks() (chat screens) must not remove them.
    for (final type in CallEventType.values) {
      final name = type.socketName;
      socket.on(name, (data) {
        if (data is! Map) return;
        final event = CallEvent.fromSocket(name, data);
        if (event != null) CallEventBus.instance.add(event);
      });
    }
  }

  /// Receiver declines a ringing call. Also call the REST fallback
  /// (`CallActions.rejectCall`): this emit is lost if the socket is down.
  void rejectCall(String callId) {
    _emit('call:reject', {'callId': callId});
  }

  /// Caller hangs up before an answer. Never use [rejectCall] for the caller.
  void cancelCall(String callId) {
    _emit('call:cancel', {'callId': callId});
  }

  void joinChat(String consultationId) {
    _emit('chat:join', {'consultationId': consultationId});
  }

  void sendMessage({
    required String consultationId,
    required String content,
    String? fileUrl,
    String? fileType,
    String? fileName,
    int? fileSize,
  }) {
    final payload = <String, dynamic>{
      'consultationId': consultationId,
      'content': content,
    };
    if (fileUrl != null) payload['fileUrl'] = fileUrl;
    if (fileType != null) payload['fileType'] = fileType;
    if (fileName != null) payload['fileName'] = fileName;
    if (fileSize != null) payload['fileSize'] = fileSize;
    _emit('chat:message', payload);
  }

  void sendTyping({required String consultationId, required bool isTyping}) {
    _emit('chat:typing', {
      'consultationId': consultationId,
      'isTyping': isTyping,
    });
  }

  void markAsRead({required String consultationId, required String messageId}) {
    _emit('chat:read', {
      'consultationId': consultationId,
      'messageId': messageId,
    });
  }

  void markAllAsRead(String consultationId) {
    _emit('chat:readAll', {'consultationId': consultationId});
  }

  void _emit(String event, dynamic data) {
    final socket = _socket;
    if (socket != null && socket.connected) {
      socket.emit(event, data);
    } else if (kDebugMode) {
      log('Attempted to emit "$event" while socket was disconnected.');
    }
  }

  void updateToken(String newToken) {
    token = newToken;
    _socket?.auth = {'token': newToken};
  }

  void disconnect() {
    try {
      clearActiveConsultation();
      clearCallbacks();
      _socket?.clearListeners();
      _socket?.disconnect();
      _socket?.dispose();
      _socket = null;
      _instance = null;
    } catch (e) {
      onError?.call(e.toString());
    }
  }
}
