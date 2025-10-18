import 'dart:async';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:sideswap_websocket/src/default_settings.dart';
import 'package:sideswap_websocket/src/proxy_handler.dart';
import 'package:sideswap_websocket/src/sideswap_api_client.dart';

void main(List<String> args) async {
  print('🚀 Iniciando SideSwap WebSocket Proxy Server...');

  final proxyHandler = ProxyHandler();
  final sideswapClient = SideSwapApiClient();

  // Tentar conectar à API SideSwap (servidor deve subir mesmo se falhar)
  try {
    await sideswapClient.connect();
    print('✅ Conexão inicial com SideSwap OK');
  } catch (e) {
    print('⚠️ Não foi possível conectar à API SideSwap agora: $e');
    print('🔄 Continuando startup – reconexão será tentada automaticamente');
  }

  // Handler de WebSocket
  final wsHandler = webSocketHandler(
    (WebSocketChannel channel) {
      print('🔌 Nova conexão WebSocket recebida');
      proxyHandler.handleClientConnection(channel, sideswapClient);
    },
    pingInterval: const Duration(seconds: 30),
  );

  // Healthcheck HTTP simples
  Handler handler(Request request) {
    if (request.url.path == 'health') {
      return Response.ok('ok', headers: {'content-type': 'text/plain'});
    }
    return wsHandler(request);
  }

  try {
    // Iniciar servidor
    final server = await shelf_io.serve(
      handler,
      ServerConfig.host,
      ServerConfig.port,
    );

    print('✅ Servidor iniciado em ${server.address.address}:${server.port}');
    print('📡 Host: ${ServerConfig.host} | Port: ${ServerConfig.port}');
    print('📡 SideSwap API: ${ServerConfig.sideswapApi}');
    print('🔄 Proxy WebSocket ativo - aguardando conexões...');

    // Aguardar sinal para encerramento
    await Future.any([
      ProcessSignal.sigint.watch().first,
      ProcessSignal.sigterm.watch().first,
    ]);

    print('\n🛑 Recebido sinal de parada. Encerrando servidor...');
    await sideswapClient.disconnect();
    await server.close(force: true);
    print('✅ Servidor encerrado com sucesso');
  } catch (e, st) {
    print('❌ Erro ao iniciar servidor: $e');
    print('❌ Stack: $st');
    exit(1);
  }
}
