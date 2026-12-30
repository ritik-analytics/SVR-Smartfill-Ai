import 'package:flutter_test/flutter_test.dart';
import 'package:svr_smartfill_ai/main.dart';
import 'package:svr_smartfill_ai/models/models.dart';

void main() {
  test('maskSensitiveId masks Aadhaar and PAN values properly', () {
    expect(maskSensitiveId('4123 5678 9012'), 'XXXX-XXXX-9012');
    expect(maskSensitiveId('ABCDE1234F'), 'XXXXX1234F');
    expect(maskSensitiveId('short'), 'short');
  });

  test('suggestFieldsFromOcr extracts key fields and masks Aadhaar', () {
    const sample = 'Name: Arjun Sharma\nPhone: +91 98765 43210\nAadhaar: 4123 5678 9012';
    final res = suggestFieldsFromOcr(sample);
    expect(res['name'], 'Arjun Sharma');
    expect(res['phone'], '+91 98765 43210');
    expect(res['aadhaar_masked'], 'XXXX-XXXX-9012');
  });

  testWidgets('App root builds cleanly', (tester) async {
    await tester.pumpWidget(const SvrSmartFillApp());
    expect(find.text('SVR SmartFill AI'), findsOneWidget);
  });
}
