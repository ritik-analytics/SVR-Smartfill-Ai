import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';
import 'sync_backup_screen.dart';
import 'templates_screen.dart';
import 'voice_screen.dart';
import 'whatsapp_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppState state;
  const MoreScreen({super.key, required this.state});

  void _openTeamAndRoles(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String role = 'hr_supervisor';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            children: [
              Text(state.s.teamRoles,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),

              // 5-Role Permissions Matrix (PDF Section 3)
              const Text('Role Permissions & Switcher (PDF Sec 3)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              ...RoleSpec.all.map((r) {
                final isCurrent = state.session?.role == r.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? SvrColors.lime.withValues(alpha: 0.16)
                        : AppTheme.cardAlt(ctx),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: isCurrent ? SvrColors.limeDeep : AppTheme.cardBorder(ctx)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.title,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            Text(r.summary,
                                style: TextStyle(fontSize: 11, color: AppTheme.muted(ctx))),
                          ],
                        ),
                      ),
                      if (state.isDemo)
                        TextButton(
                          onPressed: isCurrent
                              ? null
                              : () async {
                                  await state.switchDemoRole(r.id);
                                  setModal(() {});
                                },
                          child: Text(isCurrent ? 'Active' : 'Switch'),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              const Text('Workspace Members',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              ...state.team.map((m) => Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.cardAlt(ctx),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: SvrColors.navy,
                          foregroundColor: SvrColors.lime,
                          radius: 17,
                          child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : 'M'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(m.email,
                                  style: TextStyle(fontSize: 11, color: AppTheme.muted(ctx))),
                            ],
                          ),
                        ),
                        StatusPill.forStatus(m.role),
                      ],
                    ),
                  )),
              const SizedBox(height: 10),
              if (state.isDemo) ...[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Member Name'),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: role,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'hr_supervisor', child: Text('HR / Sup')),
                        DropdownMenuItem(value: 'staff', child: Text('Staff')),
                        DropdownMenuItem(value: 'individual', child: Text('Individual')),
                      ],
                      onChanged: (v) => setModal(() => role = v ?? 'staff'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  if (emailCtrl.text.trim().isEmpty) return;
                  await state.addMember(
                    nameCtrl.text.trim().isEmpty ? 'Team Member' : nameCtrl.text.trim(),
                    emailCtrl.text.trim(),
                    role,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Invite Member'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openBilling(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(state.s.plansBilling,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            // Live Usage Meters (PDF 4.11)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current Month Usage',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                    const SizedBox(height: 8),
                    _UsageBar('OCR Documents', state.documents.length, 2000, SvrColors.cobalt),
                    const SizedBox(height: 8),
                    _UsageBar('Workspace Members', state.team.length, 15, SvrColors.success),
                    const SizedBox(height: 8),
                    _UsageBar('Storage Used (MB)', state.documents.length * 2, 25000, SvrColors.violet),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...state.plans.map((p) {
              final active = state.stats.plan.toLowerCase() == p.id.toLowerCase();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: active ? SvrColors.navy : AppTheme.cardAlt(ctx),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: active ? SvrColors.lime : AppTheme.cardBorder(ctx),
                    width: active ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(p.name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                      color: active ? Colors.white : null)),
                              if (active) ...[
                                const SizedBox(width: 8),
                                const StatusPill(label: 'CURRENT', color: SvrColors.lime),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.membersLimit} users · ${p.docsLimit} OCR/mo · ${p.storageLimit}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: active ? const Color(0xFFCBD5E1) : AppTheme.muted(ctx),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      p.priceLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        color: active ? SvrColors.lime : SvrColors.cobalt,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            SafetyBanner(text: state.billingNote, icon: Icons.payments_outlined),
          ],
        ),
      ),
    );
  }

  void _openServerSheet(BuildContext context) {
    final ctrl = TextEditingController(text: state.apiUrl);
    String statusMsg = state.connectionStatus;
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
              Text(state.s.serverSettings,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'FastAPI Server URL'),
              ),
              const SizedBox(height: 8),
              Text('Status: $statusMsg',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await state.updateApiUrl(ctrl.text);
                        final res = await state.pingServer();
                        setModal(() => statusMsg = res);
                      },
                      child: const Text('Test Ping'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await state.updateApiUrl(ctrl.text);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                      },
                      child: Text(state.s.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final ses = state.session;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Brand Profile Banner with real logo
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SvrColors.navy,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const SvrLogo(size: 50, showGlow: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ses?.name ?? 'User',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800)),
                    Text(ses?.email ?? '',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                    const SizedBox(height: 5),
                    StatusPill(
                      label: '${state.activeRole.title.toUpperCase()} · ${ses?.plan.toUpperCase() ?? 'FREE'}',
                      color: SvrColors.lime,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Core V5 Modules
        Card(
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.dashboard_customize_rounded,
                color: SvrColors.violet,
                title: s.templates,
                subtitle: '${state.templates.length} versioned templates (HR, Labour, KYC)',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TemplatesScreen(state: state)),
                ),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.mic_rounded,
                color: SvrColors.warning,
                title: s.voiceAssistant,
                subtitle: 'Hindi/English commands with confirmation',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => VoiceScreen(state: state)),
                ),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.forum_rounded,
                color: const Color(0xFF059669),
                title: s.whatsappHub,
                subtitle: '${state.whatsappInbox.length} consented intake item(s)',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WhatsAppScreen(state: state)),
                ),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.sync_rounded,
                color: SvrColors.sky,
                title: s.syncBackup,
                subtitle:
                    '${state.syncQueue.length} queued · ${state.syncConflicts.length} conflict(s)',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SyncBackupScreen(state: state)),
                ),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.assessment_rounded,
                color: SvrColors.cobalt,
                title: s.reportsHub,
                subtitle: 'CSV export, missing docs & audit log',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReportsScreen(state: state)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Governance & Settings
        Card(
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.admin_panel_settings_rounded,
                color: SvrColors.cobalt,
                title: s.teamRoles,
                subtitle: '5 RBAC roles · ${state.team.length} members',
                onTap: () => _openTeamAndRoles(context),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.currency_rupee_rounded,
                color: SvrColors.success,
                title: s.plansBilling,
                subtitle: 'Free Trial · Basic · Professional · Business',
                onTap: () => _openBilling(context),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.dns_rounded,
                color: SvrColors.navySoft,
                title: s.serverSettings,
                subtitle: state.apiUrl,
                onTap: () => _openServerSheet(context),
              ),
              const Divider(indent: 62),
              SwitchListTile(
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: SvrColors.violet.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.dark_mode_rounded, color: SvrColors.violet, size: 19),
                ),
                title: const Text('Dark Mode',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                value: state.darkMode,
                onChanged: (_) => state.toggleTheme(),
              ),
              const Divider(indent: 62),
              SwitchListTile(
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: SvrColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.translate_rounded, color: SvrColors.warning, size: 19),
                ),
                title: const Text('हिन्दी भाषा (Hindi UI)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                value: state.isHindi,
                onChanged: (_) => state.toggleLanguage(),
              ),
              if (state.isDemo) ...[
                const Divider(indent: 62),
                _MenuRow(
                  icon: Icons.restart_alt_rounded,
                  color: SvrColors.warning,
                  title: 'Reset Demo Workspace Data',
                  subtitle: 'Restore initial V5 sample dataset',
                  onTap: () async {
                    await state.resetDemoData();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Demo workspace data reset.')),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: state.signOut,
          style: OutlinedButton.styleFrom(
            foregroundColor: SvrColors.danger,
            side: BorderSide(color: SvrColors.danger.withValues(alpha: 0.4)),
          ),
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(s.signOut),
        ),
        const SizedBox(height: 14),
        SafetyBanner(text: s.idMaskNotice, icon: Icons.shield_outlined),
      ],
    );
  }
}

class _UsageBar extends StatelessWidget {
  final String label;
  final int used;
  final int limit;
  final Color color;
  const _UsageBar(this.label, this.used, this.limit, this.color);

  @override
  Widget build(BuildContext context) {
    final pct = (used / limit).clamp(0.03, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            Text('$used / $limit',
                style: TextStyle(fontSize: 11.5, color: AppTheme.muted(context))),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: AppTheme.cardAlt(context),
            color: color,
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text(subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: AppTheme.muted(context))),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    );
  }
}
