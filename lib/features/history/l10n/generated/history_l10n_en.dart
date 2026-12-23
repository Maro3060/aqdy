// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'history_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class HistoryL10nEn extends HistoryL10n {
  HistoryL10nEn([String locale = 'en']) : super(locale);

  @override
  String get searchHint => 'Search analyses';

  @override
  String get riskSafe => 'Safe';

  @override
  String get riskCaution => 'Caution';

  @override
  String get riskDanger => 'Danger';

  @override
  String get noResultYet => 'No result yet';

  @override
  String get filterType => 'Type';

  @override
  String get filterDate => 'Date';

  @override
  String get contractTypeTitle => 'Contract type';

  @override
  String get contractEmployment => 'Employment';

  @override
  String get contractRental => 'Rental';

  @override
  String get contractSale => 'Sale';

  @override
  String get contractService => 'Service';

  @override
  String get contractLoan => 'Loan';

  @override
  String get contractPartnership => 'Partnership';

  @override
  String get contractNda => 'NDA';

  @override
  String get contractOther => 'Other';

  @override
  String get apply => 'Apply';

  @override
  String get clear => 'Clear';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get untitledAnalysis => 'Untitled analysis';

  @override
  String get emptyHistory => 'No analyses yet';

  @override
  String get emptySearch => 'No matching analyses';

  @override
  String get loadError => 'Couldn\'t load history. Try again.';

  @override
  String get retry => 'Try again';

  @override
  String get deleteError => 'Couldn\'t delete the analysis. Try again.';

  @override
  String get confirmDeleteTitle => 'Delete analysis?';

  @override
  String get confirmDeleteMessage => 'This permanently deletes this chat, its analyses and reminders.';
}
