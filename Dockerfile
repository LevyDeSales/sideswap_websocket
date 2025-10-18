# Use a imagem oficial do Dart como base
FROM dart:stable AS build

# Definir diretório de trabalho
WORKDIR /app

# Copiar arquivos de dependências
COPY pubspec.yaml pubspec.lock ./

# Instalar dependências
RUN dart pub get

# Copiar código fonte
COPY . .

# Gerar código necessário (freezed, json_serializable)
RUN dart pub run build_runner build --delete-conflicting-outputs

# Compilar para executável
RUN dart compile exe bin/server.dart -o sideswap_proxy

# Imagem final menor usando Alpine
FROM alpine:latest

# Instalar dependências necessárias
RUN apk add --no-cache ca-certificates

# Criar usuário não-root para segurança
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

# Copiar o executável compilado
COPY --from=build /app/sideswap_proxy /usr/local/bin/

# Mudar para usuário não-root
USER appuser

# Expor a porta padrão do servidor
EXPOSE 34320

# Configurar variáveis de ambiente padrão
ENV HOST=0.0.0.0
ENV PORT=34320
ENV SIDESWAP_API=wss://api.sideswap.io/json-rpc-ws
ENV ENV=production
ENV LOG_LEVEL=info

# Comando para executar a aplicação
CMD ["sideswap_proxy"]
