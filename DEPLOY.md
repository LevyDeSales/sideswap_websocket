# Deploy SideSwap WebSocket Proxy via Portainer

Este guia fornece instruções completas para fazer o deploy do servidor SideSwap WebSocket Proxy na sua VPS usando Portainer.

## Pré-requisitos

- VPS com Docker e Portainer instalados
- Acesso ao Portainer via interface web
- Conhecimento básico de Docker e WebSockets

## Arquitetura

O servidor funciona como um **proxy bidirecional**:
- Clientes conectam ao servidor via WebSocket (porta 34320)
- Servidor mantém conexão persistente com API SideSwap
- Repassa requisições dos clientes para SideSwap e respostas de volta

## Deploy via Portainer

### 1. Preparar Arquivos

Certifique-se de que os seguintes arquivos estão no diretório do projeto:
- `Dockerfile`
- `docker-compose.yml`
- `pubspec.yaml`
- `bin/server.dart`
- `lib/` (diretório completo)

### 2. Criar Stack no Portainer

1. **Acesse Portainer** na sua VPS
2. **Vá para Stacks** no menu lateral
3. **Clique em "Add stack"**
4. **Configure a stack:**

#### Nome da Stack
```
sideswap-proxy
```

#### Web editor (cole o conteúdo do docker-compose.yml)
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
      - LOG_LEVEL=info
    restart: unless-stopped
    networks:
      - internal
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:34320/health", "||", "exit", "1"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

networks:
  internal:
    driver: bridge
```

### 3. Configurações Avançadas

#### Variáveis de Ambiente (Opcional)
Se necessário, você pode modificar as variáveis de ambiente:

| Variável | Valor Padrão | Descrição |
|----------|--------------|-----------|
| `HOST` | `0.0.0.0` | Endereço IP para bind do servidor |
| `PORT` | `34320` | Porta do servidor WebSocket |
| `SIDESWAP_API` | `wss://api.sideswap.io/json-rpc-ws` | URL da API SideSwap |
| `ENV` | `production` | Ambiente (production/testnet) |
| `LOG_LEVEL` | `info` | Nível de log (debug/info/warn/error) |

#### Para Testnet
Para usar a API de testnet, altere a variável `SIDESWAP_API`:
```yaml
environment:
  - SIDESWAP_API=wss://api-testnet.sideswap.io/json-rpc-ws
```

### 4. Deploy

1. **Clique em "Deploy the stack"**
2. **Aguarde o build e deploy** (pode levar alguns minutos)
3. **Verifique os logs** para confirmar que o servidor iniciou corretamente

### 5. Verificar Deploy

#### Logs do Container
```bash
# Via Portainer: Container > sideswap-proxy > Logs
# Ou via terminal:
docker logs sideswap-proxy
```

#### Teste de Conectividade
```bash
# Testar se a porta está aberta
telnet SEU_IP_VPS 34320

# Ou usando netcat
nc -zv SEU_IP_VPS 34320
```

## Uso da API

### Conectar via WebSocket

```javascript
const ws = new WebSocket('ws://SEU_IP_VPS:34320');

ws.onopen = () => {
    console.log('Conectado ao proxy SideSwap');
    
    // Listar mercados disponíveis
    ws.send(JSON.stringify({
        id: "1",
        method: "list_markets"
    }));
};

ws.onmessage = (event) => {
    const response = JSON.parse(event.data);
    console.log('Resposta:', response);
};
```

### Exemplos de Requisições

#### 1. Listar Mercados
```json
{
    "id": "1",
    "method": "list_markets"
}
```

#### 2. Iniciar Cotação
```json
{
    "id": "2",
    "method": "start_quotes",
    "params": {
        "base": "144c654344aa716d6f3abcc1ca90e5641e4e2a7f633bc09fe3baf64585819a49",
        "quote": "b612eb46313a2cd6ebabd8b7a8eed5696e29898b87a43bff41c94f51acef9d73",
        "amount": "1000000",
        "is_sell": false
    }
}
```

#### 3. Obter Cotação
```json
{
    "id": "3",
    "method": "get_quote",
    "params": {
        "quote_id": "quote_id_aqui"
    }
}
```

#### 4. Assinar PSET
```json
{
    "id": "4",
    "method": "taker_sign",
    "params": {
        "quote_id": "quote_id_aqui",
        "pset": "pset_base64_aqui"
    }
}
```

#### 5. Subscrever Dados de Mercado
```json
{
    "id": "5",
    "method": "market",
    "params": {
        "chart_sub": {
            "asset_pair": {
                "base": "144c654344aa716d6f3abcc1ca90e5641e4e2a7f633bc09fe3baf64585819a49",
                "quote": "b612eb46313a2cd6ebabd8b7a8eed5696e29898b87a43bff41c94f51acef9d73"
            }
        }
    }
}
```

## Monitoramento

### Health Check
O container inclui um health check que verifica se o servidor está respondendo.

### Logs
```bash
# Ver logs em tempo real
docker logs -f sideswap-proxy

# Via Portainer: Container > sideswap-proxy > Logs
```

### Métricas
Para monitoramento avançado, considere adicionar:
- Prometheus metrics
- Grafana dashboards
- Alertas para falhas de conexão

## Troubleshooting

### Problemas Comuns

#### 1. Container não inicia
```bash
# Verificar logs
docker logs sideswap-proxy

# Verificar se a porta está em uso
netstat -tulpn | grep 34320
```

#### 2. Erro de conexão com API SideSwap
- Verifique se a VPS tem acesso à internet
- Teste conectividade: `ping api.sideswap.io`
- Verifique firewall/proxy

#### 3. Clientes não conseguem conectar
- Verifique se a porta 34320 está aberta no firewall
- Teste localmente primeiro: `telnet localhost 34320`
- Verifique se o container está rodando: `docker ps`

#### 4. Erro de build
```bash
# Limpar cache do Docker
docker system prune -a

# Rebuild sem cache
docker-compose build --no-cache
```

### Logs de Debug

Para ativar logs mais detalhados:
```yaml
environment:
  - LOG_LEVEL=debug
```

## Segurança

### Configurações Recomendadas

1. **Firewall**: Restrinja acesso à porta 34320 apenas para IPs confiáveis
2. **Proxy Reverso**: Use nginx/traefik com SSL para acesso externo
3. **Monitoramento**: Configure alertas para tentativas de acesso suspeitas

### Exemplo com Nginx (Opcional)

```nginx
upstream sideswap_proxy {
    server localhost:34320;
}

server {
    listen 443 ssl;
    server_name seu-dominio.com;
    
    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;
    
    location / {
        proxy_pass http://sideswap_proxy;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## Backup e Atualizações

### Backup
```bash
# Backup do código
tar -czf sideswap-proxy-backup.tar.gz /path/to/project

# Backup das configurações do Portainer
# Exporte a stack via interface web
```

### Atualizações
```bash
# Atualizar código
git pull

# Rebuild e restart
docker-compose down
docker-compose up -d --build
```

## Suporte

Para problemas específicos:
1. Verifique os logs do container
2. Teste conectividade com a API SideSwap
3. Verifique configurações de rede/firewall
4. Consulte a documentação oficial do SideSwap: https://sideswap.io/docs/

## Próximos Passos

Após o deploy bem-sucedido, considere:
- Implementar autenticação/autorização
- Adicionar rate limiting
- Configurar monitoramento avançado
- Implementar backup automático
- Adicionar testes de integração
