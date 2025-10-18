import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';

import 'package:sideswap_websocket/models/endpoint_request.dart';
import 'package:sideswap_websocket/models/endpoint_reply.dart';
import 'package:sideswap_websocket/models/sideswap_models.dart';
import 'package:sideswap_websocket/src/sideswap_api_client.dart';

class ProxyHandler {
  final Map<String, WebSocketChannel> _clients = {};
  final Map<String, String> _requestToClient = {};
  SideSwapApiClient? _sideswapClient;

  void handleClientConnection(WebSocketChannel channel, SideSwapApiClient sideswapClient) {
    _sideswapClient = sideswapClient;
    final clientId = const Uuid().v4();
    _clients[clientId] = channel;

    print('🔌 Nova conexão WebSocket: $clientId');

    // Escutar mensagens do cliente
    channel.stream.listen(
      (message) => _handleClientMessage(clientId, message),
      onError: (error) => _handleClientError(clientId, error),
      onDone: () => _handleClientDisconnection(clientId),
    );

    // Escutar notificações do SideSwap (broadcast para todos os clientes)
    sideswapClient.notifications.listen((notification) {
      _broadcastNotification(notification);
    });
  }

  Future<void> _handleClientMessage(String clientId, dynamic message) async {
    try {
      final json = jsonDecode(message.toString()) as Map<String, dynamic>;
      
      // Verificar se é uma requisição JSON-RPC
      if (json.containsKey('method')) {
        await _handleJsonRpcRequest(clientId, json);
      } 
      // Verificar se é uma requisição do endpoint local
      else if (json.containsKey('request')) {
        await _handleEndpointRequest(clientId, json);
      }
      // Ping/Pong
      else if (message.toString() == 'ping') {
        _sendToClient(clientId, 'pong');
      }
    } catch (e) {
      print('❌ Erro ao processar mensagem do cliente $clientId: $e');
      _sendErrorToClient(clientId, 'Erro ao processar requisição: $e');
    }
  }

  Future<void> _handleJsonRpcRequest(String clientId, Map<String, dynamic> json) async {
    final requestId = json['id']?.toString() ?? const Uuid().v4();
    final method = json['method'] as String;
    final params = json['params'] as Map<String, dynamic>?;

    print('📨 Requisição JSON-RPC: $method (ID: $requestId)');

    try {
      switch (method) {
        case 'list_markets':
          final markets = await _sideswapClient!.listMarkets();
          _sendJsonRpcResponse(clientId, requestId, {'markets': markets.map((m) => m.toJson()).toList()});
          break;

        case 'start_quotes':
          if (params == null) throw Exception('Parâmetros obrigatórios');
          final quote = await _sideswapClient!.startQuotes(
            base: params['base'] as String,
            quote: params['quote'] as String,
            amount: params['amount'] as String,
            isSell: params['is_sell'] as bool?,
          );
          _sendJsonRpcResponse(clientId, requestId, quote.toJson());
          break;

        case 'get_quote':
          if (params == null) throw Exception('Parâmetros obrigatórios');
          final quote = await _sideswapClient!.getQuote(params['quote_id'] as String);
          _sendJsonRpcResponse(clientId, requestId, quote.toJson());
          break;

        case 'taker_sign':
          if (params == null) throw Exception('Parâmetros obrigatórios');
          final response = await _sideswapClient!.takerSign(
            quoteId: params['quote_id'] as String,
            pset: params['pset'] as String,
          );
          _sendJsonRpcResponse(clientId, requestId, response.toJson());
          break;

        case 'market':
          if (params == null) throw Exception('Parâmetros obrigatórios');
          if (params.containsKey('chart_sub')) {
            final chartSub = params['chart_sub'] as Map<String, dynamic>;
            final assetPair = chartSub['asset_pair'] as Map<String, dynamic>;
            await _sideswapClient!.subscribeMarket(
              base: assetPair['base'] as String,
              quote: assetPair['quote'] as String,
            );
            _sendJsonRpcResponse(clientId, requestId, {'chart_sub': {}});
          } else if (params.containsKey('chart_unsub')) {
            final chartUnsub = params['chart_unsub'] as Map<String, dynamic>;
            final assetPair = chartUnsub['asset_pair'] as Map<String, dynamic>;
            await _sideswapClient!.unsubscribeMarket(
              base: assetPair['base'] as String,
              quote: assetPair['quote'] as String,
            );
            _sendJsonRpcResponse(clientId, requestId, {'chart_unsub': {}});
          }
          break;

        default:
          throw Exception('Método não suportado: $method');
      }
    } catch (e) {
      print('❌ Erro ao processar requisição $method: $e');
      _sendJsonRpcError(clientId, requestId, -32603, 'Erro interno: $e');
    }
  }

  Future<void> _handleEndpointRequest(String clientId, Map<String, dynamic> json) async {
    try {
      final requestModel = EndpointRequestModel.fromJson(json);
      final request = requestModel.request;
      
      if (request == null) {
        _sendErrorToClient(clientId, 'Requisição inválida');
        return;
      }

      print('📨 Requisição endpoint: ${request.type}');

      switch (request.type) {
        case EndpointRequestType.ping:
          _sendSuccessToClient(clientId, 'pong');
          break;

        case EndpointRequestType.newAddress:
          // Gerar endereço simulado
          final address = 'bc1q${const Uuid().v4().replaceAll('-', '')}';
          _sendNewAddressToClient(clientId, address);
          break;

        case EndpointRequestType.listMarkets:
          final markets = await _sideswapClient!.listMarkets();
          _sendMarketsToClient(clientId, markets);
          break;

        case EndpointRequestType.startQuotes:
          final data = request.data;
          if (data is EndpointRequestDataStartQuotes) {
            final quote = await _sideswapClient!.startQuotes(
              base: data.base,
              quote: data.quote,
              amount: data.amount,
              isSell: data.isSell,
            );
            _sendQuoteToClient(clientId, quote);
          }
          break;

        case EndpointRequestType.getQuote:
          final data = request.data;
          if (data is EndpointRequestDataGetQuote) {
            final quote = await _sideswapClient!.getQuote(data.quoteId);
            _sendQuoteToClient(clientId, quote);
          }
          break;

        case EndpointRequestType.takerSign:
          final data = request.data;
          if (data is EndpointRequestDataTakerSign) {
            final response = await _sideswapClient!.takerSign(
              quoteId: data.quoteId,
              pset: data.pset,
            );
            _sendPSETResponseToClient(clientId, response);
          }
          break;

        case EndpointRequestType.subscribeMarket:
          final data = request.data;
          if (data is EndpointRequestDataSubscribeMarket) {
            await _sideswapClient!.subscribeMarket(
              base: data.base,
              quote: data.quote,
            );
            _sendSuccessToClient(clientId, 'Subscribed to market');
          }
          break;

        case EndpointRequestType.unsubscribeMarket:
          final data = request.data;
          if (data is EndpointRequestDataUnsubscribeMarket) {
            await _sideswapClient!.unsubscribeMarket(
              base: data.base,
              quote: data.quote,
            );
            _sendSuccessToClient(clientId, 'Unsubscribed from market');
          }
          break;

        default:
          _sendErrorToClient(clientId, 'Tipo de requisição não suportado: ${request.type}');
      }
    } catch (e) {
      print('❌ Erro ao processar requisição endpoint: $e');
      _sendErrorToClient(clientId, 'Erro ao processar requisição: $e');
    }
  }

  void _handleClientError(String clientId, dynamic error) {
    print('❌ Erro no cliente $clientId: $error');
  }

  void _handleClientDisconnection(String clientId) {
    print('👋 Cliente desconectado: $clientId');
    _clients.remove(clientId);
    
    // Remover requisições pendentes deste cliente
    _requestToClient.removeWhere((key, value) => value == clientId);
  }

  void _sendToClient(String clientId, String message) {
    final client = _clients[clientId];
    if (client != null) {
      try {
        client.sink.add(message);
      } catch (e) {
        print('❌ Erro ao enviar mensagem para cliente $clientId: $e');
        _clients.remove(clientId);
      }
    }
  }

  void _sendJsonRpcResponse(String clientId, String requestId, Map<String, dynamic> result) {
    final response = {
      'jsonrpc': '2.0',
      'id': requestId,
      'result': result,
    };
    _sendToClient(clientId, jsonEncode(response));
  }

  void _sendJsonRpcError(String clientId, String requestId, int code, String message) {
    final response = {
      'jsonrpc': '2.0',
      'id': requestId,
      'error': {
        'code': code,
        'message': message,
      },
    };
    _sendToClient(clientId, jsonEncode(response));
  }

  void _sendErrorToClient(String clientId, String message) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.error,
        data: EndpointReplyDataError(
          message: message,
          type: EndpointReplyErrorType.server,
        ),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _sendSuccessToClient(String clientId, String message) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.success,
        data: EndpointReplyDataSuccess(
          type: EndpointReplySuccessType.server,
          message: message,
        ),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _sendNewAddressToClient(String clientId, String address) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.newAddress,
        data: EndpointReplyDataNewAddress(address: address),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _sendMarketsToClient(String clientId, List<Market> markets) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.success,
        data: EndpointReplyDataSuccess(
          type: EndpointReplySuccessType.server,
          data: {'markets': markets.map((m) => m.toJson()).toList()},
        ),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _sendQuoteToClient(String clientId, Quote quote) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.success,
        data: EndpointReplyDataSuccess(
          type: EndpointReplySuccessType.server,
          data: quote.toJson(),
        ),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _sendPSETResponseToClient(String clientId, PSETResponse response) {
    final reply = EndpointReplyModel(
      reply: EndpointReply(
        type: EndpointReplyType.success,
        data: EndpointReplyDataSuccess(
          type: EndpointReplySuccessType.server,
          data: response.toJson(),
        ),
      ),
    );
    _sendToClient(clientId, jsonEncode(reply.toJson()));
  }

  void _broadcastNotification(SideSwapNotification notification) {
    final message = jsonEncode(notification.toJson());
    for (final clientId in _clients.keys) {
      _sendToClient(clientId, message);
    }
  }
}
