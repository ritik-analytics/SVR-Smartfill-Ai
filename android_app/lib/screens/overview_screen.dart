import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'templates_screen.dart';
import 'voice_screen.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final st = state.stats;
    final verifiedDocs = (st.documents - st.needsReview).clamp(0, st.documents);
    final progress = st.documents == 0 ? 1.0 : verifiedDocs / st.documents;

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Executive Hero Card
          StaggeredEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SvrColors.navy, Color(0xFF1A2B50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: SvrColors.navy.withValues(alpha: 0.24),
                    blurRadius: 20,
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: SvrColors.lime.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${st.plan.toUpperCase()} PLAN · ${state.session?.role.toUpperCase() ?? 'USER'}',
                            style: const TextStyle(
                              color: SvrColors.lime,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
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
                                  ? '${st.needsReview} दस्तावेज़ समीक्षा के लिए लंबित हैं।'
                                  : '${st.needsReview} document(s) awaiting human review.')
                              : (state.isHindi
                                  ? 'सभी दस्तावेज़ सत्यापित हैं!'
                                  : 'All documents reviewed & ready.'),
                          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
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
                          state.isHindi ? 'सत्यापित' : 'done',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2x2 Animated KPI Stats
          StaggeredEntrance(
            index: 1,
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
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
                  badge: st.needsReview > 0 ? '${st.needsReview} pending' : null,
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
          const SizedBox(height: 18),

          // Quick Action Carousel
          StaggeredEntrance(
            index: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.quickActions,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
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
                        icon: Icons.layers_rounded,
                        label: s.newTemplate,
                        color: SvrColors.violet,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => TemplatesScreen(state: state)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Recent Activity Feed
          StaggeredEntrance(
            index: 3,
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
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                        StatusPill(
                          label: state.isDemo ? 'LOCAL' : 'SYNCED',
                          color: state.isDemo ? SvrColors.warning : SvrColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (state.auditEvents.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text('No recent activity yet.',
                            style: TextStyle(color: AppTheme.muted(context), fontSize: 13)),
                      )
                    else
                      ...state.auditEvents.take(4).map((e) {
                        final icon = e.action.contains('doc')
                            ? Icons.description_outlined
                            : e.action.contains('form')
                                ? Icons.dynamic_form_outlined
                                : e.action.contains('profile')
                                    ? Icons.person_outline_rounded
                                    : Icons.history_rounded;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppTheme.cardAlt(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(icon, size: 17, color: SvrColors.cobalt),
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
                                          fontWeight: FontWeight.w700, fontSize: 13),
                                    ),
                                    Text(
                                      e.action,
                                      style:
                                          TextStyle(fontSize: 11, color: AppTheme.muted(context)),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                relativeTime(e.createdAt),
                                style: TextStyle(fontSize: 11, color: AppTheme.muted(context)),
                              ),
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
            index: 4,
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
