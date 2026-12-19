import 'package:aqdy/core/l10n/generated/shared_l10n_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SharedL10nEn has correct values', () {
    final l10n = SharedL10nEn();
    expect(l10n.appTitle, 'Aqdy');
    expect(l10n.appBadge, 'AI');
    expect(l10n.languageNameEn, 'EN');
    expect(l10n.languageNameAr, '\u0639\u0631\u0628\u064a');
  });
}
