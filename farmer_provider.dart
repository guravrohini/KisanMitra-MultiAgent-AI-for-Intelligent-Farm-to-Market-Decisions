import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../models/crop_model.dart';
import '../models/market_model.dart';

class FarmerProvider extends ChangeNotifier {
  List<FarmerCropModel> _crops = [];
  List<BuyerMatchModel> _buyerMatches = [];
  List<AlertModel> _alerts = [];
  RecommendationModel? _recommendation;
  bool _loading = false;
  String? _error;
  int _unreadAlerts = 0;

  List<FarmerCropModel> get crops => _crops;
  List<BuyerMatchModel> get buyerMatches => _buyerMatches;
  List<AlertModel> get alerts => _alerts;
  RecommendationModel? get recommendation => _recommendation;
  bool get loading => _loading;
  String? get error => _error;
  int get unreadAlerts => _unreadAlerts;

  Future<void> loadMyCrops() async {
    _setLoading(true);
    try {
      final data = await ApiClient.get(ApiConstants.myCrops);
      _crops = (data as List).map((e) => FarmerCropModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  Future<FarmerCropModel?> addCrop({
    required int categoryId,
    required int cropId,
    required double quantityKg,
    required String expectedSellingDate,
    String? cropQuality,
  }) async {
    _setLoading(true);
    try {
      final json = await ApiClient.post(ApiConstants.addCrop, {
        "category_id": categoryId,
        "crop_id": cropId,
        "quantity_kg": quantityKg,
        "expected_selling_date": expectedSellingDate,
        "crop_quality": cropQuality ?? "Standard",
      });
      final newCrop = FarmerCropModel.fromJson(json);
      _crops.insert(0, newCrop);
      _error = null;
      notifyListeners();
      return newCrop;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateCrop(int cropEntryId, {double? quantityKg, String? sellingDate, String? quality}) async {
    _setLoading(true);
    try {
      final body = <String, dynamic>{};
      if (quantityKg != null) body["quantity_kg"] = quantityKg;
      if (sellingDate != null) body["expected_selling_date"] = sellingDate;
      if (quality != null) body["crop_quality"] = quality;
      final json = await ApiClient.put("${ApiConstants.updateCrop}/$cropEntryId", body);
      final updated = FarmerCropModel.fromJson(json);
      final idx = _crops.indexWhere((c) => c.id == cropEntryId);
      if (idx != -1) _crops[idx] = updated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deleteCrop(int cropEntryId) async {
    _setLoading(true);
    try {
      await ApiClient.delete("${ApiConstants.deleteCrop}/$cropEntryId");
      _crops.removeWhere((c) => c.id == cropEntryId);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadBuyerMatches(int cropEntryId) async {
    _setLoading(true);
    try {
      final data = await ApiClient.get("${ApiConstants.buyersForCrop}/$cropEntryId");
      _buyerMatches = (data as List).map((e) => BuyerMatchModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  Future<void> loadRecommendation(int cropEntryId) async {
    _setLoading(true);
    try {
      final json = await ApiClient.get("${ApiConstants.farmerRecommendation}/$cropEntryId");
      _recommendation = RecommendationModel.fromJson(json);
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
      _recommendation = null;
    }
    _setLoading(false);
  }

  Future<void> loadAlerts() async {
    try {
      final data = await ApiClient.get(ApiConstants.alertList);
      _alerts = (data as List).map((e) => AlertModel.fromJson(e)).toList();
      final countData = await ApiClient.get(ApiConstants.unreadAlertsCount);
      _unreadAlerts = countData['unread_count'] ?? 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllAlertsRead() async {
    try {
      await ApiClient.post(ApiConstants.markAlertRead, {"mark_all": true});
      for (var a in _alerts) {
        if (!a.isRead) {
          _alerts[_alerts.indexOf(a)] = AlertModel(
            id: a.id, title: a.title, message: a.message,
            alertType: a.alertType, isRead: true, createdAt: a.createdAt,
          );
        }
      }
      _unreadAlerts = 0;
      notifyListeners();
    } catch (_) {}
  }

  void clearError() { _error = null; notifyListeners(); }
  void _setLoading(bool v) { _loading = v; notifyListeners(); }
}
