import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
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
  String filter = 'all'; // all | needs_review | verified
  String query = '';
  bool uploading = false;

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
        docType: file.extension?.toLowerCase() == 'pdf' ? 'PDF Document' : 'Image Scan',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uploaded ${doc.filename}. Review extracted text.')),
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
      filename: 'sample_kyc_scan_$ts.jpg',
      bytes: Uint8List.fromList(sample.codeUnits),
      docType: 'KYC Scan (Sample)',
      mockOcrText: sample,
    );
    setState(() => uploading = false);
    if (!mounted) return;
    _openReviewSheet(doc);
  }

  void _openReviewSheet(DocumentItem doc) {
    final textCtrl = TextEditingController(text: doc.extractedText);
    final suggestions = suggestFieldsFromOcr(doc.extractedText);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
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
            Text(
              '${doc.docType} · ${relativeTime(doc.createdAt)}',
              style: TextStyle(fontSize: 12, color: AppTheme.muted(ctx)),
            ),
            const SizedBox(height: 14),
            SafetyBanner(text: widget.state.s.safetyDisclaimer, accent: SvrColors.warning),
            const SizedBox(height: 16),
            if (suggestions.isNotEmpty) ...[
              const Text('Detected Field Suggestions (auto-masked IDs)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: suggestions.entries
                    .map((e) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: SvrColors.cobalt.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: SvrColors.cobalt.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            '${e.key}: ${e.value}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],
            const Text('Extracted OCR Text (Editable)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            TextField(
              controller: textCtrl,
              maxLines: 8,
              style: const TextStyle(fontSize: 13, height: 1.45),
              decoration: const InputDecoration(
                hintText: 'OCR extracted text appears here...',
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (suggestions.isNotEmpty) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final label = suggestions['name'] ?? doc.filename;
                        await widget.state.saveProfile(
                          label: label,
                          fields: suggestions,
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Profile "$label" created from OCR suggestions!')),
                        );
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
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
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Marked as verified.')),
                      );
                    },
                    icon: const Icon(Icons.verified_rounded, size: 18),
                    label: Text(widget.state.s.verifyNow),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final items = widget.state.documents.where((d) {
      if (filter != 'all' && d.status != filter) return false;
      if (query.trim().isNotEmpty) {
        final q = query.toLowerCase();
        return d.filename.toLowerCase().contains(q) || d.extractedText.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Upload dropzone card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: SvrColors.cobalt.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(Icons.document_scanner_rounded,
                            color: SvrColors.cobalt, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.uploadScan,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            Text(
                              'PDF · JPG · PNG · WEBP (OCR eng+hin)',
                              style: TextStyle(fontSize: 12, color: AppTheme.muted(context)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: uploading ? null : _pickAndUpload,
                          icon: uploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.upload_file_rounded, size: 18),
                          label: Text(uploading ? 'Uploading...' : 'Pick File'),
                        ),
                      ),
                      if (widget.state.isDemo) ...[
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: uploading ? null : _quickSampleScan,
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('Try Sample'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: s.search,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final opt in [
                  ('all', s.all),
                  ('needs_review', s.needsReview),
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
              title: 'No documents found',
              subtitle: 'Upload a PDF or image scan to run OCR and verify extracted fields.',
              actionLabel: s.uploadScan,
              onAction: _pickAndUpload,
            )
          else
            ...items.asMap().entries.map((entry) {
              final i = entry.key;
              final d = entry.value;
              final isPdf = d.filename.toLowerCase().endsWith('.pdf');
              return StaggeredEntrance(
                index: i,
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
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.filename,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800, fontSize: 14),
                                      ),
                                      Text(
                                        '${d.docType} · ${relativeTime(d.createdAt)}',
                                        style: TextStyle(
                                            fontSize: 11.5, color: AppTheme.muted(context)),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusPill.forStatus(d.status),
                              ],
                            ),
                            if (d.preview.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardAlt(context),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Text(
                                  d.preview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: AppTheme.muted(context),
                                  ),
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
            }),
        ],
      ),
    );
  }
}
