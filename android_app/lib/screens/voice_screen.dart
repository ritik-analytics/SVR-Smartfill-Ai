import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class VoiceScreen extends StatefulWidget {
  final AppState state;
  const VoiceScreen({super.key, required this.state});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  String lang = 'hi-IN';
  bool listening = false;
  final _transcriptCtrl = TextEditingController();

  static const _samples = {
    'hi-IN':
        'Name: सुरेश कुमार\nFather Name: मोहन लाल\nPhone: +91 98100 44556\nAddress: सेक्टर 62, नोएडा, उत्तर प्रदेश',
    'en-IN':
        'Name: Deepak Mehta\nFather Name: Rajesh Mehta\nDOB: 1993-04-14\nPhone: +91 99102 33445\nAddress: 19 Nehru Place, New Delhi 110019',
  };

  @override
  void dispose() {
    _transcriptCtrl.dispose();
    super.dispose();
  }

  void _toggleListen() {
    setState(() {
      listening = !listening;
      if (listening && _transcriptCtrl.text.trim().isEmpty) {
        _transcriptCtrl.text = _samples[lang]!;
      }
    });
  }

  Future<void> _createProfileFromTranscript() async {
    final fields = suggestFieldsFromOcr(_transcriptCtrl.text);
    if (fields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Use "Name: ..., Phone: ..." format to parse fields.')),
      );
      return;
    }
    final label = fields['name'] ?? 'Voice Draft Profile';
    await widget.state.saveProfile(label: label, fields: fields);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Created profile "$label" from voice transcript!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;

    return Scaffold(
      appBar: AppBar(title: Text(s.voiceAssistant)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [SvrColors.navy, Color(0xFF1A2B50)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                // Language pill toggle
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final opt in [('hi-IN', 'हिन्दी (IN)'), ('en-IN', 'English (IN)')])
                        GestureDetector(
                          onTap: () => setState(() => lang = opt.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: lang == opt.$1 ? SvrColors.lime : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Text(
                              opt.$2,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: lang == opt.$1 ? SvrColors.navy : Colors.white70,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                VoiceWaveform(active: listening, color: SvrColors.lime),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: _toggleListen,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: listening ? SvrColors.danger : SvrColors.lime,
                      boxShadow: [
                        BoxShadow(
                          color: (listening ? SvrColors.danger : SvrColors.lime)
                              .withValues(alpha: 0.45),
                          blurRadius: 22,
                          spreadRadius: listening ? 6 : 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      listening ? Icons.stop_rounded : Icons.mic_rounded,
                      size: 34,
                      color: listening ? Colors.white : SvrColors.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  listening
                      ? 'Listening ($lang)... tap to stop'
                      : 'Tap mic to start dictation preview',
                  style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Transcript (Editable)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                      TextButton.icon(
                        onPressed: () {
                          _transcriptCtrl.text = _samples[lang]!;
                          setState(() {});
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: const Text('Insert Sample'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _transcriptCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      hintText: 'Your dictated Hindi or English text appears here...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _transcriptCtrl.text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied transcript to clipboard.')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _createProfileFromTranscript,
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                          label: Text(s.extractToProfile),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SafetyBanner(
            text:
                'Voice dictation uses sample preview in offline mode; wire Android SpeechRecognizer for live device STT. Always review transcripts — voice input never auto-submits legal forms.',
            icon: Icons.info_outline_rounded,
            accent: AppTheme.isDark(context) ? SvrColors.sky : SvrColors.cobalt,
          ),
        ],
      ),
    );
  }
}
