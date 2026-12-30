import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class WhatsAppScreen extends StatelessWidget {
  final AppState state;
  const WhatsAppScreen({super.key, required this.state});

  void _simulateIncoming(BuildContext context) {
    final senderCtrl = TextEditingController(text: '+91 98220 11445');
    final fileCtrl = TextEditingController(text: 'worker_pan_consent.jpg');
    bool consent = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Simulate Consented Intake',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(
                controller: senderCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Sender WhatsApp Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: fileCtrl,
                decoration: const InputDecoration(labelText: 'Attachment Filename'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: consent,
                onChanged: (v) => setModal(() => consent = v ?? false),
                title: const Text('Explicit user consent recorded for document processing',
                    style: TextStyle(fontSize: 12.5)),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: !consent
                    ? null
                    : () async {
                        await state.simulateWhatsAppIncoming(
                          sender: senderCtrl.text.trim(),
                          filename: fileCtrl.text.trim(),
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                      },
                icon: const Icon(Icons.mark_chat_read_rounded, size: 18),
                label: const Text('Add to Intake Review Queue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(state.s.whatsappHub)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _simulateIncoming(context),
          backgroundColor: SvrColors.success,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_comment_rounded),
          label: const Text('Test Intake'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF064E3B), Color(0xFF0E172B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Row(
                children: [
                  Icon(Icons.forum_rounded, color: SvrColors.lime, size: 36),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Official WhatsApp Business API',
                            style: TextStyle(
                                color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800)),
                        SizedBox(height: 3),
                        Text('Consent-based document intake & notifications',
                            style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12)),
                      ],
                    ),
                  ),
                  StatusPill(label: 'CONFIG READY', color: SvrColors.lime),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const SafetyBanner(
              text:
                  'Policy (PDF 4.10): Only official WhatsApp Business Cloud API with verified webhook & explicit consent is supported. Personal WhatsApp scraping or unofficial automation is disabled.',
              icon: Icons.policy_outlined,
              accent: SvrColors.success,
            ),
            const SizedBox(height: 16),
            Text('Incoming Document Queue (${state.whatsappInbox.length})',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (state.whatsappInbox.isEmpty)
              EmptyState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'No incoming documents',
                subtitle: 'Consented WhatsApp documents land here for human review before import.',
                actionLabel: 'Test Intake',
                onAction: () => _simulateIncoming(context),
              )
            else
              ...state.whatsappInbox.map((w) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: SvrColors.success.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.attachment_rounded,
                                      color: SvrColors.success),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(w.filename,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800, fontSize: 14)),
                                      Text('${w.sender} · ${relativeTime(w.receivedAt)}',
                                          style: TextStyle(
                                              fontSize: 11.5, color: AppTheme.muted(context))),
                                    ],
                                  ),
                                ),
                                StatusPill.forStatus(w.status),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const StatusPill(
                                  label: 'CONSENT VERIFIED',
                                  color: SvrColors.cobalt,
                                  icon: Icons.verified_user_rounded,
                                ),
                                const Spacer(),
                                if (w.status == 'pending_review')
                                  FilledButton.icon(
                                    onPressed: () async {
                                      await state.importWhatsAppItem(w);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Imported ${w.filename} into Docs (Needs Review).')),
                                      );
                                    },
                                    icon: const Icon(Icons.move_to_inbox_rounded, size: 17),
                                    label: const Text('Import to OCR'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
