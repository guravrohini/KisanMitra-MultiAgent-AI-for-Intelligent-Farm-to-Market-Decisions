import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/market_model.dart';
import '../../providers/farmer_provider.dart';
import '../../providers/language_provider.dart';
import '../../widgets/common_widgets.dart';

class RecommendationScreen extends StatefulWidget {
  final int cropEntryId;
  final String cropName;

  const RecommendationScreen({
    super.key,
    required this.cropEntryId,
    required this.cropName,
  });

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() => context.read<FarmerProvider>().loadRecommendation(widget.cropEntryId);

  String _channel(String value) {
    switch (value.toUpperCase()) {
      case 'DIRECT_BUYER': return 'Direct Buyer';
      case 'APMC_MARKET':
      case 'APMC_MANDI': return 'APMC Market';
      default: return value.replaceAll('_', ' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final provider = context.watch<FarmerProvider>();
    final rec = provider.recommendation;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(lang.t('AI Recommendation', 'AI शिफारस', 'AI सिफारिश')),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: provider.loading && rec == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : rec == null
              ? EmptyState(
                  icon: Icons.auto_awesome,
                  title: lang.t('Recommendation Unavailable', 'शिफारस उपलब्ध नाही', 'सिफारिश उपलब्ध नहीं'),
                  subtitle: provider.error ?? lang.t('There is not enough market or buyer data to prepare a recommendation yet.', 'शिफारस तयार करण्यासाठी पुरेशी बाजार किंवा खरेदीदार माहिती उपलब्ध नाही.', 'सिफारिश तैयार करने के लिए पर्याप्त मंडी या खरीदार डेटा उपलब्ध नहीं है।'),
                  actionLabel: lang.t('Try Again', 'पुन्हा प्रयत्न करा', 'फिर कोशिश करें'),
                  onAction: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: AppColors.primary,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Row(children: [
                              Icon(Icons.auto_awesome, color: Colors.white),
                              SizedBox(width: 8),
                              Text('KisanMitra AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ]),
                            const SizedBox(height: 12),
                            Text(rec.cropName.isEmpty ? widget.cropName : rec.cropName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                            Text('${rec.quantityKg.toStringAsFixed(0)} kg • ${rec.categoryName}', style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                            const SizedBox(height: 14),
                            Text('Recommended channel: ${_channel(rec.bestChannelType)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(rec.recommendedBuyerName ?? rec.recommendedMarketName ?? rec.destinationDistrict, style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SectionHeader(title: lang.t('Profit Analysis', 'नफा विश्लेषण', 'लाभ विश्लेषण')),
                      Card(child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(children: [
                          _MoneyRow(label: 'Gross revenue', value: rec.grossRevenue),
                          _MoneyRow(label: 'Transportation cost', value: -rec.transportationCost, negative: true),
                          _MoneyRow(label: 'Handling & other expenses', value: -rec.handlingExpenses, negative: true),
                          const Divider(height: 22),
                          _MoneyRow(label: 'Expected net profit', value: rec.expectedNetProfit, emphasize: true),
                          Align(alignment: Alignment.centerLeft, child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text('Profit margin: ${rec.profitMarginPercent.toStringAsFixed(1)}%', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                          )),
                          if (rec.formulaExplanation.isNotEmpty)
                            Padding(padding: const EdgeInsets.only(top: 10), child: Text(rec.formulaExplanation, style: const TextStyle(fontSize: 11, color: AppColors.textMuted))),
                        ]),
                      )),
                      const SizedBox(height: 14),
                      SectionHeader(title: lang.t('Market & Risk Details', 'बाजार आणि जोखीम माहिती', 'मंडी और जोखिम विवरण')),
                      Card(child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _DetailRow(label: 'Available price', value: '₹${rec.availablePricePerKg.toStringAsFixed(2)} / kg'),
                          if (rec.predictedPricePerKg != null)
                            _DetailRow(label: 'Predicted price', value: '₹${rec.predictedPricePerKg!.toStringAsFixed(2)} / kg'),
                          if (rec.priceConfidencePercent != null)
                            _DetailRow(label: 'Price confidence', value: '${rec.priceConfidencePercent!.toStringAsFixed(1)}%'),
                          _DetailRow(label: 'Destination', value: rec.destinationDistrict),
                          _DetailRow(label: 'Distance', value: '${rec.distanceKm.toStringAsFixed(1)} km'),
                          _DetailRow(label: 'Demand', value: rec.demandLevel),
                          const SizedBox(height: 8),
                          Row(children: [
                            const Text('Risk level: ', style: TextStyle(fontWeight: FontWeight.w600)),
                            RiskBadge(level: rec.riskLevel),
                          ]),
                          if (rec.riskExplanation.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(rec.riskExplanation, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                        ]),
                      )),
                      const SizedBox(height: 14),
                      SectionHeader(title: lang.t('Why this recommendation?', 'ही शिफारस का?', 'यह सिफारिश क्यों?')),
                      Card(child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(rec.recommendationExplanation, style: const TextStyle(height: 1.5, color: AppColors.textSecondary)),
                      )),
                      if (rec.alternatives.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        SectionHeader(title: lang.t('Alternative Options', 'पर्यायी पर्याय', 'वैकल्पिक विकल्प')),
                        ...rec.alternatives.map((item) {
                          final option = item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.alt_route, color: AppColors.primary),
                              title: Text('${option['name'] ?? option['option_type'] ?? 'Alternative'}'),
                              subtitle: Text('${option['location'] ?? ''} • ${option['distance_km'] ?? '-'} km'),
                              trailing: Text(option['net_profit'] == null ? '' : '₹${option['net_profit']}'),
                            ),
                          );
                        }),
                      ],
                      const SizedBox(height: 14),
                      Text('Data source: ${rec.dataSource}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                    ],
                  ),
                ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String label;
  final double value;
  final bool negative;
  final bool emphasize;
  const _MoneyRow({required this.label, required this.value, this.negative = false, this.emphasize = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(child: Text(label, style: TextStyle(fontSize: emphasize ? 14 : 12, fontWeight: emphasize ? FontWeight.bold : FontWeight.normal, color: AppColors.textSecondary))),
      Text('${negative ? '-' : ''}₹${value.abs().toStringAsFixed(2)}', style: TextStyle(fontSize: emphasize ? 16 : 13, fontWeight: FontWeight.bold, color: emphasize ? AppColors.success : negative ? AppColors.warning : AppColors.textPrimary)),
    ]),
  );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
      Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
    ]),
  );
}
