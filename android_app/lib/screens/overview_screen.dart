import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';
import 'sync_backup_screen.dart';
import 'templates_screen.dart';
import 'voice_screen.dart';
import 'whatsapp_screen.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final st = state.stats;
    final verifiedDocs = (st.documents - st.needsReview).clamp(0, st.documents);
    final progress = st.documents == 0 ? 1.0 : verifiedDocs / st.documents;
    final alerts = state.totalAlertsCount;

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Executive Hero Card with Brand Logo & Completion Ring
          StaggeredEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SvrColors.navy, Color(0xFF172B54)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: SvrColors.navy.withValues(alpha: 0.25),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: SvrColors.lime.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${st.plan.toUpperCase()} · ${state.activeRole.title.toUpperCase()}',
                                style: const TextStyle(
                                  color: SvrColors.lime,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${state.isHindi ? 'नमस्ते' : 'Hello'}, ${state.session?.name.split(' ').first ?? 'Team'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          st.needsReview > 0
                              ? (state.isHindi
                                  ? '${st.needsReview} दस्तावेज़ समीक्षा के लिए लंबित'
                                  : '${st.needsReview} doc(s) awaiting human review')
                              : (state.isHindi
                                  ? 'सभी दस्तावेज़ सत्यापित हैं!'
                                  : 'All documents reviewed & ready.'),
                          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ProgressRing(
                    progress: progress,
                    size: 76,
                    center: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          state.isHindi ? 'सत्यापित' : 'verified',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Live AI Error & Conflict Alert Strip (PDF 4.5)
          if (alerts > 0)
            StaggeredEntrance(
              index: 1,
              child: Card(
                color: SvrColors.warning.withValues(alpha: AppTheme.isDark(context) ? 0.14 : 0.10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: SvrColors.warning.withValues(alpha: 0.35)),
                ),
                child: ListTile(
                  dense: true,
                  onTap: state.openPendingDocs,
                  leading: const Icon(Icons.auto_awesome_rounded, color: SvrColors.warning),
                  title: Text(
                    state.isHindi
                        ? '$alerts AI त्रुटि / कॉन्फ़्लिक्ट चेतावनी'
                        : '$alerts AI Quality / Conflict Alert(s)',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  subtitle: const Text('Tap to review blur, expiry, or DOB mismatches',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: SvrColors.warning),
                ),
              ),
            ),
          const SizedBox(height: 12),

          // 2x2 Animated KPI Stats
          StaggeredEntrance(
            index: 2,
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 1.58,
              children: [
                _KpiCard(
                  label: s.profilesLabel,
                  value: st.profiles,
                  icon: Icons.badge_rounded,
                  accent: SvrColors.cobalt,
                  onTap: () => state.setTab(3),
                ),
                _KpiCard(
                  label: s.documentsLabel,
                  value: st.documents,
                  icon: Icons.description_rounded,
                  accent: SvrColors.warning,
                  badge: st.needsReview > 0 ? '${st.needsReview} review' : null,
                  onTap: () => state.setTab(1),
                ),
                _KpiCard(
                  label: s.templatesLabel,
                  value: st.templates,
                  icon: Icons.dashboard_customize_rounded,
                  accent: SvrColors.violet,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => TemplatesScreen(state: state)),
                  ),
                ),
                _KpiCard(
                  label: s.formsLabel,
                  value: st.forms,
                  icon: Icons.dynamic_form_rounded,
                  accent: SvrColors.success,
                  onTap: () => state.setTab(2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // All V5 Modules Quick Carousel (PDF 4.1 - 4.10)
          StaggeredEntrance(
            index: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.quickActions,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 92,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _ActionPillCard(
                        icon: Icons.document_scanner_rounded,
                        label: s.uploadScan,
                        color: SvrColors.cobalt,
                        onTap: () => state.setTab(1),
                      ),
                      _ActionPillCard(
                        icon: Icons.auto_fix_high_rounded,
                        label: s.autoFill,
                        color: SvrColors.success,
                        onTap: () => state.setTab(2),
                      ),
                      _ActionPillCard(
                        icon: Icons.mic_rounded,
                        label: s.voiceDictate,
                        color: SvrColors.warning,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => VoiceScreen(state: state)),
                        ),
                      ),
                      _ActionPillCard(
                        icon: Icons.forum_rounded,
                        label: 'WhatsApp Intake',
                        color: const Color(0xFF059669),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => WhatsAppScreen(state: state)),
                        ),
                      ),
                      _ActionPillCard(
                        icon: Icons.sync_rounded,
                        label: 'Sync & Backup',
                        color: SvrColors.sky,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => SyncBackupScreen(state: state)),
                        ),
                      ),
                      _ActionPillCard(
                        icon: Icons.assessment_rounded,
                        label: 'Reports / CSV',
                        color: SvrColors.violet,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ReportsScreen(state: state)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Recent Activity Feed
          StaggeredEntrance(
            index: 4,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.recentActivity,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        StatusPill(
                          label: state.offlineMode
                              ? 'QUEUE (${state.syncQueue.length})'
                              : (state.isDemo ? 'LOCAL' : 'SYNCED'),
                          color: state.offlineMode || state.isDemo
                              ? SvrColors.warning
                              : SvrColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...state.auditEvents.take(5).map((e) {
                      final icon = e.action.contains('whatsapp')
                          ? Icons.forum_outlined
                          : e.action.contains('conflict')
                              ? Icons.warning_amber_rounded
                              : e.action.contains('doc')
                                  ? Icons.description_outlined
                                  : e.action.contains('form')
                                      ? Icons.dynamic_form_outlined
                                      : Icons.history_rounded;
                      final iconColor = e.action.contains('conflict')
                          ? SvrColors.warning
                          : e.action.contains('whatsapp')
                              ? SvrColors.success
                              : SvrColors.cobalt;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: iconColor.withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, size: 17, color: iconColor),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.detail.isEmpty ? e.action : e.detail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 12.5),
                                  ),
                                  Text(e.action,
                                      style: TextStyle(
                                          fontSize: 10.5, color: AppTheme.muted(context))),
                                ],
                              ),
                            ),
                            Text(relativeTime(e.createdAt),
                                style:
                                    TextStyle(fontSize: 11, color: AppTheme.muted(context))),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StaggeredEntrance(
            index: 5,
            child: SafetyBanner(text: s.safetyDisclaimer),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final String? badge;
  final VoidCallback onTap;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: SvrColors.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: SvrColors.warning,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted(context),
                      ),
                    ),
                  ),
                  AnimatedCounter(
                    value: value,
                    style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionPillCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionPillCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      margin: const EdgeInsets.only(right: 10),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
