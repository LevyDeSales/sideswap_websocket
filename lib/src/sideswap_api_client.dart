import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';

import 'package:sideswap_websocket/src/server_config.dart';
import 'package:sideswap_websocket/models/sideswap_models.dart';

class SideSwapApiClient {
  WebSocketChannel? _channel;
  bool _isConnected = false;
  final Map<String, Completer<SideSwapResponse>> _pendingRequests = {};
  final StreamController<SideSwapNotification> _notificationController = 
      StreamController<SideSwapNotification>.broadcast();
  
  bool get isConnected => _isConnected;
  Stream<SideSwapNotification> get notifications => _notificationController.stream;

  Future<void> connect() async {
    if (_isConnected) return;

    try {
      print('🔌 Conectando à API SideSwap: ${ServerConfig.sideswapApi}');
      
      _channel = WebSocketChannel.connect(Uri.parse(ServerConfig.sideswapApi));
      
      // Escutar mensagens
      _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDisconnection,
      );

      // Aguardar conexão
      await Future.delayed(const Duration(seconds: 2));
      
      if (_isConnected) {
        print('✅ Conectado à API SideSwap com sucesso');
      } else {
        throw Exception('Falha ao conectar à API SideSwap');
      }
    } catch (e) {
      print('❌ Erro ao conectar à API SideSwap: $e');
      rethrow;
    }
  }

  Future<void> disconnect() async {
    if (!_isConnected) return;

    print('🔌 Desconectando da API SideSwap...');
    
    await _channel?.sink.close();
    _channel = null;
    _isConnected = false;
    
    // Cancelar todas as requisições pendentes
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError('Conexão perdida');
      }
    }
    _pendingRequests.clear();
    
    print('✅ Desconectado da API SideSwap');
  }

  void _handleMessage(dynamic message) {
    try {
      final json = jsonDecode(message.toString()) as Map<String, dynamic>;
      
      // Verificar se é uma resposta a uma requisição
      if (json.containsKey('id') && json['id'] != null) {
        final response = SideSwapResponse.fromJson(json);
        final completer = _pendingRequests.remove(json['id'].toString());
        
        if (completer != null && !completer.isCompleted) {
          completer.complete(response);
        }
      } 
      // Verificar se é uma notificação
      else if (json.containsKey('method')) {
        final notification = SideSwapNotification.fromJson(json);
        _notificationController.add(notification);
      }
    } catch (e) {
      print('❌ Erro ao processar mensagem da API SideSwap: $e');
    }
  }

  void _handleError(error) {
    print('❌ Erro na conexão WebSocket com SideSwap: $error');
    _isConnected = false;
  }

  void _handleDisconnection() {
    print('⚠️ Conexão com API SideSwap perdida');
    _isConnected = false;
    
    // Cancelar requisições pendentes
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError('Conexão perdida');
      }
    }
    _pendingRequests.clear();
    
    // Tentar reconectar após 5 segundos
    Future.delayed(const Duration(seconds: 5), () {
      if (!_isConnected) {
        print('🔄 Tentando reconectar à API SideSwap...');
        connect().catchError((e) {
          print('❌ Falha na reconexão: $e');
        });
      }
    });
  }

  Future<SideSwapResponse> _sendRequest(SideSwapRequest request) async {
    if (!_isConnected || _channel == null) {
      throw Exception('Não conectado à API SideSwap');
    }

    final completer = Completer<SideSwapResponse>();
    _pendingRequests[request.id] = completer;

    try {
      _channel!.sink.add(jsonEncode(request.toJson()));
      
      // Timeout de 30 segundos
      return await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          _pendingRequests.remove(request.id);
          throw TimeoutException('Timeout na requisição para API SideSwap', 
              const Duration(seconds: 30));
        },
      );
    } catch (e) {
      _pendingRequests.remove(request.id);
      rethrow;
    }
  }

  // Métodos da API SideSwap
  Future<List<Market>> listMarkets() async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'list_markets',
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }

    final marketsJson = response.result?['markets'] as List<dynamic>? ?? [];
    return marketsJson
        .map((json) => Market.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Quote> startQuotes({
    required String base,
    required String quote,
    required String amount,
    bool? isSell,
  }) async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'start_quotes',
      params: {
        'base': base,
        'quote': quote,
        'amount': amount,
        if (isSell != null) 'is_sell': isSell,
      },
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }

    return Quote.fromJson(response.result!);
  }

  Future<Quote> getQuote(String quoteId) async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'get_quote',
      params: {'quote_id': quoteId},
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }

    return Quote.fromJson(response.result!);
  }

  Future<PSETResponse> takerSign({
    required String quoteId,
    required String pset,
  }) async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'taker_sign',
      params: {
        'quote_id': quoteId,
        'pset': pset,
      },
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }

    return PSETResponse.fromJson(response.result!);
  }

  Future<void> subscribeMarket({
    required String base,
    required String quote,
  }) async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'market',
      params: {
        'chart_sub': {
          'asset_pair': {
            'base': base,
            'quote': quote,
          }
        }
      },
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }
  }

  Future<void> unsubscribeMarket({
    required String base,
    required String quote,
  }) async {
    final request = SideSwapRequest(
      id: const Uuid().v4(),
      method: 'market',
      params: {
        'chart_unsub': {
          'asset_pair': {
            'base': base,
            'quote': quote,
          }
        }
      },
    );

    final response = await _sendRequest(request);
    
    if (response.error != null) {
      throw Exception('Erro da API SideSwap: ${response.error!.message}');
    }
  }
}
