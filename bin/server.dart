import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:uuid/uuid.dart';

import 'package:sideswap_websocket/src/server_config.dart';
import 'package:sideswap_websocket/src/proxy_handler.dart';
import 'package:sideswap_websocket/src/sideswap_api_client.dart';

void main(List<String> args) async {
  print('🚀 Iniciando SideSwap WebSocket Proxy Server...');
  
  final config = ServerConfig();
  final proxyHandler = ProxyHandler();
  final sideswapClient = SideSwapApiClient();
  
  // Inicializar conexão com API SideSwap
  await sideswapClient.connect();
  
  // Configurar handler do WebSocket
  final websocketHandler = webSocketHandler(
    (WebSocketChannel channel) {
      proxyHandler.handleClientConnection(channel, sideswapClient);
    },
    pingInterval: const Duration(seconds: 30),
  );

  try {
    // Iniciar servidor
    final server = await shelf_io.serve(
      websocketHandler,
      config.host,
      config.port,
    );

    print('✅ Servidor iniciado em ${server.address}:${server.port}');
    print('📡 Conectado à API SideSwap: ${config.sideswapApi}');
    print('🔄 Proxy WebSocket ativo - aguardando conexões...');

    // Graceful shutdown
    ProcessSignal.sigint.watch().listen((_) async {
      print('\n🛑 Recebido sinal de parada. Encerrando servidor...');
      await sideswapClient.disconnect();
      await server.close();
      print('✅ Servidor encerrado com sucesso');
      exit(0);
    });

    // Manter servidor rodando
    await server.close();
  } catch (e) {
    print('❌ Erro ao iniciar servidor: $e');
    exit(1);
  }
}
