import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../models/crop_model.dart';
import '../models/market_model.dart';

class BuyerProvider extends ChangeNotifier {
  List<BuyerRequirementModel> _requirements = [];
  List<FarmerMatchModel> _farmerMatches = [];
  List<FarmerMatchModel> _availableProduce = [];
  List<AlertModel> _alerts = [];
  bool _loading = false;
  String? _error;
  int _unreadAlerts = 0;

  List<BuyerRequirementModel> get requirements => _requirements;
  List<FarmerMatchModel> get farmerMatches => _farmerMatches;
  List<FarmerMatchModel> get availableProduce => _availableProduce;
  List<AlertModel> get alerts => _alerts;
  bool get loading => _loading;
  String? get error => _error;
  int get unreadAlerts => _unreadAlerts;

  Future<void> loadMyRequirements() async {
    _setLoading(true);
    try {
      final data = await ApiClient.get(ApiConstants.myRequirements);
      _requirements = (data as List).map((e) => BuyerRequirementModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  Future<BuyerRequirementModel?> addRequirement({
    required int categoryId,
    required int cropId,
    required double requiredQuantityKg,
    required double offeredPricePerKg,
    required String preferredLocation,
    required String preferredDistrict,
    required String requiredDate,
    String? qualityRequirements,
  }) async {
    _setLoading(true);
    try {
      final json = await ApiClient.post(ApiConstants.addRequirement, {
        "category_id": categoryId,
        "crop_id": cropId,
        "required_quantity_kg": requiredQuantityKg,
        "offered_price_per_kg": offeredPricePerKg,
        "preferred_location": preferredLocation,
        "preferred_district": preferredDistrict,
        "required_date": requiredDate,
        "quality_requirements": qualityRequirements ?? "Standard",
      });
      final req = BuyerRequirementModel.fromJson(json);
      _requirements.insert(0, req);
      _error = null;
      notifyListeners();
      return req;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateRequirement(int reqId, {double? quantity, double? price, String? date}) async {
    _setLoading(true);
    try {
      final body = <String, dynamic>{};
      if (quantity != null) body["required_quantity_kg"] = quantity;
      if (price != null) body["offered_price_per_kg"] = price;
      if (date != null) body["required_date"] = date;
      await ApiClient.put("${ApiConstants.updateRequirement}/$reqId", body);
      await loadMyRequirements();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deleteRequirement(int reqId) async {
    _setLoading(true);
    try {
      await ApiClient.delete("${ApiConstants.deleteRequirement}/$reqId");
      _requirements.removeWhere((r) => r.id == reqId);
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

  Future<void> loadFarmerMatches(int requirementId) async {
    _setLoading(true);
    try {
      final data = await ApiClient.get("${ApiConstants.farmersForRequirement}/$requirementId");
      _farmerMatches = (data as List).map((e) => FarmerMatchModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  Future<void> loadAvailableProduce({int? cropId}) async {
    _setLoading(true);
    try {
      final params = cropId != null ? {"crop_id": cropId.toString()} : null;
      final data = await ApiClient.get(ApiConstants.browseProduce, queryParams: params?.cast<String,String>());
      _availableProduce = (data as List).map((e) => FarmerMatchModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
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
      _unreadAlerts = 0;
      notifyListeners();
    } catch (_) {}
  }

  void clearError() { _error = null; notifyListeners(); }
  void _setLoading(bool v) { _loading = v; notifyListeners(); }
}
