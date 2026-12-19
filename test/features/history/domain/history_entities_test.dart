import 'package:aqdy/features/history/domain/entities/history_filter.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HistoryItem', () {
    test('parses known risk levels and contract types', () {
      for (final risk in HistoryRisk.values) {
        expect(historyRiskFromName(risk.name), risk);
      }
      for (final type in HistoryContractType.values) {
        expect(historyContractTypeFromName(type.name), type);
      }
    });

    test('maps unknown or null values to null', () {
      expect(historyRiskFromName(null), isNull);
      expect(historyRiskFromName('critical'), isNull);
      expect(historyContractTypeFromName(null), isNull);
      expect(historyContractTypeFromName('lease'), isNull);
    });
  });

  group('HistoryFilter', () {
    test('is empty with defaults', () {
      expect(const HistoryFilter().isEmpty, isTrue);
      expect(const HistoryFilter().hasDateRange, isFalse);
    });

    test('is not empty with any active criterion', () {
      expect(const HistoryFilter(query: 'lease').isEmpty, isFalse);
      expect(const HistoryFilter(risks: [HistoryRisk.danger]).isEmpty, isFalse);
      expect(
        const HistoryFilter(types: [HistoryContractType.rental]).isEmpty,
        isFalse,
      );
      expect(
        HistoryFilter(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 18),
        ).isEmpty,
        isFalse,
      );
    });

    test('copyWith changes fields and clearDate removes the range', () {
      final filter = HistoryFilter(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 18),
      );
      expect(filter.copyWith(query: 'nda').query, 'nda');
      expect(filter.copyWith(risks: [HistoryRisk.safe]).risks, [
        HistoryRisk.safe,
      ]);
      expect(filter.copyWith(types: [HistoryContractType.nda]).types, [
        HistoryContractType.nda,
      ]);

      final cleared = filter.copyWith(clearDate: true);
      expect(cleared.from, isNull);
      expect(cleared.to, isNull);
      expect(cleared.hasDateRange, isFalse);
    });
  });
}
