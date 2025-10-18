# SideSwap WebSocket Proxy

Um servidor proxy WebSocket que permite realizar swaps de ativos Liquid na rede SideSwap através de uma API local simplificada.

## 🚀 Características

- **Proxy Bidirecional**: Conecta clientes locais à API SideSwap
- **WebSocket**: Comunicação em tempo real via WebSocket
- **Docker Ready**: Containerização completa para deploy fácil
- **Produção**: Conecta diretamente à API SideSwap mainnet
- **Escalável**: Suporta múltiplos clientes simultâneos

## 📋 Funcionalidades

### API SideSwap Suportada
- ✅ `list_markets` - Listar mercados disponíveis
- ✅ `start_quotes` - Iniciar cotações de swap
- ✅ `get_quote` - Obter cotação específica
- ✅ `taker_sign` - Assinar transação PSET
- ✅ `market` - Subscrever dados de mercado em tempo real

### Recursos Adicionais
- 🔄 Reconexão automática à API SideSwap
- 📊 Logs estruturados
- 🛡️ Tratamento de erros robusto
- ⚡ Alta performance
- 🔧 Configuração via variáveis de ambiente

## 🏗️ Arquitetura

```
Cliente WebSocket ←→ Servidor Proxy ←→ API SideSwap
     (34320)           (Local)        (wss://api.sideswap.io)
```

## 🚀 Deploy Rápido

### Via Docker Compose

```bash
# Clone o repositório
git clone <seu-repo>
cd sideswap_websocket

# Deploy
docker-compose up -d

# Verificar logs
docker-compose logs -f
```

### Via Portainer

1. Acesse Portainer
2. Vá para **Stacks** → **Add stack**
3. Cole o conteúdo do `docker-compose.yml`
4. Configure as variáveis de ambiente
5. Deploy!

📖 **Guia completo**: Veja [DEPLOY.md](DEPLOY.md) para instruções detalhadas.

## 🔧 Configuração

### Variáveis de Ambiente

| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `HOST` | `0.0.0.0` | Endereço IP do servidor |
| `PORT` | `34320` | Porta WebSocket |
| `SIDESWAP_API` | `wss://api.sideswap.io/json-rpc-ws` | URL da API SideSwap |
| `ENV` | `production` | Ambiente (production/testnet) |
| `LOG_LEVEL` | `info` | Nível de log |

### Para Testnet

```yaml
environment:
  - SIDESWAP_API=wss://api-testnet.sideswap.io/json-rpc-ws
  - ENV=testnet
```

## 💻 Uso da API

### Conectar via WebSocket

```javascript
const ws = new WebSocket('ws://SEU_IP:34320');

ws.onopen = () => {
    console.log('Conectado ao SideSwap Proxy');
};

ws.onmessage = (event) => {
    const response = JSON.parse(event.data);
    console.log('Resposta:', response);
};
```

### Exemplos de Requisições

#### Listar Mercados
```json
{
    "id": "1",
    "method": "list_markets"
}
```

#### Iniciar Cotação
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

#### Obter Cotação
```json
{
    "id": "3",
    "method": "get_quote",
    "params": {
        "quote_id": "quote_id_aqui"
    }
}
```

#### Assinar PSET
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

## 🛠️ Desenvolvimento

### Pré-requisitos
- Dart SDK 3.3.0+
- Docker (opcional)

### Setup Local

```bash
# Instalar dependências
dart pub get

# Gerar código (freezed, json_serializable)
dart pub run build_runner build --delete-conflicting-outputs

# Executar servidor
dart run bin/server.dart
```

### Comandos Úteis

```bash
# Ver todos os comandos disponíveis
make help

# Build da imagem Docker
make build

# Executar container
make run

# Ver logs
make logs

# Parar container
make stop

# Limpar tudo
make clean
```

## 📊 Monitoramento

### Health Check
O container inclui health check automático.

### Logs
```bash
# Logs em tempo real
docker logs -f sideswap-proxy

# Via Portainer: Container > Logs
```

### Métricas
- Conexões ativas
- Requisições por segundo
- Latência da API SideSwap
- Taxa de erro

## 🔒 Segurança

### Recomendações
- 🔥 Configure firewall para restringir acesso à porta 34320
- 🔐 Use proxy reverso com SSL para acesso externo
- 📊 Configure monitoramento e alertas
- 🔄 Mantenha o servidor atualizado

### Exemplo com Nginx
```nginx
upstream sideswap_proxy {
    server localhost:34320;
}

server {
    listen 443 ssl;
    server_name seu-dominio.com;
    
    location / {
        proxy_pass http://sideswap_proxy;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

## 🐛 Troubleshooting

### Problemas Comuns

#### Container não inicia
```bash
# Verificar logs
docker logs sideswap-proxy

# Verificar porta em uso
netstat -tulpn | grep 34320
```

#### Erro de conexão com API SideSwap
- Verificar conectividade: `ping api.sideswap.io`
- Verificar firewall/proxy
- Testar URL da API

#### Clientes não conseguem conectar
- Verificar se porta 34320 está aberta
- Testar localmente: `telnet localhost 34320`
- Verificar status do container: `docker ps`

## 📚 Documentação

- [Deploy Guide](DEPLOY.md) - Instruções completas de deploy
- [SideSwap API Docs](https://sideswap.io/docs/) - Documentação oficial
- [Docker Compose](docker-compose.yml) - Configuração de containers

## 🤝 Contribuição

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/nova-feature`)
3. Commit suas mudanças (`git commit -am 'Adiciona nova feature'`)
4. Push para a branch (`git push origin feature/nova-feature`)
5. Abra um Pull Request

## 📄 Licença

Este projeto está licenciado sob a Licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

## 🆘 Suporte

Para problemas ou dúvidas:
1. Verifique os logs do container
2. Consulte a documentação do SideSwap
3. Abra uma issue no GitHub
4. Entre em contato via [sideswap.io](https://sideswap.io)

---

**⚠️ Aviso**: Este é um projeto de código aberto. Use por sua própria conta e risco. Sempre teste em ambiente de desenvolvimento antes de usar em produção.
