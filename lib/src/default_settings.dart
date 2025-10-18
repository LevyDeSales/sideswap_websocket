import 'dart:io';

final class EndpointDefaultSettings {
  static const host = '127.0.255.254';
  static const port = 34320;
}

class ServerConfig {
  static String get host => Platform.environment['HOST'] ?? '0.0.0.0';
  static int get port => int.tryParse(Platform.environment['PORT'] ?? '34320') ?? 34320;
  static String get sideswapApi => Platform.environment['SIDESWAP_API'] ?? 
    'wss://api.sideswap.io/json-rpc-ws';
  static bool get isProduction => Platform.environment['ENV'] == 'production';
  static String get logLevel => Platform.environment['LOG_LEVEL'] ?? 'info';
}
