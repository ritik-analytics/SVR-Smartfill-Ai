import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class FormsScreen extends StatefulWidget {
  final AppState state;
  const FormsScreen({super.key, required this.state});

  @override
  State<FormsScreen> createState() => _FormsScreenState();
}

class _FormsScreenState extends State<FormsScreen> {
  String statusFilter = 'all';

  void _openNewFormSheet({FormTemplate? initialTemplate}) {
    final templates = widget.state.templates;
    FormTemplate? selectedTpl =
        initialTemplate ?? (templates.isNotEmpty ? templates.first : null);
    ProfileItem? selectedProfile;
    final titleCtrl = TextEditingController(
      text: selectedTpl != null ? '${selectedTpl.title} — Draft' : 'New Form Record',
    );
    final Map<String, TextEditingController> ctrls = {};
    final Map<String, String> selectValues = {};
    final Map<String, bool> checkValues = {};
    int? lastFilledCount;
    List<String> unmappedLabels = [];
    String status = 'draft';
    List<ValidationIssue> liveIssues = [];

    void syncControllers(FormTemplate? tpl) {
      for (final c in ctrls.values) {
        c.dispose();
      }
      ctrls.clear();
      selectValues.clear();
      checkValues.clear();
      if (tpl == null) return;
      for (final f in tpl.fields) {
        ctrls[f.key] = TextEditingController();
        if (f.type == 'select' && f.options.isNotEmpty) {
          selectValues[f.key] = f.options.first;
          ctrls[f.key]!.text = f.options.first;
        } else if (f.type == 'checkbox') {
          checkValues[f.key] = false;
          ctrls[f.key]!.text = 'false';
        }
      }
    }

    Map<String, String> collectData() {
      final data = <String, String>{};
      for (final e in ctrls.entries) {
        if (e.value.text.trim().isNotEmpty) {
          data[e.key] = e.value.text.trim();
        }
      }
      return data;
    }

    syncControllers(selectedTpl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.90,
            maxChildSize: 0.96,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.state.s.newForm,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                    if (selectedTpl != null)
                      StatusPill(label: 'TPL v${selectedTpl!.version}', color: SvrColors.violet),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Form Title',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                if (templates.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: selectedTpl?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Template (Company / Labour / HR / KYC)',
                      prefixIcon: Icon(Icons.dashboard_customize_rounded),
                    ),
                    items: templates
                        .map((t) => DropdownMenuItem(
                              value: t.id,
                              child: Text('${t.title} (v${t.version})',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (id) {
                      final found = templates.firstWhere((t) => t.id == id);
                      setModal(() {
                        selectedTpl = found;
                        titleCtrl.text = '${found.title} — Draft';
                        lastFilledCount = null;
                        unmappedLabels = [];
                        liveIssues = [];
                        syncControllers(found);
                      });
                    },
                  ),
                const SizedBox(height: 12),

                // Smart Auto-Fill Preview Bar (PDF 4.2 Step 7-8)
                if (selectedTpl != null && widget.state.profiles.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SvrColors.lime.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SvrColors.limeDeep.withValues(alpha: 0.40)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_fix_high_rounded,
                                size: 18, color: SvrColors.navy),
                            const SizedBox(width: 8),
                            Text(widget.state.s.autoFill,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            const Spacer(),
                            if (lastFilledCount != null)
                              StatusPill(
                                label: '$lastFilledCount mapped',
                                color: SvrColors.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: selectedProfile?.id,
                                isExpanded: true,
                                hint: const Text('Choose verified profile'),
                                items: widget.state.profiles
                                    .map((p) => DropdownMenuItem(
                                          value: p.id,
                                          child: Text(p.label, overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (id) => setModal(() {
                                  selectedProfile =
                                      widget.state.profiles.firstWhere((p) => p.id == id);
                                }),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: selectedProfile == null
                                  ? null
                                  : () {
                                      final res = widget.state.matchProfileToTemplate(
                                        profile: selectedProfile!,
                                        fields: selectedTpl!.fields,
                                        controllers: ctrls,
                                      );
                                      setModal(() {
                                        lastFilledCount = res.$1;
                                        unmappedLabels = res.$2;
                                        titleCtrl.text =
                                            '${selectedProfile!.displayName} — ${selectedTpl!.title}';
                                        liveIssues =
                                            validateFormData(selectedTpl, collectData());
                                      });
                                    },
                              child: const Text('Preview Fill'),
                            ),
                          ],
                        ),
                        if (unmappedLabels.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Manual entry needed: ${unmappedLabels.join(', ')}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 14),

                // Dynamic Fields (text, date, tel, email, number, textarea, select, checkbox)
                if (selectedTpl != null)
                  ...selectedTpl!.fields.map((f) {
                    if (f.type == 'select' && f.options.isNotEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DropdownButtonFormField<String>(
                          initialValue: selectValues[f.key],
                          decoration: InputDecoration(
                            labelText: f.requiredField ? '${f.label} *' : f.label,
                          ),
                          items: f.options
                              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModal(() {
                                selectValues[f.key] = v;
                                ctrls[f.key]!.text = v;
                              });
                            }
                          },
                        ),
                      );
                    }
                    if (f.type == 'checkbox') {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.cardAlt(ctx),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.cardBorder(ctx)),
                          ),
                          child: CheckboxListTile(
                            value: checkValues[f.key] ?? false,
                            title: Text(
                              f.requiredField ? '${f.label} *' : f.label,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            onChanged: (v) => setModal(() {
                              final b = v ?? false;
                              checkValues[f.key] = b;
                              ctrls[f.key]!.text = b ? 'true' : 'false';
                            }),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: ctrls[f.key],
                        maxLines: f.type == 'textarea' ? 3 : 1,
                        keyboardType: f.type == 'tel'
                            ? TextInputType.phone
                            : f.type == 'email'
                                ? TextInputType.emailAddress
                                : f.type == 'number'
                                    ? TextInputType.number
                                    : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: f.requiredField ? '${f.label} *' : f.label,
                          hintText: f.type == 'date' ? 'YYYY-MM-DD' : null,
                          suffixIcon: f.type == 'date'
                              ? IconButton(
                                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: ctx,
                                      initialDate: DateTime(1996, 1, 1),
                                      firstDate: DateTime(1940),
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      final iso =
                                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                                      setModal(() => ctrls[f.key]!.text = iso);
                                    }
                                  },
                                )
                              : null,
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Save As Status'),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Draft')),
                    DropdownMenuItem(value: 'review', child: Text('Submit for Review')),
                    DropdownMenuItem(value: 'approved', child: Text('Approved')),
                  ],
                  onChanged: (v) => setModal(() => status = v ?? 'draft'),
                ),
                const SizedBox(height: 12),

                if (liveIssues.isNotEmpty) ...[
                  const Text('AI Validation Warnings (PDF 4.5)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  ...liveIssues.map((i) => IssueCard(issue: i)),
                  const SizedBox(height: 8),
                ],

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setModal(() {
                          liveIssues = validateFormData(selectedTpl, collectData());
                        }),
                        icon: const Icon(Icons.fact_check_outlined, size: 18),
                        label: const Text('Run AI Check'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final data = collectData();
                          final issues = validateFormData(selectedTpl, data);
                          if (status == 'approved' &&
                              issues.any((i) => i.severity == 'error')) {
                            setModal(() => liveIssues = issues);
                            return;
                          }
                          await widget.state.createForm(
                            title: titleCtrl.text.trim().isEmpty
                                ? 'Form Record'
                                : titleCtrl.text.trim(),
                            templateId: selectedTpl?.id,
                            templateVersion: selectedTpl?.version ?? 1,
                            data: data,
                            status: status,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Form record saved successfully!')),
                          );
                        },
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(widget.state.s.save),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SafetyBanner(text: widget.state.s.safetyDisclaimer),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFormDetails(FormRecord f) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(f.title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                StatusPill.forStatus(f.status),
              ],
            ),
            const SizedBox(height: 4),
            Text('Template version: v${f.templateVersion}',
                style: TextStyle(fontSize: 11.5, color: AppTheme.muted(ctx))),
            const SizedBox(height: 12),
            if (f.data.isEmpty)
              const Text('No field values entered yet.')
            else
              ...f.data.entries.map((e) => Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppTheme.cardAlt(ctx),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(e.key.replaceAll('_', ' '),
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.muted(ctx))),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(e.value,
                              style:
                                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  )),
            if (widget.state.isDemo && f.status != 'approved') ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  await widget.state.updateFormStatus(f.id, 'approved');
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.verified_rounded, size: 18),
                label: const Text('Approve Form Record'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final items = widget.state.forms.where((f) {
      if (statusFilter != 'all' && f.status != statusFilter) return false;
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          FilledButton.icon(
            onPressed: _openNewFormSheet,
            icon: const Icon(Icons.auto_fix_high_rounded, size: 19),
            label: Text('${s.newForm} · ${s.autoFill}'),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final opt in [
                  ('all', s.all),
                  ('draft', 'Draft'),
                  ('review', 'Review'),
                  ('approved', 'Approved'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(opt.$2),
                      selected: statusFilter == opt.$1,
                      onSelected: (_) => setState(() => statusFilter = opt.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            EmptyState(
              icon: Icons.dynamic_form_outlined,
              title: 'No forms yet',
              subtitle:
                  'Generate Company, Labour, Attendance, Leave, Advance, or KYC forms with Auto-Fill.',
              actionLabel: s.newForm,
              onAction: _openNewFormSheet,
            )
          else
            ...items.asMap().entries.map((entry) {
              final i = entry.key;
              final f = entry.value;
              return StaggeredEntrance(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openFormDetails(f),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: SvrColors.success.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.assignment_turned_in_rounded,
                                  color: SvrColors.success),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(f.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800, fontSize: 14)),
                                  Text(
                                    '${f.data.length} fields · tpl v${f.templateVersion} · ${relativeTime(f.createdAt)}',
                                    style: TextStyle(
                                        fontSize: 11.5, color: AppTheme.muted(context)),
                                  ),
                                ],
                              ),
                            ),
                            StatusPill.forStatus(f.status),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
