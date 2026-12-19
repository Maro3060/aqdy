import 'package:equatable/equatable.dart';

/// Risk levels the history list can filter by and show, from the latest
/// analysis (`docs/analysis-schema.md`).
enum HistoryRisk { safe, caution, danger }

/// Contract types the history list can filter by (`docs/analysis-schema.md`).
enum HistoryContractType {
  employment,
  rental,
  sale,
  service,
  loan,
  partnership,
  nda,
  other,
}

/// Parses the contract `risk_level`, treating an unknown value as missing.
HistoryRisk? historyRiskFromName(String? value) => switch (value) {
  'safe' => HistoryRisk.safe,
  'caution' => HistoryRisk.caution,
  'danger' => HistoryRisk.danger,
  _ => null,
};

/// Parses the contract `contract_type`, treating an unknown value as missing.
HistoryContractType? historyContractTypeFromName(String? value) =>
    switch (value) {
      'employment' => HistoryContractType.employment,
      'rental' => HistoryContractType.rental,
      'sale' => HistoryContractType.sale,
      'service' => HistoryContractType.service,
      'loan' => HistoryContractType.loan,
      'partnership' => HistoryContractType.partnership,
      'nda' => HistoryContractType.nda,
      'other' => HistoryContractType.other,
      _ => null,
    };

/// One row of `GET /v1/chats` (`docs/api-contract.md`).
///
/// [title], [riskLevel] and [contractType] come from the chat's latest
/// analysis and are null while its first analysis is running or failed.
class HistoryItem extends Equatable {
  const HistoryItem({
    required this.chatId,
    required this.updatedAt,
    this.title,
    this.riskLevel,
    this.contractType,
  });

  final String chatId;
  final DateTime updatedAt;
  final String? title;
  final HistoryRisk? riskLevel;
  final HistoryContractType? contractType;

  @override
  List<Object?> get props => [
    chatId,
    updatedAt,
    title,
    riskLevel,
    contractType,
  ];
}
