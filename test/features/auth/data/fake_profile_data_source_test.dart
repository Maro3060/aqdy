import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/auth/data/datasources/fake_profile_data_source.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? uid = 'uid-1';
  late FakeProfileDataSource source;

  setUp(() {
    uid = 'uid-1';
    source = FakeProfileDataSource(currentUid: () => uid);
  });

  test('first get creates an empty profile', () async {
    expect(await source.getMe(), const Profile());
  });

  test('put updates only the fields sent', () async {
    await source.putMe(
      fullName: 'Sara Ali',
      gender: Gender.female,
      age: 30,
      locale: 'ar',
    );
    final updated = await source.putMe(age: 31);

    expect(
      updated,
      const Profile(fullName: 'Sara Ali', gender: Gender.female, age: 31),
    );
    expect(await source.getMe(), updated);
  });

  test('profiles are kept per user', () async {
    await source.putMe(fullName: 'Sara Ali');
    uid = 'uid-2';

    expect(await source.getMe(), const Profile());
  });

  test('signed out is a 401 ServerException', () async {
    uid = null;

    expect(
      source.getMe(),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', 401),
      ),
    );
  });
}
