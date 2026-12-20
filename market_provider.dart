import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../models/market_model.dart';

class MarketProvider extends ChangeNotifier {
  List<MarketModel> _markets = [];
  List<dynamic> _comparisonData = [];
  bool _loading = false;
  String? _error;

  List<MarketModel> get markets => _markets;
  List<dynamic> get comparisonData => _comparisonData;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadMarkets({int? cropId, String? district, String sortBy = 'distance'}) async {
    _setLoading(true);
    try {
      final params = <String, String>{'sort_by': sortBy};
      if (cropId != null) params['crop_id'] = cropId.toString();
      if (district != null && district.isNotEmpty) params['district'] = district;
      final data = await ApiClient.get(ApiConstants.marketList, queryParams: params);
      _markets = (data as List).map((e) => MarketModel.fromJson(e)).toList();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  Future<void> loadComparison(int cropId, double quantityKg) async {
    _setLoading(true);
    try {
      final params = {'crop_id': cropId.toString(), 'quantity_kg': quantityKg.toString()};
      final data = await ApiClient.get(ApiConstants.marketCompare, queryParams: params);
      _comparisonData = data as List;
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    _setLoading(false);
  }

  void clearError() { _error = null; notifyListeners(); }
  void _setLoading(bool v) { _loading = v; notifyListeners(); }
}
