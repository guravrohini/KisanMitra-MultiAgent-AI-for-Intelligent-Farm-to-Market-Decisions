import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/storage/local_storage.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../widgets/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _profile;

  @override
  void initState() {
    super.initState();
    _profile = LocalStorage.getUserProfile();
  }

  Future<void> _logout() async {
    final lang = context.read<LanguageProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('Log out?', 'लॉग आउट करायचे?', 'लॉग आउट करें?')),
        content: Text(lang.t('Are you sure you want to log out?', 'तुम्हाला लॉग आउट करायचे आहे का?', 'क्या आप लॉग आउट करना चाहते हैं?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(lang.t('Cancel', 'रद्द करा', 'रद्द करें'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: Text(lang.t('Log Out', 'लॉग आउट', 'लॉग आउट')),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(lang.t('My Profile', 'माझे प्रोफाइल', 'मेरी प्रोफाइल')),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [IconButton(onPressed: () => setState(() => _profile = LocalStorage.getUserProfile()), icon: const Icon(Icons.refresh, color: AppColors.primary))],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          final data = snapshot.data ?? {};
          final name = (data['name'] as String?)?.trim();
          final role = (data['role'] as String?) ?? 'USER';
          final village = (data['village'] as String?) ?? '';
          final district = (data['district'] as String?) ?? '';
          final state = (data['state'] as String?) ?? '';
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: AppColors.surfaceVariant,
                    child: Icon(role == 'FARMER' ? Icons.agriculture : role == 'BUYER' ? Icons.storefront : Icons.person, color: AppColors.primary, size: 42),
                  ),
                  const SizedBox(height: 12),
                  Text(name == null || name.isEmpty ? 'KisanMitra User' : name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  Chip(label: Text(role), backgroundColor: AppColors.surfaceVariant, side: BorderSide.none),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            SectionHeader(title: lang.t('Account Information', 'खाते माहिती', 'खाते की जानकारी')),
            _InfoTile(icon: Icons.location_on_outlined, label: lang.t('Village', 'गाव', 'गांव'), value: village),
            _InfoTile(icon: Icons.map_outlined, label: lang.t('District', 'जिल्हा', 'जिला'), value: district),
            _InfoTile(icon: Icons.public, label: lang.t('State', 'राज्य', 'राज्य'), value: state),
            const SizedBox(height: 18),
            SectionHeader(title: lang.t('App Language', 'अॅप भाषा', 'ऐप भाषा')),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: ['en', 'mr', 'hi'].contains(lang.languageCode) ? lang.languageCode : 'en',
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'mr', child: Text('मराठी')),
                      DropdownMenuItem(value: 'hi', child: Text('हिंदी')),
                    ],
                    onChanged: (value) async {
                      if (value != null) {
                        await context.read<LanguageProvider>().setLanguage(value);
                        await context.read<AuthProvider>().updateLanguage(value);
                        if (mounted) setState(() => _profile = LocalStorage.getUserProfile());
                      }
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            KisanButton(label: lang.t('Log Out', 'लॉग आउट', 'लॉग आउट'), icon: Icons.logout, outlined: true, color: AppColors.error, onPressed: _logout),
          ]);
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      subtitle: Text(value.isEmpty ? 'Not provided' : value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
    ),
  );
}
