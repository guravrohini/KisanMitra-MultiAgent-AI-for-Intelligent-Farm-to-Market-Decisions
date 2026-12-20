import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/market_model.dart';
import '../../providers/farmer_provider.dart';
import '../../providers/language_provider.dart';
import '../../widgets/common_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<FarmerProvider>().loadAlerts());
  }

  IconData _icon(String type) {
    switch (type.toLowerCase()) {
      case 'price':
      case 'market': return Icons.currency_rupee;
      case 'match':
      case 'buyer': return Icons.handshake_outlined;
      case 'weather':
      case 'risk': return Icons.cloud_outlined;
      case 'recommendation':
      case 'ai': return Icons.auto_awesome;
      default: return Icons.notifications_none;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final provider = context.watch<FarmerProvider>();
    final alerts = provider.alerts;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(lang.t('Alerts', 'सूचना', 'अलर्ट')),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (alerts.any((a) => !a.isRead))
            TextButton(
              onPressed: () async {
                await context.read<FarmerProvider>().markAllAlertsRead();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All alerts marked as read.')));
              },
              child: Text(lang.t('Mark all read', 'सर्व वाचले', 'सभी पढ़े')),
            ),
          IconButton(onPressed: () => context.read<FarmerProvider>().loadAlerts(), icon: const Icon(Icons.refresh, color: AppColors.primary)),
        ],
      ),
      body: provider.loading && alerts.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : alerts.isEmpty
              ? EmptyState(
                  icon: Icons.notifications_none,
                  title: lang.t('No Alerts Yet', 'अद्याप सूचना नाहीत', 'अभी कोई अलर्ट नहीं है'),
                  subtitle: lang.t('Updates about buyers, market prices and recommendations will appear here.', 'खरेदीदार, बाजारभाव आणि शिफारशींबद्दलचे अपडेट येथे दिसतील.', 'खरीदारों, मंडी भाव और सुझावों के अपडेट यहां दिखाई देंगे।'),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<FarmerProvider>().loadAlerts(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: alerts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _AlertCard(alert: alerts[index], icon: _icon(alerts[index].alertType)),
                  ),
                ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  final IconData icon;
  const _AlertCard({required this.alert, required this.icon});

  String get dateLabel {
    final date = DateTime.tryParse(alert.createdAt);
    if (date == null) return alert.createdAt;
    final d = date.toLocal();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  $h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          backgroundColor: (alert.isRead ? AppColors.textMuted : AppColors.primary).withValues(alpha: 0.12),
          child: Icon(icon, color: alert.isRead ? AppColors.textMuted : AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(alert.title, style: TextStyle(fontWeight: alert.isRead ? FontWeight.w500 : FontWeight.bold, color: AppColors.textPrimary))),
            if (!alert.isRead) const Icon(Icons.circle, size: 8, color: AppColors.primary),
          ]),
          const SizedBox(height: 5),
          Text(alert.message, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text(dateLabel, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ])),
      ]),
    ),
  );
}
