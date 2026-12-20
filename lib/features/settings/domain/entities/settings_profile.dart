import 'package:equatable/equatable.dart';

enum PlanTier { standard, pro }

/// Monthly usage counters from `GET /v1/me` (`usage`).
class Usage extends Equatable {
  const Usage({
    required this.period,
    required this.scans,
    this.scansLimit,
    required this.exports,
    this.exportsLimit,
  });

  final String period;
  final int scans;

  /// Null when unlimited (Pro).
  final int? scansLimit;

  final int exports;

  /// Null when unlimited (Pro).
  final int? exportsLimit;

  bool get unlimitedScans => scansLimit == null;
  bool get unlimitedExports => exportsLimit == null;

  @override
  List<Object?> get props => [period, scans, scansLimit, exports, exportsLimit];
}

/// The profile fields the settings screen and drawer footer show.
class SettingsProfile extends Equatable {
  const SettingsProfile({
    required this.uid,
    required this.email,
    this.fullName,
    this.gender,
    this.age,
    this.locale = 'en',
    this.plan = PlanTier.standard,
    required this.usage,
  });

  final String uid;
  final String email;
  final String? fullName;
  final String? gender;
  final int? age;
  final String locale;
  final PlanTier plan;
  final Usage usage;

  /// Trimmed full name, or the email while the profile has no name yet.
  String get displayName {
    final name = fullName?.trim() ?? '';
    return name.isEmpty ? email.trim() : name;
  }

  /// One or two initials for the avatar, or "?" when the name and email are empty.
  String get initials {
    final words = displayName
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  SettingsProfile copyWith({
    String? email,
    String? fullName,
    String? gender,
    int? age,
    String? locale,
    PlanTier? plan,
    Usage? usage,
  }) => SettingsProfile(
    uid: uid,
    email: email ?? this.email,
    fullName: fullName ?? this.fullName,
    gender: gender ?? this.gender,
    age: age ?? this.age,
    locale: locale ?? this.locale,
    plan: plan ?? this.plan,
    usage: usage ?? this.usage,
  );

  @override
  List<Object?> get props => [
    uid,
    email,
    fullName,
    gender,
    age,
    locale,
    plan,
    usage,
  ];
}
