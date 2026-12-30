import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ProfilesScreen extends StatefulWidget {
  final AppState state;
  const ProfilesScreen({super.key, required this.state});

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  String query = '';

  void _openProfileEditor({ProfileItem? existing}) {
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final nameCtrl = TextEditingController(text: existing?.fields['name'] ?? '');
    final fatherCtrl = TextEditingController(text: existing?.fields['father_name'] ?? '');
    final dobCtrl = TextEditingController(text: existing?.fields['dob'] ?? '');
    final phoneCtrl = TextEditingController(text: existing?.fields['phone'] ?? '');
    final emailCtrl = TextEditingController(text: existing?.fields['email'] ?? '');
    final addressCtrl = TextEditingController(text: existing?.fields['address'] ?? '');
    final roleCtrl = TextEditingController(text: existing?.fields['designation'] ?? '');
    final nomineeCtrl = TextEditingController(text: existing?.fields['nominee'] ?? '');
    final emergencyCtrl = TextEditingController(text: existing?.fields['emergency_contact'] ?? '');
    final aadhaarCtrl = TextEditingController(text: existing?.fields['aadhaar_masked'] ?? '');

    final extraKeys = (existing?.fields.keys ?? const <String>[])
        .where((k) => ![
              'name',
              'father_name',
              'dob',
              'phone',
              'email',
              'address',
              'designation',
              'nominee',
              'emergency_contact',
              'aadhaar_masked',
            ].contains(k))
        .map((k) => (TextEditingController(text: k), TextEditingController(text: existing!.fields[k])))
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.84,
            maxChildSize: 0.95,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Text(
                  existing == null ? widget.state.s.newProfile : 'Edit Profile',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                SafetyBanner(
                  text: widget.state.s.idMaskNotice,
                  icon: Icons.shield_outlined,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Profile Label (e.g. Site Supervisor — Arjun)',
                    prefixIcon: Icon(Icons.label_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fatherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Father / Guardian Name',
                    prefixIcon: Icon(Icons.family_restroom_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dobCtrl,
                        decoration: const InputDecoration(
                          labelText: 'DOB (YYYY-MM-DD)',
                          prefixIcon: Icon(Icons.cake_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Designation / Trade',
                    prefixIcon: Icon(Icons.work_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nomineeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nominee',
                          prefixIcon: Icon(Icons.people_outline_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: emergencyCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Emergency Phone',
                          prefixIcon: Icon(Icons.emergency_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: aadhaarCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Masked ID (auto-masked on save)',
                    hintText: 'XXXX-XXXX-4821',
                    prefixIcon: Icon(Icons.fingerprint_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Custom Fields',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                    TextButton.icon(
                      onPressed: () => setModal(() {
                        extraKeys.add((TextEditingController(), TextEditingController()));
                      }),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add Field'),
                    ),
                  ],
                ),
                ...extraKeys.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final pair = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pair.$1,
                            decoration: const InputDecoration(hintText: 'key'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: pair.$2,
                            decoration: const InputDecoration(hintText: 'value'),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setModal(() => extraKeys.removeAt(idx)),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    final label = labelCtrl.text.trim().isEmpty
                        ? (nameCtrl.text.trim().isEmpty ? 'Untitled Profile' : nameCtrl.text.trim())
                        : labelCtrl.text.trim();
                    final map = <String, String>{
                      'name': nameCtrl.text.trim(),
                      'father_name': fatherCtrl.text.trim(),
                      'dob': dobCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim(),
                      'email': emailCtrl.text.trim(),
                      'designation': roleCtrl.text.trim(),
                      'nominee': nomineeCtrl.text.trim(),
                      'emergency_contact': emergencyCtrl.text.trim(),
                      'aadhaar_masked': maskSensitiveId(aadhaarCtrl.text.trim()),
                      'address': addressCtrl.text.trim(),
                    }..removeWhere((_, v) => v.isEmpty);
                    for (final pair in extraKeys) {
                      final k = pair.$1.text.trim();
                      final v = pair.$2.text.trim();
                      if (k.isNotEmpty && v.isNotEmpty) map[k] = v;
                    }
                    await widget.state.saveProfile(
                      existingId: existing?.id,
                      label: label,
                      fields: map,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Saved profile "$label".')),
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
    final list = widget.state.profiles.where((p) {
      if (query.trim().isEmpty) return true;
      final q = query.toLowerCase();
      return p.label.toLowerCase().contains(q) ||
          p.displayName.toLowerCase().contains(q) ||
          p.phone.toLowerCase().contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    hintText: s.search,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _openProfileEditor(),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(widget.state.isHindi ? 'नया' : 'Add'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.badge_outlined,
              title: 'No profiles yet',
              subtitle: 'Save applicant or employee details once and auto-fill any form template.',
              actionLabel: s.newProfile,
              onAction: () => _openProfileEditor(),
            )
          else
            ...list.asMap().entries.map((entry) {
              final i = entry.key;
              final p = entry.value;
              final initials = p.displayName
                  .split(' ')
                  .where((w) => w.isNotEmpty)
                  .take(2)
                  .map((w) => w[0].toUpperCase())
                  .join();
              final completeness = (p.filledCount / 8).clamp(0.15, 1.0);
              return StaggeredEntrance(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openProfileEditor(existing: p),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [SvrColors.navyMid, SvrColors.cobalt],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initials.isEmpty ? 'P' : initials,
                                    style: const TextStyle(
                                      color: SvrColors.lime,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800, fontSize: 14.5),
                                      ),
                                      Text(
                                        [
                                          if (p.fields['designation']?.isNotEmpty == true)
                                            p.fields['designation']!,
                                          if (p.phone.isNotEmpty) p.phone,
                                        ].join(' · '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 12, color: AppTheme.muted(context)),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusPill(
                                  label: '${p.filledCount} fields',
                                  color: SvrColors.cobalt,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: completeness,
                                      minHeight: 6,
                                      backgroundColor: AppTheme.cardAlt(context),
                                      color: SvrColors.success,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                if (p.fields['aadhaar_masked']?.isNotEmpty == true)
                                  Text(
                                    p.fields['aadhaar_masked']!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.muted(context),
                                    ),
                                  ),
                              ],
                            ),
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
