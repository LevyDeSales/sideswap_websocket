import 'package:freezed_annotation/freezed_annotation.dart';

part 'sideswap_models.freezed.dart';
part 'sideswap_models.g.dart';

// SideSwap API Request Models
@freezed
class SideSwapRequest with _$SideSwapRequest {
  const factory SideSwapRequest({
    required String id,
    required String method,
    Map<String, dynamic>? params,
  }) = _SideSwapRequest;

  factory SideSwapRequest.fromJson(Map<String, dynamic> json) =>
      _$SideSwapRequestFromJson(json);
}

// SideSwap API Response Models
@freezed
class SideSwapResponse with _$SideSwapResponse {
  const factory SideSwapResponse({
    String? id,
    Map<String, dynamic>? result,
    SideSwapError? error,
  }) = _SideSwapResponse;

  factory SideSwapResponse.fromJson(Map<String, dynamic> json) =>
      _$SideSwapResponseFromJson(json);
}

@freezed
class SideSwapError with _$SideSwapError {
  const factory SideSwapError({
    required int code,
    required String message,
    Map<String, dynamic>? data,
  }) = _SideSwapError;

  factory SideSwapError.fromJson(Map<String, dynamic> json) =>
      _$SideSwapErrorFromJson(json);
}

// Market Data Models
@freezed
class Market with _$Market {
  const factory Market({
    required String base,
    required String quote,
    @JsonKey(name: 'min_amount') String? minAmount,
    @JsonKey(name: 'max_amount') String? maxAmount,
    @JsonKey(name: 'price_precision') int? pricePrecision,
    @JsonKey(name: 'amount_precision') int? amountPrecision,
  }) = _Market;

  factory Market.fromJson(Map<String, dynamic> json) =>
      _$MarketFromJson(json);
}

// Quote Models
@freezed
class QuoteRequest with _$QuoteRequest {
  const factory QuoteRequest({
    required String base,
    required String quote,
    required String amount,
    @JsonKey(name: 'is_sell') bool? isSell,
  }) = _QuoteRequest;

  factory QuoteRequest.fromJson(Map<String, dynamic> json) =>
      _$QuoteRequestFromJson(json);
}

@freezed
class Quote with _$Quote {
  const factory Quote({
    required String id,
    required String base,
    required String quote,
    required String amount,
    required String price,
    @JsonKey(name: 'min_amount') String? minAmount,
    @JsonKey(name: 'max_amount') String? maxAmount,
    @JsonKey(name: 'expires_at') int? expiresAt,
  }) = _Quote;

  factory Quote.fromJson(Map<String, dynamic> json) =>
      _$QuoteFromJson(json);
}

// PSET Models
@freezed
class PSETRequest with _$PSETRequest {
  const factory PSETRequest({
    required String quoteId,
    required String pset,
  }) = _PSETRequest;

  factory PSETRequest.fromJson(Map<String, dynamic> json) =>
      _$PSETRequestFromJson(json);
}

@freezed
class PSETResponse with _$PSETResponse {
  const factory PSETResponse({
    required String pset,
    @JsonKey(name: 'txid') String? txid,
  }) = _PSETResponse;

  factory PSETResponse.fromJson(Map<String, dynamic> json) =>
      _$PSETResponseFromJson(json);
}

// Market Data Subscription Models
@freezed
class MarketSubscription with _$MarketSubscription {
  const factory MarketSubscription({
    required String base,
    required String quote,
  }) = _MarketSubscription;

  factory MarketSubscription.fromJson(Map<String, dynamic> json) =>
      _$MarketSubscriptionFromJson(json);
}

@freezed
class MarketData with _$MarketData {
  const factory MarketData({
    required String base,
    required String quote,
    required String price,
    required String volume,
    @JsonKey(name: 'price_change_24h') String? priceChange24h,
    @JsonKey(name: 'volume_24h') String? volume24h,
    @JsonKey(name: 'last_updated') int? lastUpdated,
  }) = _MarketData;

  factory MarketData.fromJson(Map<String, dynamic> json) =>
      _$MarketDataFromJson(json);
}

// Notification Models
@freezed
class SideSwapNotification with _$SideSwapNotification {
  const factory SideSwapNotification({
    required String method,
    Map<String, dynamic>? params,
  }) = _SideSwapNotification;

  factory SideSwapNotification.fromJson(Map<String, dynamic> json) =>
      _$SideSwapNotificationFromJson(json);
}
