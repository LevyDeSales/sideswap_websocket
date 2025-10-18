import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sideswap_websocket/models/endpoint_exceptions.dart';

part 'endpoint_request.freezed.dart';
part 'endpoint_request.g.dart';

@JsonEnum(
  alwaysCreate: true,
  fieldRename: FieldRename.snake,
)
enum EndpointRequestType {
  ping,
  newAddress,
  createTransaction,
  // SideSwap API methods
  listMarkets,
  startQuotes,
  getQuote,
  takerSign,
  subscribeMarket,
  unsubscribeMarket,
}

class EndpointRequestConverter
    implements JsonConverter<EndpointRequest, Map<String, dynamic>> {
  const EndpointRequestConverter();

  @override
  EndpointRequest fromJson(Map<String, dynamic> json) {
    isTypeExist(json);

    final type = _$EndpointRequestTypeEnumMap.entries
        .firstWhere((element) => element.value == json['type'] as String)
        .key;

    return switch (type) {
      EndpointRequestType.createTransaction => () {
          isDataTypeExist(json);
          return EndpointRequest(
              type: type,
              data: EndpointRequestDataCreateTransaction.fromJson(
                  json['data'] as Map<String, dynamic>));
        }(),
      _ => EndpointRequest(type: type),
    };
  }

  @override
  Map<String, dynamic> toJson(EndpointRequest value) {
    return switch (value.type) {
      EndpointRequestType.ping =>
        const EndpointRequest(type: EndpointRequestType.ping).toJson(),
      EndpointRequestType.newAddress =>
        const EndpointRequest(type: EndpointRequestType.newAddress).toJson(),
      EndpointRequestType.createTransaction => () {
          return switch (value.data) {
            EndpointRequestDataCreateTransaction() =>
              EndpointRequest(type: value.type, data: value.data).toJson(),
            _ => throw EndpointMissingOrInvalidDataParameter(),
          };
        }(),
      _ => throw EndpointMissingTypeParameter(),
    };
  }
}

// '{"request": {"type": "value", "data": {...}}}'
@freezed
class EndpointRequestModel with _$EndpointRequestModel {
  const factory EndpointRequestModel({
    @EndpointRequestConverter() EndpointRequest? request,
  }) = _EndpointRequestModel;

  factory EndpointRequestModel.fromJson(Map<String, dynamic> json) =>
      _$EndpointRequestModelFromJson(json);
}

@freezed
class EndpointRequest with _$EndpointRequest {
  const factory EndpointRequest({
    String? id,
    EndpointRequestType? type,
    EndpointRequestData? data,
  }) = _EndpointRequest;

  factory EndpointRequest.fromJson(Map<String, dynamic> json) =>
      _$EndpointRequestFromJson(json);
}

@freezed
class EndpointRequestData with _$EndpointRequestData {
  const factory EndpointRequestData.ping() = EndpointRequestDataPing;
  const factory EndpointRequestData.newAddress() =
      EndpointRequestDataNewAddress;
  const factory EndpointRequestData.createTransaction({
    String? address,
    @JsonKey(name: "asset_id") String? assetId,
    @JsonKey(name: "amount") String? amount,
  }) = EndpointRequestDataCreateTransaction;
  
  // SideSwap API data types
  const factory EndpointRequestData.listMarkets() = EndpointRequestDataListMarkets;
  const factory EndpointRequestData.startQuotes({
    required String base,
    required String quote,
    required String amount,
    @JsonKey(name: "is_sell") bool? isSell,
  }) = EndpointRequestDataStartQuotes;
  const factory EndpointRequestData.getQuote({
    required String quoteId,
  }) = EndpointRequestDataGetQuote;
  const factory EndpointRequestData.takerSign({
    required String quoteId,
    required String pset,
  }) = EndpointRequestDataTakerSign;
  const factory EndpointRequestData.subscribeMarket({
    required String base,
    required String quote,
  }) = EndpointRequestDataSubscribeMarket;
  const factory EndpointRequestData.unsubscribeMarket({
    required String base,
    required String quote,
  }) = EndpointRequestDataUnsubscribeMarket;

  factory EndpointRequestData.fromJson(Map<String, dynamic> json) =>
      _$EndpointRequestDataFromJson(json);
}
