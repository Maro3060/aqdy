import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/subscription/data/datasources/api_subscription_data_source.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient implements ApiClient {
  Object? response;
  Object? getError;
  final calls = <String>[];

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    calls.add('GET $path');
    if (getError != null) throw getError!;
    return response;
  }

  @override
  Future<Object?> put(String path, {Object? data}) async {
    calls.add('PUT $path $data');
    return response;
  }

  @override
  Future<Object?> patch(String path, {Object? data}) async {
    throw UnimplementedError();
  }

  @override
  Future<Object?> post(String path, {Object? data}) async {
    throw UnimplementedError();
  }

  @override
  Future<Object?> delete(String path, {Object? data}) async {
    throw UnimplementedError();
  }
}

Map<String, dynamic> _json({
  String plan = 'standard',
  int? scansLimit = 10,
  int? exportsLimit = 5,
}) => {
  'uid': 'uid-1',
  'email': 'sarah@example.com',
  'plan': plan,
  'usage': {
    'period': '2026-12',
    'scans': 3,
    'scans_limit': scansLimit,
    'exports': 1,
    'exports_limit': exportsLimit,
  },
};

void main() {
  late _FakeApiClient api;
  late ApiSubscriptionDataSource source;

  setUp(() {
    api = _FakeApiClient();
    source = ApiSubscriptionDataSource(api);
  });

  test('getPlan reads GET /v1/me into a plan', () async {
    api.response = _json();

    final plan = await source.getPlan();

    expect(api.calls, ['GET /v1/me']);
    expect(plan.uid, 'uid-1');
    expect(plan.email, 'sarah@example.com');
    expect(plan.plan, PlanTier.standard);
    expect(plan.usage.scans, 3);
    expect(plan.usage.scansLimit, 10);
    expect(plan.usage.exports, 1);
    expect(plan.usage.exportsLimit, 5);
  });

  test('parses Pro with unlimited usage', () async {
    api.response = _json(
      plan: 'pro',
      scansLimit: null,
      exportsLimit: null,
    );

    final plan = await source.getPlan();

    expect(plan.plan, PlanTier.pro);
    expect(plan.usage.unlimitedScans, isTrue);
    expect(plan.usage.unlimitedExports, isTrue);
  });

  test('upgradePlan sends PUT /v1/me/plan with the plan', () async {
    api.response = _json(plan: 'pro');

    final plan = await source.upgradePlan('pro');

    expect(api.calls, ['PUT /v1/me/plan {plan: pro}']);
    expect(plan.plan, PlanTier.pro);
  });

  test('upgradePlan switches to standard', () async {
    api.response = _json(plan: 'standard');

    final plan = await source.upgradePlan('standard');

    expect(api.calls, ['PUT /v1/me/plan {plan: standard}']);
    expect(plan.plan, PlanTier.standard);
  });

  test('an invalid response throws ServerException', () async {
    api.response = 'not a map';

    expect(source.getPlan(), throwsA(isA<ServerException>()));
  });

  test('a missing usage object throws ServerException', () async {
    api.response = _json()..remove('usage');

    expect(source.getPlan(), throwsA(isA<ServerException>()));
  });
}
