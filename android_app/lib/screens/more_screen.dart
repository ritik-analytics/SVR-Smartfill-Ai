import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'templates_screen.dart';
import 'voice_screen.dart';

class MoreScreen extends StatelessWidget {
  final AppState state;
  const MoreScreen({super.key, required this.state});

  void _openTeam(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String role = 'staff';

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
              Text(state.s.teamRoles,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (state.team.isEmpty)
                const Text('No team members loaded (owner/admin role required).')
              else
                ...state.team.map((m) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardAlt(ctx),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: SvrColors.navy,
                            foregroundColor: SvrColors.lime,
                            child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : 'M'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(m.email,
                                    style: TextStyle(fontSize: 11.5, color: AppTheme.muted(ctx))),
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
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'manager', child: Text('Manager')),
                        DropdownMenuItem(value: 'staff', child: Text('Staff')),
                        DropdownMenuItem(value: 'viewer', child: Text('Viewer')),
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
                  try {
                    await state.addMember(
                      nameCtrl.text.trim().isEmpty ? 'Team Member' : nameCtrl.text.trim(),
                      emailCtrl.text.trim(),
                      role,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Team member added!')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$e')),
                    );
                  }
                },
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Add Member'),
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
        initialChildSize: 0.72,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(state.s.plansBilling,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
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
                              Text(
                                p.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.5,
                                  color: active ? Colors.white : null,
                                ),
                              ),
                              if (active) ...[
                                const SizedBox(width: 8),
                                const StatusPill(label: 'CURRENT', color: SvrColors.lime),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.membersLimit} members · ${p.docsLimit} docs/month',
                            style: TextStyle(
                              fontSize: 12,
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
                        fontSize: 17,
                        color: active ? SvrColors.lime : SvrColors.cobalt,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            SafetyBanner(text: state.billingNote, icon: Icons.payments_outlined),
          ],
        ),
      ),
    );
  }

  void _openAudit(BuildContext context) {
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
            Text(state.s.auditLog,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (state.auditEvents.isEmpty)
              const Text('No audit events available.')
            else
              ...state.auditEvents.map((e) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      radius: 17,
                      child: Icon(Icons.history_rounded, size: 17),
                    ),
                    title: Text(e.detail.isEmpty ? e.action : e.detail,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(e.action, style: const TextStyle(fontSize: 11.5)),
                    trailing: Text(relativeTime(e.createdAt),
                        style: TextStyle(fontSize: 11, color: AppTheme.muted(ctx))),
                  )),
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
        // Profile summary banner
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SvrColors.navy,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const SvrLogo(size: 48),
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
                    const SizedBox(height: 4),
                    StatusPill(
                      label: '${ses?.role.toUpperCase() ?? 'USER'} · ${ses?.plan.toUpperCase() ?? 'FREE'}',
                      color: SvrColors.lime,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Card(
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.dashboard_customize_rounded,
                color: SvrColors.violet,
                title: s.templates,
                subtitle: '${state.templates.length} reusable templates',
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
                subtitle: 'Hindi (hi-IN) + English (en-IN)',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => VoiceScreen(state: state)),
                ),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.groups_rounded,
                color: SvrColors.cobalt,
                title: s.teamRoles,
                subtitle: '${state.team.length} workspace members',
                onTap: () => _openTeam(context),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.currency_rupee_rounded,
                color: SvrColors.success,
                title: s.plansBilling,
                subtitle: 'Current: ${state.stats.plan.toUpperCase()}',
                onTap: () => _openBilling(context),
              ),
              const Divider(indent: 62),
              _MenuRow(
                icon: Icons.history_rounded,
                color: SvrColors.navySoft,
                title: s.auditLog,
                subtitle: '${state.auditEvents.length} recorded events',
                onTap: () => _openAudit(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.dns_rounded,
                color: SvrColors.cobalt,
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
                title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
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
                  subtitle: 'Restore initial sample profiles, docs & forms',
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
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: state.signOut,
          style: OutlinedButton.styleFrom(
            foregroundColor: SvrColors.danger,
            side: BorderSide(color: SvrColors.danger.withValues(alpha: 0.4)),
          ),
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(s.signOut),
        ),
        const SizedBox(height: 16),
        SafetyBanner(text: s.idMaskNotice, icon: Icons.shield_outlined),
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
          style: TextStyle(fontSize: 12, color: AppTheme.muted(context))),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    );
  }
}
