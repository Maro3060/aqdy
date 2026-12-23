import 'package:equatable/equatable.dart';

enum Gender { male, female }

/// The user's profile fields from `GET /v1/me` that auth asks for.
class Profile extends Equatable {
  const Profile({this.fullName, this.gender, this.age});

  final String? fullName;
  final Gender? gender;
  final int? age;

  /// Sign-up fills every field; a first Google sign-in leaves them empty.
  bool get isComplete =>
      (fullName?.trim().isNotEmpty ?? false) && gender != null && age != null;

  Profile copyWith({String? fullName, Gender? gender, int? age}) => Profile(
    fullName: fullName ?? this.fullName,
    gender: gender ?? this.gender,
    age: age ?? this.age,
  );

  @override
  List<Object?> get props => [fullName, gender, age];
}
