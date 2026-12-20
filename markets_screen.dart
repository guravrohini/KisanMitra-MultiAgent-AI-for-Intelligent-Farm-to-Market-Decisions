import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/storage/local_storage.dart';
import '../../providers/market_provider.dart';
import '../../providers/language_provider.dart';
import '../../models/market_model.dart';
import '../../widgets/common_widgets.dart';

class MarketsScreen extends StatefulWidget {
  const MarketsScreen({super.key});
  @override
  State<MarketsScreen> createState() => _MarketsScreenState();
}

class _MarketsScreenState extends State<MarketsScreen> {
  String _sort = 'distance';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final profile = await LocalStorage.getUserProfile();
    if (!mounted) return;
    final district = (profile['district'] as String?)?.trim();
    await context.read<MarketProvider>().loadMarkets(
      district: district == null || district.isEmpty ? null : district,
      sortBy: _sort,
    );
  }

  Future<void> _changeSort(String? value) async {
    if (value == null) return;
    setState(() => _sort = value);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final provider = context.watch<MarketProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(lang.t('Markets', 'बाजारपेठा', 'मंडियां')),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh, color: AppColors.primary))],
      ),
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Expanded(child: Text(lang.t('Sort markets by', 'बाजार क्रमवारी', 'मंडी क्रम')),
              ),
            DropdownButton<String>(
              value: _sort,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(value: 'distance', child: Text(lang.t('Distance', 'अंतर', 'दूरी'))),
                DropdownMenuItem(value: 'price', child: Text(lang.t('Price', 'भाव', 'भाव'))),
                DropdownMenuItem(value: 'name', child: Text(lang.t('Name', 'नाव', 'नाम'))),
              ],
              onChanged: _changeSort,
            ),
          ]),
        ),
        Expanded(
          child: provider.loading && provider.markets.isEmpty
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : provider.markets.isEmpty
                  ? EmptyState(
                      icon: Icons.storefront_outlined,
                      title: lang.t('No Markets Found', 'बाजार सापडले नाहीत', 'कोई मंडी नहीं मिली'),
                      subtitle: provider.error ?? lang.t('No market records are available for your location.', 'तुमच्या ठिकाणासाठी बाजार माहिती उपलब्ध नाही.', 'आपके क्षेत्र के लिए मंडी की जानकारी उपलब्ध नहीं है।'),
                      actionLabel: lang.t('Retry', 'पुन्हा प्रयत्न करा', 'फिर कोशिश करें'),
                      onAction: _load,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.markets.length,
                        itemBuilder: (context, index) => _MarketCard(
                          market: provider.markets[index],
                          languageCode: lang.languageCode,
                        ),
                      ),
                    ),
        ),
      ]),
    );
  }
}

class _MarketCard extends StatelessWidget {
  final MarketModel market;
  final String languageCode;
  const _MarketCard({required this.market, required this.languageCode});

  String _cropName(MarketPriceItem p) {
    if (languageCode == 'mr' && p.cropNameMr.isNotEmpty) return p.cropNameMr;
    if (languageCode == 'hi' && p.cropNameHi.isNotEmpty) return p.cropNameHi;
    return p.cropNameEn;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(backgroundColor: AppColors.surfaceVariant, child: Icon(Icons.storefront, color: AppColors.primary)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(market.marketName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
              Text('${market.district}, ${market.state}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ])),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (market.distanceKm != null) Chip(avatar: const Icon(Icons.place, size: 15), label: Text('${market.distanceKm!.toStringAsFixed(1)} km')),
            if (market.estimatedTransportCost != null) Chip(avatar: const Icon(Icons.local_shipping_outlined, size: 15), label: Text('₹${market.estimatedTransportCost!.toStringAsFixed(0)} transport*')),
            Chip(label: Text(market.dataSource)),
          ]),
          if (market.prices.isNotEmpty) ...[
            const Divider(),
            const Text('Crop prices', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ...market.prices.map((p) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_cropName(p), style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Range: ₹${p.minPrice.toStringAsFixed(2)} – ₹${p.maxPrice.toStringAsFixed(2)} / kg', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('₹${p.currentPricePerKg.toStringAsFixed(2)} / kg', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                  DemandBadge(level: p.demandLevel),
                ]),
              ]),
            )),
          ] else
            const Padding(padding: EdgeInsets.only(top: 8), child: Text('No crop prices listed for this market.', style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
          const Text('*Transport estimate is based on a 500 kg lot.', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ]),
      ),
    );
  }
}
