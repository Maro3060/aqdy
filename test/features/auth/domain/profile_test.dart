import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('complete only with a name, a gender and an age', () {
    const full = Profile(fullName: 'Sara', gender: Gender.female, age: 30);
    expect(full.isComplete, isTrue);
    expect(const Profile().isComplete, isFalse);
    expect(
      const Profile(fullName: 'Sara', gender: Gender.female).isComplete,
      isFalse,
    );
    expect(
      const Profile(fullName: ' ', gender: Gender.female, age: 30).isComplete,
      isFalse,
    );
    expect(const Profile(gender: Gender.male, age: 30).isComplete, isFalse);
  });
}
