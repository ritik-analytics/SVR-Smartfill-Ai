import 'package:flutter_test/flutter_test.dart';
import 'package:svr_smartfill_ai/main.dart';
import 'package:svr_smartfill_ai/models/models.dart';

void main() {
  test('maskSensitiveId masks Aadhaar and PAN values properly', () {
    expect(maskSensitiveId('4123 5678 9012'), 'XXXX-XXXX-9012');
    expect(maskSensitiveId('ABCDE1234F'), 'XXXXX1234F');
    expect(maskSensitiveId('short'), 'short');
  });

  test('detectDocType classifies Indian documents correctly', () {
    expect(detectDocType('arjun_aadhaar.pdf', ''), 'Aadhaar');
    expect(detectDocType('scan.jpg', 'PAN: ABCDE1234F'), 'PAN');
    expect(detectDocType('labour_card.png', ''), 'Labour Card');
    expect(detectDocType('joining_letter.pdf', ''), 'Joining Document');
  });

  test('analyzeDocument detects blur, low confidence, and DOB conflicts', () {
    final profile = ProfileItem(
      id: 'p1',
      label: 'Arjun',
      updatedAt: DateTime.now().toIso8601String(),
      fields: {'name': 'Arjun Sharma', 'dob': '1994-06-18'},
    );
    final doc = DocumentItem(
      id: 'd1',
      filename: 'scan.jpg',
      status: 'needs_review',
      createdAt: DateTime.now().toIso8601String(),
      confidence: 60,
      isBlurry: true,
      extractedText: 'Name: Arjun Sharma\nDOB: 1994-06-19',
    );
    final issues = analyzeDocument(doc, allDocs: [doc], linkedProfile: profile);
    expect(issues.any((i) => i.title.contains('confidence')), isTrue);
    expect(issues.any((i) => i.title.contains('Blur')), isTrue);
    expect(issues.any((i) => i.title.contains('DOB conflict')), isTrue);
  });

  test('validateFormData enforces required fields and checkbox declarations', () {
    const tpl = FormTemplate(
      id: 't1',
      title: 'Joining',
      category: 'company',
      fields: [
        TemplateField(key: 'name', label: 'Name', type: 'text', requiredField: true),
        TemplateField(key: 'agree', label: 'Verified', type: 'checkbox', requiredField: true),
      ],
    );
    final issues = validateFormData(tpl, {'name': '', 'agree': 'false'});
    expect(issues.length, 2);
  });

  test('parseVoiceCommand handles English and Hindi commands safely', () {
    final exportAct = parseVoiceCommand('Export CSV report');
    expect(exportAct.actionType, 'export_report');
    expect(exportAct.sensitive, isTrue);

    final pendingAct = parseVoiceCommand('लंबित समीक्षा दिखाओ');
    expect(pendingAct.actionType, 'pending_reviews');

    final profAct = parseVoiceCommand('Name: Suresh\nPhone: +91 98100 44556');
    expect(profAct.actionType, 'create_profile');
    expect(profAct.payload['name'], 'Suresh');
  });

  testWidgets('App root builds cleanly', (tester) async {
    await tester.pumpWidget(const SvrSmartFillApp());
    expect(find.text('SVR SmartFill AI'), findsOneWidget);
  });
}
