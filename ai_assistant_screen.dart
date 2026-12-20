import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../models/crop_model.dart';
import '../../providers/farmer_provider.dart';
import '../../providers/language_provider.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _sending = false;
  int? _selectedCropId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<FarmerProvider>().loadMyCrops();
      if (!mounted) return;
      final crops = context.read<FarmerProvider>().crops;
      if (crops.isNotEmpty) setState(() => _selectedCropId = crops.first.id);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggestedQuestion]) async {
    final question = (suggestedQuestion ?? _controller.text).trim();
    if (question.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _messages.add({'isUser': true, 'text': question});
    });
    _controller.clear();
    _scrollToBottom();

    final lang = context.read<LanguageProvider>();
    try {
      final response = await ApiClient.post('/api/assistant/query', {
        'query': question,
        if (_selectedCropId != null) 'crop_id': _selectedCropId,
        'language_code': lang.languageCode,
      });
      final data = Map<String, dynamic>.from(response as Map);
      if (!mounted) return;
      setState(() {
        _messages.add({
          'isUser': false,
          'text': data['answer']?.toString() ?? 'I could not prepare an answer.',
          'takeaways': List<String>.from(data['key_takeaways'] ?? const []),
          'notice': data['missing_data_notice']?.toString(),
          'sources': List<String>.from(data['data_context_used'] ?? const []),
        });
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'isUser': false,
          'text': 'I could not connect to the AI assistant. $error',
          'takeaways': <String>[],
        });
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final crops = context.watch<FarmerProvider>().crops;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(lang.t('AI Farming Assistant', 'AI शेती सहाय्यक', 'AI कृषि सहायक')),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(children: [
        if (crops.isNotEmpty)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(children: [
              const Icon(Icons.grass, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(lang.t('Ask about crop', 'पिकाबद्दल विचारा', 'फसल के बारे में पूछें'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
              DropdownButton<int?>(
                value: crops.any((c) => c.id == _selectedCropId) ? _selectedCropId : null,
                hint: Text(lang.t('Select crop', 'पीक निवडा', 'फसल चुनें')),
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem<int?>(value: null, child: Text(lang.t('General', 'सामान्य', 'सामान्य'))),
                  ...crops.map((FarmerCropModel crop) => DropdownMenuItem<int?>(
                    value: crop.id,
                    child: Text(crop.getCropName(lang.languageCode)),
                  )),
                ],
                onChanged: (value) => setState(() => _selectedCropId = value),
              ),
            ]),
          ),
        Expanded(
          child: _messages.isEmpty
              ? _AssistantWelcome(onQuestion: (q) => _send(q))
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(14),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) return const _TypingBubble();
                    return _ChatBubble(message: _messages[index]);
                  },
                ),
        ),
        if (_sending) const LinearProgressIndicator(minHeight: 2, color: AppColors.primary),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            color: Colors.white,
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: lang.t('Ask a farming question...', 'शेतीविषयी प्रश्न विचारा...', 'खेती से जुड़ा सवाल पूछें...'),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _sending ? null : () => _send(),
                style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _AssistantWelcome extends StatelessWidget {
  final ValueChanged<String> onQuestion;
  const _AssistantWelcome({required this.onQuestion});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final suggestions = [
      lang.t('How can I improve my crop yield?', 'माझे पीक उत्पादन कसे वाढवू?', 'मैं अपनी फसल की उपज कैसे बढ़ाऊं?'),
      lang.t('When is the best time to sell my crop?', 'माझे पीक विकण्याची योग्य वेळ कोणती?', 'मेरी फसल बेचने का सही समय क्या है?'),
      lang.t('How do I reduce transportation costs?', 'वाहतूक खर्च कसा कमी करू?', 'परिवहन लागत कैसे कम करूं?'),
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const CircleAvatar(radius: 36, backgroundColor: AppColors.surfaceVariant, child: Icon(Icons.smart_toy_outlined, size: 38, color: AppColors.primary)),
          const SizedBox(height: 16),
          Text(lang.t('Your AI Farming Assistant', 'तुमचा AI शेती सहाय्यक', 'आपका AI कृषि सहायक'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(lang.t('Ask questions about crops, market prices, selling decisions and farming risks.', 'पिके, बाजारभाव, विक्री निर्णय आणि शेतीच्या जोखमींबद्दल प्रश्न विचारा.', 'फसल, मंडी भाव, बिक्री और खेती के जोखिमों के बारे में पूछें।'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
          const SizedBox(height: 22),
          ...suggestions.map((q) => Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 9),
            child: OutlinedButton(
              onPressed: () => onQuestion(q),
              style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.all(13), side: const BorderSide(color: AppColors.secondary)),
              child: Text(q, style: const TextStyle(color: AppColors.textPrimary)),
            ),
          )),
        ]),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message['isUser'] == true;
    final takeaways = List<String>.from(message['takeaways'] ?? const []);
    final notice = message['notice']?.toString();
    final sources = List<String>.from(message['sources'] ?? const []);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.86),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: isUser ? null : Border.all(color: AppColors.surfaceVariant),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message['text']?.toString() ?? '', style: TextStyle(color: isUser ? Colors.white : AppColors.textPrimary, height: 1.45)),
          if (!isUser && takeaways.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Key takeaways', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
            ...takeaways.map((item) => Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 15),
                const SizedBox(width: 6),
                Expanded(child: Text(item, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
              ]),
            )),
          ],
          if (!isUser && notice != null && notice.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(notice, style: const TextStyle(fontSize: 11, color: AppColors.warning))),
          if (!isUser && sources.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('Context: ${sources.join(', ')}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted))),
        ]),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();
  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: EdgeInsets.all(12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
        SizedBox(width: 9),
        Text('KisanMitra AI is thinking...', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ]),
    ),
  );
}
