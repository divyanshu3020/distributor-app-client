import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/utils/error_mapper.dart';

class DispatchService extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Step 1: Staff / Admin enters driver & vehicle info
  Future<bool> assignDispatchDetails({
    required String orderId,
    String? userId,
    String? orderNumber,
    required String driverName,
    required String driverPhone,
    required String vehicleNumber,
    required DateTime expectedArrival,
    String? dispatchNotes,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated) {
        await sb.orders.update({
          'driver_name': driverName,
          'driver_phone': driverPhone,
          'vehicle_number': vehicleNumber,
          'expected_arrival': expectedArrival.toIso8601String(),
          'dispatch_notes': dispatchNotes,
          'status': 'dispatched',
        }).eq('id', orderId);

        // Send targeted push notification to distributor
        try {
          await sb.client.functions.invoke('push-notifications', body: {
            'type': 'stage_update',
            'stage': 'dispatched',
            if (userId != null) 'userId': userId,
            'orderId': orderId,
            if (orderNumber != null) 'orderNumber': orderNumber,
            'driverName': driverName,
            'driverPhone': driverPhone,
            'vehicleNumber': vehicleNumber,
          });
        } catch (_) {}
      }
      return true;
    } catch (e) {
      debugPrint('Assign dispatch error: $e');
      _errorMessage = ErrorMapper.mapDispatchError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Step 3 & 4: Distributor taps "Acknowledge Arrival" -> backend sends OTP to driver's phone
  Future<Map<String, dynamic>?> acknowledgeArrivalAndSendOtp(
    String orderId, {
    String? driverPhone,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated) {
        final res = await sb.client.functions.invoke('send-delivery-otp', body: {
          'orderId': orderId,
        });

        if (res.status == 200) {
          return res.data as Map<String, dynamic>;
        } else {
          final rawErr = res.data?['error'] ?? 'Failed to send OTP';
          _errorMessage = ErrorMapper.mapDispatchError(rawErr);
          return null;
        }
      } else {
        // Mock demo simulation using real driver phone if present
        final masked = _maskPhone(driverPhone);
        return {
          'success': true,
          'message': 'Delivery OTP dispatched to driver ($masked).',
          'driverPhoneMasked': masked,
          'demoOtp': '123456',
        };
      }
    } catch (e) {
      debugPrint('Send delivery OTP error: $e');
      _errorMessage = ErrorMapper.mapDispatchError(e);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Step 5 & 6: Distributor enters OTP told verbally by driver -> verify and mark delivered
  Future<bool> verifyOtpAndCompleteDelivery({
    required String orderId,
    required String otp,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated) {
        final res = await sb.client.functions.invoke('verify-delivery-otp', body: {
          'orderId': orderId,
          'otp': otp.trim(),
        });

        if (res.status == 200) {
          return true;
        } else {
          final rawErr = res.data?['error'] ?? 'Invalid OTP';
          _errorMessage = ErrorMapper.mapDispatchError(rawErr);
          return false;
        }
      } else {
        // Mock demo simulation: accept '123456' or any 6 digits in demo mode
        if (otp.trim().length == 6) {
          return true;
        } else {
          _errorMessage = 'Please enter the 6-digit code shared by the driver.';
          return false;
        }
      }
    } catch (e) {
      debugPrint('Verify delivery OTP error: $e');
      _errorMessage = ErrorMapper.mapDispatchError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _maskPhone(String? phone) {
    if (phone == null || phone.trim().length < 6) return '+91 98*** **321';
    final trimmed = phone.trim();
    return '${trimmed.substring(0, 6)}***${trimmed.substring(trimmed.length - 3)}';
  }
}
