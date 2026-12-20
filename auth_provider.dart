import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../core/storage/local_storage.dart';
import '../models/user_model.dart';

enum AuthState { idle, loading, success, error }

class AuthProvider extends ChangeNotifier {
  AuthState _state = AuthState.idle;
  String? _error;
  AuthResponse? _lastAuth;
  UserModel? _currentUser;

  AuthState get state => _state;
  String? get error => _error;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _lastAuth != null || _currentUser != null;

  Future<AuthResponse?> registerFarmer({
    required String fullName,
    required String mobile,
    required String village,
    required String district,
    required String state,
    required String password,
    required String confirmPassword,
    required String languagePref,
    double? lat,
    double? lon,
  }) async {
    _setState(AuthState.loading);
    try {
      final body = {
        "full_name": fullName,
        "mobile_number": mobile,
        "village": village,
        "district": district,
        "state": state,
        "password": password,
        "confirm_password": confirmPassword,
        "language_pref": languagePref,
        if (lat != null) "latitude": lat,
        if (lon != null) "longitude": lon,
      };
      final json = await ApiClient.post(ApiConstants.registerFarmer, body, auth: false);
      final authResp = AuthResponse.fromJson(json);
      await _saveSession(authResp);
      _lastAuth = authResp;
      _setState(AuthState.success);
      return authResp;
    } on ApiException catch (e) {
      _setError(e.message);
      return null;
    }
  }

  Future<AuthResponse?> registerBuyer({
    required String buyerName,
    required String mobile,
    required String village,
    required String district,
    required String state,
    required String businessType,
    required String password,
    required String confirmPassword,
    required String languagePref,
    double? lat,
    double? lon,
  }) async {
    _setState(AuthState.loading);
    try {
      final body = {
        "buyer_name": buyerName,
        "mobile_number": mobile,
        "village": village,
        "district": district,
        "state": state,
        "business_type": businessType,
        "password": password,
        "confirm_password": confirmPassword,
        "language_pref": languagePref,
        if (lat != null) "latitude": lat,
        if (lon != null) "longitude": lon,
      };
      final json = await ApiClient.post(ApiConstants.registerBuyer, body, auth: false);
      final authResp = AuthResponse.fromJson(json);
      await _saveSession(authResp);
      _lastAuth = authResp;
      _setState(AuthState.success);
      return authResp;
    } on ApiException catch (e) {
      _setError(e.message);
      return null;
    }
  }

  Future<AuthResponse?> login(String mobile, String password) async {
    _setState(AuthState.loading);
    try {
      final json = await ApiClient.post(
          ApiConstants.login, {"mobile_number": mobile, "password": password},
          auth: false);
      final authResp = AuthResponse.fromJson(json);
      await _saveSession(authResp);
      _lastAuth = authResp;
      _setState(AuthState.success);
      return authResp;
    } on ApiException catch (e) {
      _setError(e.message);
      return null;
    }
  }

  Future<bool> requestOtp(String mobile) async {
    _setState(AuthState.loading);
    try {
      await ApiClient.post(ApiConstants.otpRequest, {"mobile_number": mobile}, auth: false);
      _setState(AuthState.success);
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    }
  }

  Future<bool> verifyOtp(String mobile, String otp) async {
    _setState(AuthState.loading);
    try {
      await ApiClient.post(
          ApiConstants.otpVerify, {"mobile_number": mobile, "otp_code": otp},
          auth: false);
      _setState(AuthState.success);
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    }
  }

  Future<bool> forgotPassword(String mobile, String otp, String newPass, String confirm) async {
    _setState(AuthState.loading);
    try {
      await ApiClient.post(ApiConstants.forgotPassword, {
        "mobile_number": mobile,
        "otp_code": otp,
        "new_password": newPass,
        "confirm_password": confirm,
      }, auth: false);
      _setState(AuthState.success);
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    }
  }

  Future<void> updateLanguage(String langCode) async {
    try {
      await ApiClient.put(ApiConstants.updateLanguage, {"language_pref": langCode});
      await LocalStorage.saveLanguagePref(langCode);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      await ApiClient.post(ApiConstants.logout, {});
    } catch (_) {}
    await LocalStorage.clearSession();
    _lastAuth = null;
    _currentUser = null;
    _setState(AuthState.idle);
  }

  Future<void> _saveSession(AuthResponse resp) async {
    await LocalStorage.saveAuthSession(
      token: resp.accessToken,
      role: resp.role,
      userId: resp.userId,
      name: resp.name,
      languagePref: resp.languagePref,
      village: resp.village,
      district: resp.district,
      state: resp.state,
    );
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setState(AuthState s) {
    _state = s;
    if (s != AuthState.error) _error = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _state = AuthState.error;
    _error = msg;
    notifyListeners();
  }
}
