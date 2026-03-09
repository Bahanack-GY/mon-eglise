import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';
import 'secure_storage_service.dart';

/// WebSocket Service for Real-time Payment Status Updates
///
/// This service connects to the backend WebSocket server and provides
/// real-time updates when payment status changes, eliminating the need
/// for constant polling.
///
/// Usage:
/// ```dart
/// final wsService = PaymentWebSocketService();
/// await wsService.connect();
/// wsService.subscribeToPayment(transactionId, (update) {
///   print('Status: ${update['status']}');
/// });
/// ```
class PaymentWebSocketService {
  static final PaymentWebSocketService _instance =
      PaymentWebSocketService._internal();
  factory PaymentWebSocketService() => _instance;

  IO.Socket? _socket;
  final SecureStorageService _storage = SecureStorageService();
  final Map<String, Function(Map<String, dynamic>)> _listeners = {};
  bool _isConnecting = false;
  bool _isConnected = false;

  PaymentWebSocketService._internal();

  /// Initialize WebSocket connection
  Future<void> connect() async {
    if (_isConnected || _isConnecting) {
      if (kDebugMode) {
        debugPrint('🔌 WebSocket already connected or connecting');
      }
      return;
    }

    _isConnecting = true;

    try {
      final token = await _storage.getAccessToken();

      // Convert HTTP URL to WebSocket URL
      String wsUrl = AppConstants.baseUrl;
      if (wsUrl.startsWith('http://')) {
        wsUrl = wsUrl.replaceFirst('http://', 'ws://');
      } else if (wsUrl.startsWith('https://')) {
        wsUrl = wsUrl.replaceFirst('https://', 'wss://');
      }

      if (kDebugMode) {
        debugPrint('🔌 Connecting to WebSocket: $wsUrl/payments');
      }

      _socket = IO.io(
        '$wsUrl/payments',
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .setExtraHeaders({'Authorization': 'Bearer $token'})
            .setAuth({'token': token})
            .build(),
      );

      _socket!.onConnect((_) {
        _isConnected = true;
        _isConnecting = false;
        if (kDebugMode) {
          debugPrint('✅ WebSocket connected');
        }
      });

      _socket!.onDisconnect((_) {
        _isConnected = false;
        _isConnecting = false;
        if (kDebugMode) {
          debugPrint('❌ WebSocket disconnected');
        }
      });

      _socket!.onError((error) {
        _isConnecting = false;
        if (kDebugMode) {
          debugPrint('❌ WebSocket error: $error');
        }
      });

      _socket!.on('payment_status_update', (data) {
        if (kDebugMode) {
          debugPrint('📥 Payment status update: $data');
        }

        try {
          final updateData = Map<String, dynamic>.from(data as Map);
          final transactionId = updateData['transactionId'] as String?;

          if (transactionId != null && _listeners.containsKey(transactionId)) {
            _listeners[transactionId]!(updateData);
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('❌ Error processing payment update: $e');
          }
        }
      });

      _socket!.on('error', (data) {
        if (kDebugMode) {
          debugPrint('❌ WebSocket server error: $data');
        }
      });

      _socket!.connect();
    } catch (e) {
      _isConnecting = false;
      if (kDebugMode) {
        debugPrint('❌ Failed to connect to WebSocket: $e');
      }
      rethrow;
    }
  }

  /// Subscribe to payment updates for a specific transaction
  void subscribeToPayment(
    String transactionId,
    Function(Map<String, dynamic>) onUpdate,
  ) {
    // Store listener
    _listeners[transactionId] = onUpdate;

    // If not connected, connect first
    if (!_isConnected && _socket == null) {
      if (kDebugMode) {
        debugPrint('⚠️ WebSocket not connected, connecting...');
      }
      connect()
          .then((_) {
            _emitSubscription(transactionId);
          })
          .catchError((error) {
            if (kDebugMode) {
              debugPrint('❌ Failed to connect for subscription: $error');
            }
          });
    } else {
      _emitSubscription(transactionId);
    }
  }

  /// Emit subscription event to server
  void _emitSubscription(String transactionId) {
    if (_socket != null && _isConnected) {
      _socket!.emit('subscribe_payment', {'transactionId': transactionId});

      if (kDebugMode) {
        debugPrint('📡 Subscribed to payment: $transactionId');
      }

      // Listen for subscription confirmation (once)
      _socket!.once('subscribed', (data) {
        if (kDebugMode) {
          debugPrint('✅ Subscription confirmed: $data');
        }
      });
    }
  }

  /// Unsubscribe from payment updates
  void unsubscribeFromPayment(String transactionId) {
    _listeners.remove(transactionId);

    if (_socket != null && _isConnected) {
      _socket!.emit('unsubscribe_payment', {'transactionId': transactionId});

      if (kDebugMode) {
        debugPrint('🔕 Unsubscribed from payment: $transactionId');
      }
    }
  }

  /// Disconnect WebSocket
  void disconnect() {
    _socket?.disconnect();
    _listeners.clear();
    _isConnected = false;
    _isConnecting = false;

    if (kDebugMode) {
      debugPrint('🔌 WebSocket disconnected');
    }
  }

  /// Check if WebSocket is connected
  bool get isConnected => _isConnected && (_socket?.connected ?? false);

  /// Check if WebSocket is connecting
  bool get isConnecting => _isConnecting;

  /// Get active listeners count
  int get activeListeners => _listeners.length;

  /// Clear all listeners without disconnecting
  void clearListeners() {
    _listeners.clear();
  }
}



