import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';
import 'sync_backup_screen.dart';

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
  VoiceAction? preview;

  static const _samples = {
    'hi-IN':
        'Name: सुरेश कुमार\nFather Name: मोहन लाल\nPhone: +91 98100 44556\nAddress: सेक्टर 62, नोएडा, उत्तर प्रदेश',
    'en-IN':
        'Name: Deepak Mehta\nFather Name: Rajesh Mehta\nDOB: 1993-04-14\nPhone: +91 99102 33445\nAddress: 19 Nehru Place, New Delhi 110019',
  };

  static const _commands = [
    'Open employee profile',
    'Show pending reviews',
    'Export CSV report',
    'Sync now',
    'लंबित समीक्षा दिखाओ',
  ];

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
      preview = parseVoiceCommand(_transcriptCtrl.text);
    });
  }

  void _previewCommand(String cmd) {
    setState(() {
      _transcriptCtrl.text = cmd;
      preview = parseVoiceCommand(cmd);
    });
  }

  Future<void> _executeAction(VoiceAction action) async {
    if (action.sensitive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Sensitive Action'),
          content: Text('${action.title}: ${action.description}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    if (!mounted) return;
    switch (action.actionType) {
      case 'create_profile':
        final label = action.payload['name'] ?? 'Voice Draft Profile';
        await widget.state.saveProfile(label: label, fields: action.payload);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile "$label" created!')),
        );
        break;
      case 'pending_reviews':
        Navigator.pop(context);
        widget.state.openPendingDocs();
        break;
      case 'navigate':
        final idx = int.tryParse(action.payload['tab'] ?? '0') ?? 0;
        Navigator.pop(context);
        widget.state.setTab(idx);
        break;
      case 'export_report':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReportsScreen(state: widget.state)),
        );
        break;
      case 'sync_now':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SyncBackupScreen(state: widget.state)),
        );
        break;
      default:
        break;
    }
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
                const SizedBox(height: 20),
                VoiceWaveform(active: listening, color: SvrColors.lime),
                const SizedBox(height: 16),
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
                const SizedBox(height: 10),
                Text(
                  listening
                      ? 'Listening ($lang)... tap to preview action'
                      : 'Tap mic or select a quick command below',
                  style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Quick Voice Commands (PDF 4.7)
          const Text('Supported Commands (HI / EN)',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _commands
                .map((cmd) => ActionChip(
                      label: Text(cmd, style: const TextStyle(fontSize: 12)),
                      avatar: const Icon(Icons.mic_none_rounded, size: 15),
                      onPressed: () => _previewCommand(cmd),
                    ))
                .toList(),
          ),
          const SizedBox(height: 14),

          // Action Preview Card (requires explicit user confirmation!)
          if (preview != null) ...[
            Card(
              color: (preview!.sensitive ? SvrColors.warning : SvrColors.cobalt)
                  .withValues(alpha: AppTheme.isDark(context) ? 0.14 : 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                    color: (preview!.sensitive ? SvrColors.warning : SvrColors.cobalt)
                        .withValues(alpha: 0.35)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          preview!.sensitive ? Icons.shield_outlined : Icons.bolt_rounded,
                          color: preview!.sensitive ? SvrColors.warning : SvrColors.cobalt,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Action Preview: ${preview!.title}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                        ),
                        if (preview!.sensitive)
                          const StatusPill(label: 'CONFIRM REQ', color: SvrColors.warning),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(preview!.description,
                        style: TextStyle(fontSize: 12, color: AppTheme.muted(context))),
                    if (preview!.actionType != 'help') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => preview = null),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _executeAction(preview!),
                              child: const Text('Confirm & Run'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Transcript (Editable)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                      TextButton.icon(
                        onPressed: () => _previewCommand(_samples[lang]!),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: const Text('Insert Sample'),
                      ),
                    ],
                  ),
                  TextField(
                    controller: _transcriptCtrl,
                    maxLines: 5,
                    onChanged: (v) => setState(() => preview = parseVoiceCommand(v)),
                    decoration: const InputDecoration(hintText: 'Speak or type command...'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _transcriptCtrl.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copied transcript.')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Copy Transcript'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SafetyBanner(
            text:
                'PDF 4.7 Policy: Every voice command displays an action preview before running. Sensitive actions (delete/export) always require explicit confirmation.',
            icon: Icons.info_outline_rounded,
          ),
        ],
      ),
    );
  }
}
