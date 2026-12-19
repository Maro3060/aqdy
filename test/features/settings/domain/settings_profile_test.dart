import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('displayName uses the trimmed full name, else the email', () {
    expect(sampleProfile.displayName, 'Sarah Al-Mansoor');
    expect(sampleProfile.copyWith(fullName: '  ').displayName, sampleProfile.email);
    expect(
      const SettingsProfile(
        uid: 'uid-1',
        email: 'sarah@example.com',
        usage: Usage(period: '2026-12', scans: 0, exports: 0),
      ).displayName,
      'sarah@example.com',
    );
  });

  test('initials use the first letters of the first two words', () {
    expect(sampleProfile.initials, 'SA');
    expect(sampleProfile.copyWith(fullName: 'sara').initials, 'S');
    expect(
      const SettingsProfile(
        uid: 'uid-1',
        email: 'sarah@example.com',
        usage: Usage(period: '2026-12', scans: 0, exports: 0),
      ).initials,
      'S',
    );
    expect(
      const SettingsProfile(
        uid: 'uid-1',
        email: '  ',
        fullName: '   ',
        usage: Usage(period: '2026-12', scans: 0, exports: 0),
      ).initials,
      '?',
    );
  });

  test('usage exposes unlimited when the limit is null', () {
    const unlimited = Usage(
      period: '2026-12',
      scans: 4,
      exports: 2,
    );

    expect(unlimited.scansLimit, isNull);
    expect(unlimited.exportsLimit, isNull);
    expect(sampleProfile.usage.unlimitedScans, isFalse);
    expect(unlimited.unlimitedScans, isTrue);
    expect(unlimited.unlimitedExports, isTrue);
  });

  test('copyWith replaces only given fields', () {
    final updated = sampleProfile.copyWith(locale: 'ar', plan: PlanTier.pro);

    expect(updated.locale, 'ar');
    expect(updated.plan, PlanTier.pro);
    expect(updated.fullName, sampleProfile.fullName);
    expect(updated.usage, sampleProfile.usage);
  });
}
