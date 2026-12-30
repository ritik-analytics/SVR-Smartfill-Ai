import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class TemplatesScreen extends StatefulWidget {
  final AppState state;
  const TemplatesScreen({super.key, required this.state});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String category = 'all';

  void _openBuilder() {
    final titleCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'HR & Operations');
    String cat = 'company';
    final fields = <TemplateField>[
      const TemplateField(key: 'full_name', label: 'Full Name', type: 'text', requiredField: true),
      const TemplateField(key: 'phone', label: 'Mobile Number', type: 'tel', requiredField: true),
    ];
    final newLabelCtrl = TextEditingController();
    final optionsCtrl = TextEditingController();
    String newType = 'text';
    bool newRequired = false;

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
                Text(widget.state.s.newTemplate,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Template Title',
                    hintText: 'e.g. Site Safety Induction Form',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: cat,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(value: 'company', child: Text('Company HR')),
                          DropdownMenuItem(value: 'labour', child: Text('Labour')),
                          DropdownMenuItem(value: 'attendance', child: Text('Attendance')),
                          DropdownMenuItem(value: 'leave', child: Text('Leave')),
                          DropdownMenuItem(value: 'advance', child: Text('Advance')),
                          DropdownMenuItem(value: 'government', child: Text('KYC / Govt')),
                          DropdownMenuItem(value: 'general', child: Text('General')),
                        ],
                        onChanged: (v) => setModal(() => cat = v ?? 'company'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: deptCtrl,
                        decoration: const InputDecoration(labelText: 'Department / Site'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Fields (${fields.length})',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ...fields.asMap().entries.map((e) {
                  final i = e.key;
                  final f = e.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.cardAlt(ctx),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${f.label}${f.requiredField ? ' *' : ''}',
                                  style:
                                      const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              Text(
                                '${f.key} · ${f.type}${f.options.isNotEmpty ? ' [${f.options.join('/')}]' : ''}',
                                style: TextStyle(fontSize: 11, color: AppTheme.muted(ctx)),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => setModal(() => fields.removeAt(i)),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.cardBorder(ctx)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Add New Field',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: newLabelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Field Label',
                          hintText: 'e.g. Emergency Contact',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          'text',
                          'number',
                          'date',
                          'tel',
                          'email',
                          'textarea',
                          'select',
                          'checkbox',
                        ]
                            .map((t) => ChoiceChip(
                                  label: Text(t == 'select' ? 'dropdown' : t),
                                  selected: newType == t,
                                  onSelected: (_) => setModal(() => newType = t),
                                ))
                            .toList(),
                      ),
                      if (newType == 'select') ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: optionsCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Dropdown options (comma separated)',
                            hintText: 'Day, Evening, Night',
                          ),
                        ),
                      ],
                      Row(
                        children: [
                          Checkbox(
                            value: newRequired,
                            onChanged: (v) => setModal(() => newRequired = v ?? false),
                          ),
                          const Text('Required rule', style: TextStyle(fontSize: 12.5)),
                          const Spacer(),
                          OutlinedButton.icon(
                            onPressed: () {
                              final label = newLabelCtrl.text.trim();
                              if (label.isEmpty) return;
                              final key = label
                                  .toLowerCase()
                                  .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
                                  .replaceAll(RegExp(r'^_+|_+$'), '');
                              final opts = newType == 'select'
                                  ? optionsCtrl.text
                                      .split(',')
                                      .map((s) => s.trim())
                                      .where((s) => s.isNotEmpty)
                                      .toList()
                                  : const <String>[];
                              setModal(() {
                                fields.add(TemplateField(
                                  key: key.isEmpty ? 'field_${fields.length}' : key,
                                  label: label,
                                  type: newType,
                                  requiredField: newRequired,
                                  options: opts,
                                ));
                                newLabelCtrl.clear();
                                optionsCtrl.clear();
                                newRequired = false;
                              });
                            },
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty || fields.isEmpty) return;
                    await widget.state.createTemplate(FormTemplate(
                      id: '',
                      title: titleCtrl.text.trim(),
                      category: cat,
                      department: deptCtrl.text.trim().isEmpty
                          ? 'All Departments'
                          : deptCtrl.text.trim(),
                      version: 1,
                      fields: fields,
                    ));
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Template v1 saved!')),
                    );
                  },
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: Text(widget.state.s.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final items = widget.state.templates.where((t) {
      if (category != 'all' && t.category != category) return false;
      return true;
    }).toList();

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(s.templates)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openBuilder,
          backgroundColor: SvrColors.navy,
          foregroundColor: SvrColors.lime,
          icon: const Icon(Icons.add_rounded),
          label: Text(s.newTemplate),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['all', 'company', 'labour', 'attendance', 'leave', 'advance', 'government']
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.toUpperCase()),
                            selected: category == c,
                            onSelected: (_) => setState(() => category = c),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              EmptyState(
                icon: Icons.dashboard_customize_outlined,
                title: 'No templates here',
                subtitle: 'Build reusable templates for HR, labour, attendance, leave, or KYC.',
                actionLabel: s.newTemplate,
                onAction: _openBuilder,
              )
            else
              ...items.asMap().entries.map((entry) {
                final i = entry.key;
                final t = entry.value;
                return StaggeredEntrance(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: SvrColors.violet.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(Icons.layers_rounded, color: SvrColors.violet),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800, fontSize: 14)),
                                      Text('${t.department} · ${t.fields.length} fields',
                                          style: TextStyle(
                                              fontSize: 11.5, color: AppTheme.muted(context))),
                                    ],
                                  ),
                                ),
                                StatusPill(label: 'v${t.version}', color: SvrColors.cobalt),
                                if (widget.state.isDemo)
                                  IconButton(
                                    tooltip: 'Bump Version',
                                    icon: const Icon(Icons.upgrade_rounded, size: 19),
                                    onPressed: () => widget.state.bumpTemplateVersion(t.id),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: t.fields
                                  .map((f) => Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.cardAlt(context),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${f.label}${f.requiredField ? ' *' : ''} (${f.type})',
                                          style: TextStyle(
                                              fontSize: 10.5, color: AppTheme.muted(context)),
                                        ),
                                      ))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
