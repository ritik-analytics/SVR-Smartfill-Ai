import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ReportsScreen extends StatelessWidget {
  final AppState state;
  const ReportsScreen({super.key, required this.state});

  void _exportCsv(BuildContext context) {
    if (!state.activeRole.canExportReports) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Role "${state.activeRole.title}" does not have export permission (PDF 4.8).')),
      );
      return;
    }
    final csv = state.exportCsvReport();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text('CSV Report Preview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardAlt(ctx),
                borderRadius: BorderRadius.circular(14),
              ),
              child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: csv));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('CSV report copied to clipboard!')),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy CSV Report'),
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
      builder: (context, _) {
        final verifiedDocs = state.documents.where((d) => d.isVerified).length;
        final approvedForms = state.forms.where((f) => f.status == 'approved').length;

        return Scaffold(
          appBar: AppBar(title: Text(state.s.reportsHub)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Summary cards
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _MiniStat('Verified Docs', '$verifiedDocs / ${state.documents.length}',
                      SvrColors.success),
                  _MiniStat('Approved Forms', '$approvedForms / ${state.forms.length}',
                      SvrColors.cobalt),
                  _MiniStat('AI Alerts', '${state.totalAlertsCount}', SvrColors.warning),
                  _MiniStat('Audit Events', '${state.auditEvents.length}', SvrColors.violet),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _exportCsv(context),
                icon: const Icon(Icons.table_chart_rounded, size: 18),
                label: Text(state.activeRole.canExportReports
                    ? 'Generate & Copy CSV Report'
                    : 'Export Restricted (Role: ${state.activeRole.title})'),
              ),
              const SizedBox(height: 16),

              // Missing Documents Checklist per Employee (PDF 4.4)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Missing Document Checklist',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      ...state.profiles.map((p) {
                        final missing = state.missingDocsForProfile(p);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                missing.isEmpty
                                    ? Icons.check_circle_rounded
                                    : Icons.folder_open_rounded,
                                color: missing.isEmpty ? SvrColors.success : SvrColors.warning,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.displayName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700, fontSize: 13.5)),
                                    Text(
                                      missing.isEmpty
                                          ? 'All core KYC documents attached'
                                          : 'Missing: ${missing.join(', ')}',
                                      style: TextStyle(
                                          fontSize: 11.5, color: AppTheme.muted(context)),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(
                                label: missing.isEmpty ? 'COMPLETE' : '${missing.length} MISSING',
                                color: missing.isEmpty ? SvrColors.success : SvrColors.warning,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Recent Audit Log
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.s.auditLog,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      ...state.auditEvents.take(10).map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(e.detail.isEmpty ? e.action : e.detail,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700, fontSize: 12.5)),
                                      Text(e.action,
                                          style: TextStyle(
                                              fontSize: 11, color: AppTheme.muted(context))),
                                    ],
                                  ),
                                ),
                                Text(relativeTime(e.createdAt),
                                    style: TextStyle(
                                        fontSize: 11, color: AppTheme.muted(context))),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.muted(context))),
            Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }
}
