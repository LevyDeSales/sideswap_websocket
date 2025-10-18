import 'dart:io';

final class EndpointDefaultSettings {
  // valor inválido causava falha de bind silenciosa
  static const host = '0.0.0.0';
  static const port = 34320;
}

class ServerConfig {
  static String get host => Platform.environment['HOST'] ?? EndpointDefaultSettings.host;
  static int get port => int.tryParse(Platform.environment['PORT'] ?? '${EndpointDefaultSettings.port}') ?? EndpointDefaultSettings.port;
  static String get sideswapApi => Platform.environment['SIDESWAP_API'] ??
      'wss://api.sideswap.io/json-rpc-ws';
  static bool get isProduction => Platform.environment['ENV'] == 'production';
  static String get logLevel => Platform.environment['LOG_LEVEL'] ?? 'info';
}
