import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SyncBackupScreen extends StatelessWidget {
  final AppState state;
  const SyncBackupScreen({super.key, required this.state});

  void _showBackupSheet(BuildContext context) {
    final json = state.exportBackupJson();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text('Workspace JSON Backup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Store this snapshot securely. Full Aadhaar/PAN values remain masked.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.muted(ctx))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardAlt(ctx),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.cardBorder(ctx)),
              ),
              child: SelectableText(
                json,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, height: 1.35),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: json));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Backup JSON copied to clipboard.')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Backup JSON'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRestoreSheet(BuildContext context) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Restore from JSON Backup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Paste previously exported SVR SmartFill JSON backup...',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () async {
                final ok = await state.restoreBackupJson(ctrl.text.trim());
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Workspace restored from backup!'
                        : 'Invalid JSON backup payload.'),
                  ),
                );
              },
              icon: const Icon(Icons.restore_rounded, size: 18),
              label: const Text('Restore Workspace'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(state.s.syncBackup)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Connection & Offline mode toggle card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SvrColors.navy, Color(0xFF1A2B50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SvrLogo(size: 40, showGlow: false),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.offlineMode ? 'Offline Queue Active' : 'Cloud Sync Ready',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              state.lastSyncAt.isEmpty
                                  ? 'Not synced yet'
                                  : 'Last sync: ${relativeTime(state.lastSyncAt)}',
                              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        label: state.offlineMode ? 'OFFLINE' : 'ONLINE',
                        color: state.offlineMode ? SvrColors.warning : SvrColors.lime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: state.toggleOfflineMode,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                          ),
                          icon: Icon(
                            state.offlineMode ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                            size: 18,
                          ),
                          label: Text(state.offlineMode ? 'Go Online' : 'Simulate Offline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final n = await state.flushSyncQueue();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Synced $n queued change(s).')),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: SvrColors.lime,
                            foregroundColor: SvrColors.navy,
                          ),
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: Text('Sync (${state.syncQueue.length})'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Sync Conflicts (PDF 4.9)
            if (state.syncConflicts.isNotEmpty) ...[
              Text('Conflicts Needing User Review (${state.syncConflicts.length})',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...state.syncConflicts.map((c) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.merge_type_rounded, color: SvrColors.warning),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${c.entity} · ${c.field}',
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              const StatusPill(label: 'CONFLICT', color: SvrColors.warning),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: SvrColors.cobalt.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('LOCAL VALUE',
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: SvrColors.cobalt)),
                                      const SizedBox(height: 3),
                                      Text(c.localValue,
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: SvrColors.violet.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('SERVER VALUE',
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: SvrColors.violet)),
                                      const SizedBox(height: 3),
                                      Text(c.serverValue,
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => state.resolveConflict(c.id, keepLocal: true),
                                  child: const Text('Keep Local'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => state.resolveConflict(c.id, keepLocal: false),
                                  child: const Text('Keep Server'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            // Offline Queue List
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Offline Work Queue',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                        StatusPill(
                          label: '${state.syncQueue.length} queued',
                          color: state.syncQueue.isEmpty ? SvrColors.success : SvrColors.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (state.syncQueue.isEmpty)
                      Text(
                        'All changes are up to date. Toggle "Simulate Offline" and edit a profile or form to see offline queueing in action.',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.muted(context)),
                      )
                    else
                      ...state.syncQueue.map((q) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.pending_actions_rounded,
                                color: SvrColors.warning, size: 19),
                            title: Text(q.detail,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            subtitle: Text(q.action, style: const TextStyle(fontSize: 11)),
                            trailing: Text(relativeTime(q.createdAt),
                                style: TextStyle(fontSize: 11, color: AppTheme.muted(context))),
                          )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Backup & Restore
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Backup & Restore Snapshot',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      state.lastBackupAt.isEmpty
                          ? 'No snapshot exported yet.'
                          : 'Last backup: ${relativeTime(state.lastBackupAt)}',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted(context)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _showBackupSheet(context),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Export JSON'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showRestoreSheet(context),
                            icon: const Icon(Icons.restore_rounded, size: 18),
                            label: const Text('Restore'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const SafetyBanner(
              text:
                  'PDF V5 Guide Note: Production cloud object storage, scheduled server backups & encrypted multi-device sync require backend deployment (PostgreSQL + private bucket).',
              icon: Icons.cloud_outlined,
            ),
          ],
        ),
      ),
    );
  }
}
