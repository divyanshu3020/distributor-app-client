import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/utils/error_mapper.dart';
import '../models/user_profile.dart';

class AuthService extends ChangeNotifier {
  static const String _demoProfilePrefix = 'bhagwati_demo_profile_';

  UserProfile? _currentProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get currentProfile => _currentProfile;
  bool get isAuthenticated => _currentProfile != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthService() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    final sb = SupabaseService.instance;
    if (sb.isInitialized && sb.currentUser != null) {
      await fetchProfile(sb.currentUser!.id);
    } else {
      await _setDemoUser('distributor');
    }
  }

  UserProfile _defaultDemoProfile(String role) {
    if (role == 'super_admin') {
      return UserProfile(
        id: '00000000-0000-0000-0000-000000000001',
        email: 'owner@bhagwatiplastics.com',
        fullName: 'Rajesh Sharma (Owner)',
        phone: '+91 98765 00001',
        role: 'super_admin',
        businessName: 'Bhagwati Plastic Manufacturing HQ',
        address: 'Plot 42, Industrial Area Phase 2',
        createdAt: DateTime.now(),
      );
    } else if (role == 'staff') {
      return UserProfile(
        id: '00000000-0000-0000-0000-000000000002',
        email: 'staff@bhagwatiplastics.com',
        fullName: 'Amit Verma (Plant Accountant)',
        phone: '+91 98765 00002',
        role: 'staff',
        businessName: 'Bhagwati Plastics Plant Operations',
        address: 'Dispatch Bay 3, Factory Yard',
        createdAt: DateTime.now(),
      );
    } else {
      return UserProfile(
        id: '00000000-0000-0000-0000-000000000003',
        email: 'distributor@shreetraders.com',
        fullName: 'Sunil Kumar',
        phone: '+91 98765 00003',
        role: 'distributor',
        businessName: 'Shree Plastics Wholesale & Distribution',
        gstNumber: '07AAAAA1234A1Z1',
        address: 'Shop 14, Wholesale Market, Ring Road',
        createdAt: DateTime.now(),
      );
    }
  }

  Future<void> _setDemoUser(String role) async {
    UserProfile profile = _defaultDemoProfile(role);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('$_demoProfilePrefix$role');
      if (saved != null && saved.isNotEmpty) {
        profile = UserProfile.fromJson(Map<String, dynamic>.from(jsonDecode(saved) as Map));
      }
    } catch (e) {
      debugPrint('Demo profile restore note: $e');
    }
    _currentProfile = profile;
    notifyListeners();
  }

  Future<void> fetchProfile(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      final response = await sb.profiles.select().eq('id', userId).single();
      _currentProfile = UserProfile.fromJson(response);
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      _errorMessage = ErrorMapper.mapAuthError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String businessName,
    required String email,
    String? phone,
    String? gstNumber,
    String? address,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    if (_currentProfile == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final trimmedName = fullName.trim();
    final trimmedBusiness = businessName.trim();
    final trimmedEmail = email.trim();
    final trimmedPhone = phone?.trim();
    final trimmedGst = gstNumber?.trim().toUpperCase();
    final trimmedAddress = address?.trim();
    final resolvedAvatar = clearAvatar ? null : (avatarUrl?.trim().isEmpty ?? true ? null : avatarUrl!.trim());

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated) {
        await sb.profiles.update({
          'full_name': trimmedName,
          'business_name': trimmedBusiness,
          'email': trimmedEmail,
          'phone': trimmedPhone,
          'gst_number': trimmedGst,
          'address': trimmedAddress,
          'avatar_url': resolvedAvatar,
        }).eq('id', _currentProfile!.id);
      }

      final updated = _currentProfile!.copyWith(
        fullName: trimmedName,
        businessName: trimmedBusiness,
        email: trimmedEmail,
        phone: trimmedPhone,
        gstNumber: trimmedGst,
        address: trimmedAddress,
        avatarUrl: resolvedAvatar,
        clearAvatar: clearAvatar,
      );
      _currentProfile = updated;

      if (!sb.isAuthenticated) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            '$_demoProfilePrefix${updated.role}',
            jsonEncode(updated.toJson()),
          );
        } catch (e) {
          debugPrint('Demo profile save note: $e');
        }
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Update profile error: $e');
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized) {
        final authRes = await sb.client.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        if (authRes.user != null) {
          await fetchProfile(authRes.user!.id);
          return true;
        }
      } else {
        if (email.contains('admin') || email.contains('owner')) {
          await _setDemoUser('super_admin');
        } else if (email.contains('staff') || email.contains('accountant')) {
          await _setDemoUser('staff');
        } else {
          await _setDemoUser('distributor');
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Auth sign-in error: $e');
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void switchDemoRole(String role) {
    _setDemoUser(role);
  }

  Future<void> signOut() async {
    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized) {
        await sb.client.auth.signOut();
      }
    } catch (_) {}
    _currentProfile = null;
    notifyListeners();
  }
}
