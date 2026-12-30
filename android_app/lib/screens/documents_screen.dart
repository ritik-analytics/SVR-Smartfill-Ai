import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DocumentsScreen extends StatefulWidget {
  final AppState state;
  const DocumentsScreen({super.key, required this.state});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  String filter = 'all'; // all | needs_review | verified | alerts
  String query = '';
  bool folderView = false;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    if (widget.state.pendingDocFilter != null) {
      filter = widget.state.pendingDocFilter!;
      widget.state.clearPendingDocFilter();
    }
  }

  Future<void> _pickAndUpload() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      setState(() => uploading = true);
      final bytes = await file.readAsBytes();
      final doc = await widget.state.uploadDocument(
        filename: file.name,
        bytes: bytes,
        docType: detectDocType(file.name, ''),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uploaded ${doc.filename} (${doc.docType}). Review OCR text.')),
      );
      _openReviewSheet(doc);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload error: $e')),
      );
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> _quickSampleScan() async {
    setState(() => uploading = true);
    final ts = DateTime.now().millisecondsSinceEpoch % 10000;
    final sample =
        'Name: Kavita Joshi\nFather Name: Prakash Joshi\nDOB: 1995-09-12\nPhone: +91 98111 22334\nAddress: 28 Civil Lines, Lucknow, UP 226001\nAadhaar: 4123 5678 9012\nNote: Sample scan queued for human verification.';
    final doc = await widget.state.uploadDocument(
      filename: 'kavita_aadhaar_scan_$ts.jpg',
      bytes: Uint8List.fromList(sample.codeUnits),
      docType: 'Aadhaar',
      confidence: 68,
      isBlurry: true,
      mockOcrText: sample,
      expiryDate: DateTime.now().add(const Duration(days: 30)).toIso8601String().split('T').first,
    );
    setState(() => uploading = false);
    if (!mounted) return;
    _openReviewSheet(doc);
  }

  void _openReviewSheet(DocumentItem doc) {
    final textCtrl = TextEditingController(text: doc.extractedText);
    String selectedType = doc.docType;
    String? linkedProfileId = doc.profileId;
    final suggestions = suggestFieldsFromOcr(doc.extractedText);
    final docTypes = [
      'Aadhaar',
      'PAN',
      'Voter ID',
      'Passport',
      'Marksheet',
      'Joining Document',
      'Labour Card',
      'KYC / General',
    ];
    if (!docTypes.contains(selectedType)) docTypes.add(selectedType);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final linkedProfile =
              widget.state.profiles.where((p) => p.id == linkedProfileId).firstOrNull;
          final liveIssues = analyzeDocument(
            doc.copyWith(extractedText: textCtrl.text, docType: selectedType),
            allDocs: widget.state.documents,
            linkedProfile: linkedProfile,
          );
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.86,
            maxChildSize: 0.96,
            minChildSize: 0.5,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        doc.filename,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    StatusPill.forStatus(doc.status),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusPill(label: selectedType.toUpperCase(), color: SvrColors.cobalt),
                    StatusPill(
                      label: 'CONFIDENCE ${doc.confidence}%',
                      color: doc.confidence >= 80 ? SvrColors.success : SvrColors.warning,
                    ),
                    if (doc.source == 'whatsapp')
                      const StatusPill(label: 'WHATSAPP INTAKE', color: SvrColors.success),
                    if (doc.expiryDate != null && doc.expiryDate!.isNotEmpty)
                      StatusPill(label: 'EXP ${doc.expiryDate}', color: SvrColors.violet),
                  ],
                ),
                const SizedBox(height: 12),

                // AI Quality & Conflict Detection Warnings (PDF 4.1 & 4.5)
                if (liveIssues.isNotEmpty) ...[
                  const Text('AI Error & Quality Checks',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  ...liveIssues.map((iss) => IssueCard(issue: iss)),
                  const SizedBox(height: 8),
                ],

                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedType,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Doc Type (Auto-Suggested)'),
                        items: docTypes
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setModal(() => selectedType = v ?? selectedType),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: linkedProfileId,
                        isExpanded: true,
                        hint: const Text('Link profile'),
                        decoration: const InputDecoration(labelText: 'Employee Folder'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Unassigned')),
                          ...widget.state.profiles.map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.displayName, overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (v) => setModal(() => linkedProfileId = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (suggestions.isNotEmpty) ...[
                  const Text('Extracted Field Suggestions (IDs Masked)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: suggestions.entries
                        .map((e) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: SvrColors.cobalt.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: SvrColors.cobalt.withValues(alpha: 0.2)),
                              ),
                              child: Text(
                                '${e.key}: ${e.value}',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Extracted OCR Text (Editable)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: textCtrl.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('OCR text exported to clipboard.')),
                        );
                      },
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text('Export'),
                    ),
                  ],
                ),
                TextField(
                  controller: textCtrl,
                  maxLines: 7,
                  onChanged: (_) => setModal(() {}),
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                  decoration: const InputDecoration(hintText: 'OCR text...'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (suggestions.isNotEmpty) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final label = suggestions['name'] ?? doc.filename;
                            await widget.state.saveProfile(
                              existingId: linkedProfileId,
                              label: linkedProfile?.label ?? label,
                              fields: {
                                if (linkedProfile != null) ...linkedProfile.fields,
                                ...suggestions,
                              },
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(linkedProfile != null
                                      ? 'Updated profile "${linkedProfile.displayName}"!'
                                      : 'Created profile "$label"!')),
                            );
                          },
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                          label: Text(widget.state.s.extractToProfile),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await widget.state.updateDocumentReview(
                            id: doc.id,
                            status: 'verified',
                            extractedText: textCtrl.text,
                            docType: selectedType,
                            profileId: linkedProfileId,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Document approved & verified!')),
                          );
                        },
                        icon: const Icon(Icons.verified_rounded, size: 17),
                        label: Text(widget.state.s.verifyNow),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDocCard(DocumentItem d, int index) {
    final p = widget.state.profiles.where((x) => x.id == d.profileId).firstOrNull;
    final issues = analyzeDocument(d, allDocs: widget.state.documents, linkedProfile: p);
    final isPdf = d.filename.toLowerCase().endsWith('.pdf');
    return StaggeredEntrance(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openReviewSheet(d),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: (isPdf ? SvrColors.danger : SvrColors.cobalt)
                              .withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                          color: isPdf ? SvrColors.danger : SvrColors.cobalt,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.filename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                            Text(
                              '${d.docType} · ${d.confidence}% · ${p?.displayName ?? 'Unassigned'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: AppTheme.muted(context)),
                            ),
                          ],
                        ),
                      ),
                      StatusPill.forStatus(d.status),
                    ],
                  ),
                  if (issues.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: issues
                          .map((iss) => StatusPill(
                                label: iss.title.toUpperCase(),
                                color:
                                    iss.severity == 'error' ? SvrColors.danger : SvrColors.warning,
                                icon: Icons.warning_amber_rounded,
                              ))
                          .toList(),
                    ),
                  ],
                  if (d.preview.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.cardAlt(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        d.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5, height: 1.35, color: AppTheme.muted(context)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final items = widget.state.documents.where((d) {
      final p = widget.state.profiles.where((x) => x.id == d.profileId).firstOrNull;
      final hasAlert =
          analyzeDocument(d, allDocs: widget.state.documents, linkedProfile: p).isNotEmpty;
      if (filter == 'alerts' && !hasAlert) return false;
      if (filter != 'all' && filter != 'alerts' && d.status != filter) return false;
      if (query.trim().isNotEmpty) {
        final q = query.toLowerCase();
        return d.filename.toLowerCase().contains(q) ||
            d.docType.toLowerCase().contains(q) ||
            d.extractedText.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: SvrColors.cobalt.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.document_scanner_rounded,
                            color: SvrColors.cobalt, size: 25),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.uploadScan,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            Text(
                              'Auto-detect: Aadhaar, PAN, Passport, Labour, Marksheet',
                              style: TextStyle(fontSize: 11.5, color: AppTheme.muted(context)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: uploading ? null : _pickAndUpload,
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: Text(uploading ? 'Uploading...' : 'Pick File'),
                        ),
                      ),
                      if (widget.state.isDemo) ...[
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: uploading ? null : _quickSampleScan,
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('Blur Sample'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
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
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => setState(() => folderView = !folderView),
                tooltip: folderView ? 'List View' : 'Folder View',
                icon: Icon(folderView ? Icons.view_list_rounded : Icons.folder_copy_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final opt in [
                  ('all', s.all),
                  ('needs_review', s.needsReview),
                  ('alerts', s.aiAlerts),
                  ('verified', s.verified),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(opt.$2),
                      selected: filter == opt.$1,
                      onSelected: (_) => setState(() => filter = opt.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            EmptyState(
              icon: Icons.description_outlined,
              title: 'No documents match',
              subtitle: 'Upload a PDF or image scan to run OCR, type detection, and error checks.',
              actionLabel: s.uploadScan,
              onAction: _pickAndUpload,
            )
          else if (!folderView)
            ...items.asMap().entries.map((e) => _buildDocCard(e.value, e.key))
          else ...[
            // Per-employee Folder View (PDF Section 4.4)
            ...widget.state.profiles.map((p) {
              final folderDocs = items.where((d) => d.profileId == p.id).toList();
              final missing = widget.state.missingDocsForProfile(p);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ExpansionTile(
                    initiallyExpanded: folderDocs.isNotEmpty,
                    leading: const Icon(Icons.folder_rounded, color: SvrColors.cobalt),
                    title: Text(p.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: Text(
                      '${folderDocs.length} doc(s) · ${missing.isEmpty ? 'Complete' : '${missing.length} missing'}',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.muted(context)),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    children: [
                      if (missing.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SafetyBanner(
                            text: 'Missing recommended docs: ${missing.join(', ')}',
                            accent: SvrColors.warning,
                            icon: Icons.folder_off_outlined,
                          ),
                        ),
                      ...folderDocs.asMap().entries.map((e) => _buildDocCard(e.value, e.key)),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
