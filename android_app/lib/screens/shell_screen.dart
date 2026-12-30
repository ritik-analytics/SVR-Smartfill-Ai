import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'overview_screen.dart';
import 'documents_screen.dart';
import 'forms_screen.dart';
import 'profiles_screen.dart';
import 'more_screen.dart';
import 'templates_screen.dart';
import 'voice_screen.dart';

class ShellScreen extends StatelessWidget {
  final AppState state;
  const ShellScreen({super.key, required this.state});

  void _openQuickActions(BuildContext context) {
    final s = state.s;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.quickActions, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.15,
              children: [
                _QuickTile(
                  icon: Icons.document_scanner_rounded,
                  label: s.uploadScan,
                  color: SvrColors.cobalt,
                  onTap: () {
                    Navigator.pop(ctx);
                    state.setTab(1);
                  },
                ),
                _QuickTile(
                  icon: Icons.auto_awesome_rounded,
                  label: s.newForm,
                  color: SvrColors.success,
                  onTap: () {
                    Navigator.pop(ctx);
                    state.setTab(2);
                  },
                ),
                _QuickTile(
                  icon: Icons.person_add_alt_1_rounded,
                  label: s.newProfile,
                  color: SvrColors.violet,
                  onTap: () {
                    Navigator.pop(ctx);
                    state.setTab(3);
                  },
                ),
                _QuickTile(
                  icon: Icons.mic_rounded,
                  label: s.voiceDictate,
                  color: SvrColors.warning,
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => VoiceScreen(state: state)),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TemplatesScreen(state: state)),
                );
              },
              icon: const Icon(Icons.dashboard_customize_rounded, size: 18),
              label: Text(s.templates),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final dark = AppTheme.isDark(context);
    final titles = [s.navOverview, s.navDocs, s.navForms, s.navProfiles, s.navMore];
    final pages = [
      OverviewScreen(state: state),
      DocumentsScreen(state: state),
      FormsScreen(state: state),
      ProfilesScreen(state: state),
      MoreScreen(state: state),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const SvrLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titles[state.currentTab],
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: state.isDemo ? SvrColors.warning : SvrColors.success,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${state.session?.orgName ?? 'SVR'} · ${state.isDemo ? s.demoMode : s.liveApi}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.muted(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: state.toggleLanguage,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(44, 34),
              backgroundColor: dark ? SvrColors.darkCardAlt : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppTheme.cardBorder(context)),
              ),
            ),
            child: Text(
              state.isHindi ? 'EN' : 'हि',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: dark ? SvrColors.lime : SvrColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: state.toggleTheme,
            tooltip: 'Toggle theme',
            icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, size: 21),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        child: KeyedSubtree(
          key: ValueKey('${state.currentTab}_${state.isHindi}'),
          child: pages[state.currentTab],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openQuickActions(context),
        backgroundColor: dark ? SvrColors.lime : SvrColors.navy,
        foregroundColor: dark ? SvrColors.navy : SvrColors.lime,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? SvrColors.darkCard : Colors.white,
          border: Border(top: BorderSide(color: AppTheme.cardBorder(context))),
        ),
        child: NavigationBar(
          height: 68,
          elevation: 0,
          backgroundColor: Colors.transparent,
          indicatorColor: (dark ? SvrColors.lime : SvrColors.navy).withValues(alpha: 0.14),
          selectedIndex: state.currentTab,
          onDestinationSelected: state.setTab,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded,
                  color: dark ? SvrColors.lime : SvrColors.navy),
              label: s.navOverview,
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: state.stats.needsReview > 0,
                label: Text('${state.stats.needsReview}'),
                child: const Icon(Icons.description_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: state.stats.needsReview > 0,
                label: Text('${state.stats.needsReview}'),
                child: Icon(Icons.description_rounded,
                    color: dark ? SvrColors.lime : SvrColors.navy),
              ),
              label: s.navDocs,
            ),
            NavigationDestination(
              icon: const Icon(Icons.dynamic_form_outlined),
              selectedIcon: Icon(Icons.dynamic_form_rounded,
                  color: dark ? SvrColors.lime : SvrColors.navy),
              label: s.navForms,
            ),
            NavigationDestination(
              icon: const Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge_rounded,
                  color: dark ? SvrColors.lime : SvrColors.navy),
              label: s.navProfiles,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_rounded),
              selectedIcon: Icon(Icons.menu_rounded,
                  color: dark ? SvrColors.lime : SvrColors.navy),
              label: s.navMore,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
