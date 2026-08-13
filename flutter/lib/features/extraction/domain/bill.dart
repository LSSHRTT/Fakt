// Modèle Bill — reflète exactement le contrat JSON v1.0 (docs/01_moteur_extraction.md)
// et les colonnes de la table `bills` (docs/02). Générer avec :
//   dart run build_runner build --delete-conflicting-outputs
//
// Dépendances (pubspec.yaml) : freezed_annotation, json_annotation
//   dev : build_runner, freezed, json_serializable

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bill.freezed.dart';
part 'bill.g.dart';

enum BillCategory {
  electricite,
  gaz,
  energie_duale,
  telecom_mobile,
  telecom_internet,
  assurance_auto,
  assurance_habitation,
  assurance_sante,
  banque,
  eau,
  autre,
}

@freezed
abstract class Bill with _$Bill {
  const factory Bill({
    @JsonKey(name: 'schema_version') @Default('1.0') String schemaVersion,
    @JsonKey(name: 'document_type') String? documentType,
    required BillCategory category,
    ProviderInfo? provider,
    CustomerInfo? customer,
    required Billing billing,
    Contract? contract,
    Consumption? consumption,
    @JsonKey(name: 'line_items')
    @Default(<LineItem>[])
    List<LineItem> lineItems,
    required Confidence confidence,
    @JsonKey(name: 'extraction_notes') String? extractionNotes,
  }) = _Bill;

  factory Bill.fromJson(Map<String, dynamic> json) => _$BillFromJson(json);
}

@freezed
abstract class ProviderInfo with _$ProviderInfo {
  const factory ProviderInfo({
    String? name,
    @JsonKey(name: 'raw_name') String? rawName,
  }) = _ProviderInfo;
  factory ProviderInfo.fromJson(Map<String, dynamic> j) =>
      _$ProviderInfoFromJson(j);
}

@freezed
abstract class CustomerInfo with _$CustomerInfo {
  const factory CustomerInfo({
    String? name,
    @JsonKey(name: 'postal_code') String? postalCode,
    @JsonKey(name: 'contract_number') String? contractNumber,
  }) = _CustomerInfo;
  factory CustomerInfo.fromJson(Map<String, dynamic> j) =>
      _$CustomerInfoFromJson(j);
}

@freezed
abstract class Billing with _$Billing {
  const factory Billing({
    @Default('EUR') String currency,
    @JsonKey(name: 'total_amount_incl_tax') double? totalAmountInclTax,
    @JsonKey(name: 'total_amount_excl_tax') double? totalAmountExclTax,
    @JsonKey(name: 'vat_amount') double? vatAmount,
    @JsonKey(name: 'issue_date') DateTime? issueDate,
    @JsonKey(name: 'due_date') DateTime? dueDate,
    @JsonKey(name: 'period_start') DateTime? periodStart,
    @JsonKey(name: 'period_end') DateTime? periodEnd,
  }) = _Billing;
  factory Billing.fromJson(Map<String, dynamic> j) => _$BillingFromJson(j);
}

@freezed
abstract class Contract with _$Contract {
  const factory Contract({
    @JsonKey(name: 'plan_name') String? planName,
    @JsonKey(name: 'subscription_monthly') double? subscriptionMonthly,
    @JsonKey(name: 'engagement_end_date') DateTime? engagementEndDate,
    @JsonKey(name: 'option_type') String? optionType,
  }) = _Contract;
  factory Contract.fromJson(Map<String, dynamic> j) => _$ContractFromJson(j);
}

@freezed
abstract class Consumption with _$Consumption {
  const factory Consumption({
    @JsonKey(name: 'energy_kwh') double? energyKwh,
    @JsonKey(name: 'data_go') double? dataGo,
    @JsonKey(name: 'unit_price_kwh') double? unitPriceKwh,
  }) = _Consumption;
  factory Consumption.fromJson(Map<String, dynamic> j) =>
      _$ConsumptionFromJson(j);
}

@freezed
abstract class LineItem with _$LineItem {
  const factory LineItem({required String label, double? amount}) = _LineItem;
  factory LineItem.fromJson(Map<String, dynamic> j) => _$LineItemFromJson(j);
}

@freezed
abstract class Confidence with _$Confidence {
  const factory Confidence({
    @Default(0) double overall,
    @JsonKey(name: 'total_amount') @Default(0) double totalAmount,
    @Default(0) double provider,
    @Default(0) double period,
  }) = _Confidence;
  factory Confidence.fromJson(Map<String, dynamic> j) =>
      _$ConfidenceFromJson(j);
}

/// Résultat renvoyé par l'Edge Function compare-bill (docs/04).
@freezed
abstract class ComparisonResult with _$ComparisonResult {
  const factory ComparisonResult({
    @JsonKey(name: 'comparison_available') required bool comparisonAvailable,
    @JsonKey(name: 'annual_cost_user') double? annualCostUser,
    @JsonKey(name: 'market_avg_annual') double? marketAvgAnnual,
    @JsonKey(name: 'savings_vs_avg') double? savingsVsAvg,
    @JsonKey(name: 'savings_vs_best') double? savingsVsBest,
    @JsonKey(name: 'is_well_positioned') @Default(false) bool isWellPositioned,
    @JsonKey(name: 'action_id') String? actionId,
    String? basis,

    /// Cause d'indisponibilité ('no_market_reference' | 'insufficient_bill_data'
    /// | 'comparison_failed') — permet un message actionnable côté écran résultat.
    String? reason,
  }) = _ComparisonResult;
  factory ComparisonResult.fromJson(Map<String, dynamic> j) =>
      _$ComparisonResultFromJson(j);
}
