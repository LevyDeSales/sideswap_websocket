<!-- f9551e5a-097a-4925-b2d0-422c61daf142 0fd0edb6-104f-4d36-9055-92e290b81884 -->
# Deploy Servidor SideSwap WebSocket Proxy via Portainer

## Arquitetura

O servidor funcionará como um **proxy bidirecional**:

- Clientes conectam ao servidor via WebSocket
- Servidor mantém conexão persistente com API SideSwap (wss://api.sideswap.io/json-rpc-ws)
- Repassa requisições dos clientes para SideSwap e respostas de volta

## Implementação

### 1. Criar Servidor Dart Standalone

Criar `bin/server.dart` - servidor Dart puro sem dependências Flutter:

- Remover dependências do Flutter (hooks_riverpod, flutter)
- Usar apenas `shelf`, `shelf_web_socket`, `web_socket_channel`
- Implementar lógica de proxy bidirecional

**Estrutura:**

```dart
- Servidor local (0.0.0.0:34320) para receber clientes
- Cliente SideSwap (wss://api.sideswap.io/json-rpc-ws)
- Roteador para mapear requisições entre clientes e SideSwap
```

### 2. Adicionar Suporte à API SideSwap

Criar `lib/src/sideswap_api_client.dart`:

- Conectar ao endpoint produção: `wss://api.sideswap.io/json-rpc-ws`
- Implementar métodos da API SideSwap conforme documentação:
                - `list_markets` - listar mercados disponíveis
                - `start_quotes` - iniciar cotações
                - `get_quote` - obter cotação específica
                - `taker_sign` - assinar transação do swap
                - `market` - subscrever dados de mercado

### 3. Estender Models para Suportar SideSwap API

Adicionar novos tipos em `lib/models/endpoint_request.dart`:

```dart
enum EndpointRequestType {
  // Existentes
  ping, newAddress, createTransaction,
  // Novos para SideSwap
  listMarkets, startQuotes, getQuote, 
  takerSign, subscribeMarket, unsubscribeMarket
}
```

Criar models específicos para swaps em `lib/models/sideswap_models.dart`

### 4. Implementar Proxy Logic

Criar `lib/src/proxy_handler.dart`:

- Gerenciar mapeamento de clientes conectados
- Rotear mensagens baseado no `id` da requisição
- Manter estado de quotes/orders ativos
- Handler para notificações assíncronas do SideSwap

### 5. Configuração via Variáveis de Ambiente

Atualizar `lib/src/default_settings.dart`:

```dart
class ServerConfig {
  static String host = Platform.environment['HOST'] ?? '0.0.0.0';
  static int port = int.parse(Platform.environment['PORT'] ?? '34320');
  static String sideswapApi = Platform.environment['SIDESWAP_API'] ?? 
    'wss://api.sideswap.io/json-rpc-ws';
  static bool isProduction = Platform.environment['ENV'] == 'production';
}
```

### 6. Docker Setup

Criar `Dockerfile`:

```dockerfile
FROM dart:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
RUN dart pub run build_runner build --delete-conflicting-outputs
RUN dart compile exe bin/server.dart -o sideswap_proxy

FROM alpine:latest
RUN apk add --no-cache ca-certificates
RUN adduser -D -u 1001 appuser
COPY --from=build /app/sideswap_proxy /usr/local/bin/
USER appuser
EXPOSE 34320
CMD ["sideswap_proxy"]
```

Criar `docker-compose.yml` para Portainer:

```yaml
version: '3.8'
services:
  sideswap-proxy:
    build: .
    container_name: sideswap-proxy
    ports:
   - "34320:34320"
    environment:
   - HOST=0.0.0.0
   - PORT=34320
   - SIDESWAP_API=wss://api.sideswap.io/json-rpc-ws
   - ENV=production
    restart: unless-stopped
    networks:
   - internal
networks:
  internal:
    driver: bridge
```

### 7. Criar Script de Build

Criar `.dockerignore`:

```
.git
.dart_tool
build
example
test
*.md
```

Criar `Makefile` (opcional):

```makefile
build:
	docker build -t sideswap-proxy .
run:
	docker-compose up -d
logs:
	docker-compose logs -f
stop:
	docker-compose down
```

### 8. Documentação de Deploy

Criar `DEPLOY.md`:

- Instruções passo a passo para Portainer
- Configuração de variáveis de ambiente
- Exemplos de uso da API
- Troubleshooting comum

## Arquivos Principais a Modificar

1. **Criar novos:**

                        - `bin/server.dart` - entry point do servidor
                        - `lib/src/sideswap_api_client.dart` - cliente API SideSwap
                        - `lib/src/proxy_handler.dart` - lógica de proxy
                        - `lib/models/sideswap_models.dart` - models para swaps
                        - `Dockerfile` - containerização
                        - `docker-compose.yml` - orchestração
                        - `DEPLOY.md` - documentação

2. **Modificar existentes:**

                        - `pubspec.yaml` - remover dependências Flutter, adicionar http
                        - `lib/models/endpoint_request.dart` - adicionar tipos SideSwap
                        - `lib/models/endpoint_reply.dart` - adicionar respostas SideSwap
                        - `lib/src/default_settings.dart` - configurações dinâmicas

## Fluxo de Uso

1. Cliente conecta ao servidor local via WebSocket
2. Cliente envia requisição: `{"id": "1", "method": "list_markets"}`
3. Servidor repassa para API SideSwap
4. SideSwap responde com mercados disponíveis
5. Servidor retorna resposta ao cliente
6. Cliente escolhe par de ativos e inicia quote
7. Servidor gerencia todo fluxo do swap até conclusão

## Próximos Passos Após Deploy

- Implementar logging estruturado
- Adicionar métricas de monitoramento
- Implementar rate limiting
- Adicionar testes de integração com API real

### To-dos

- [ ] Criar bin/server.dart - servidor Dart standalone sem Flutter
- [ ] Implementar lib/src/sideswap_api_client.dart para conectar à API SideSwap
- [ ] Estender models para suportar tipos de requisição da API SideSwap (list_markets, start_quotes, etc)
- [ ] Criar lib/src/proxy_handler.dart com lógica de roteamento bidirecional
- [ ] Atualizar configurações para usar variáveis de ambiente (HOST, PORT, SIDESWAP_API)
- [ ] Criar Dockerfile e docker-compose.yml otimizados para produção
- [ ] Criar DEPLOY.md com instruções completas para Portainer