# syntax=docker/dockerfile:1
# check=skip=SecretsUsedInArgOrEnv

FROM golang:1.27.5-alpine3.25 AS builder

RUN apk add --no-cache gcc musl-dev

WORKDIR /build

COPY . .

RUN go mod download

RUN CGO_ENABLED=1 GOOS=linux GOARCH=amd64 go build -ldflags="-s -w" -o api-gateway-sql ./cmd

FROM alpine:3.25.1

RUN apk add --no-cache ca-certificates \
    && mkdir -p /etc/api-gateway-sql/tls /data \
    && chown -R nobody:nobody /data

COPY --from=builder --chmod=755 /build/api-gateway-sql /usr/local/bin
COPY --from=builder --chmod=755 /build/entrypoint.sh /usr/local/bin

COPY --from=builder --chown=nobody /build/fixtures/config.default.yaml /etc/api-gateway-sql/config.yaml
COPY --from=builder --chown=nobody /build/fixtures/tls/server.crt /etc/api-gateway-sql/tls/server.crt
COPY --from=builder --chown=nobody /build/fixtures/tls/server.key /etc/api-gateway-sql/tls/server.key

ENV API_GATEWAY_SQL_CONFIG_FILE="/etc/api-gateway-sql/config.yaml"
ENV API_GATEWAY_SQL_PORT=5297
ENV API_GATEWAY_SQL_ENABLE_HTTPS="true"
ENV API_GATEWAY_SQL_CERT_FILE="/etc/api-gateway-sql/tls/server.crt"
ENV API_GATEWAY_SQL_KEY_FILE="/etc/api-gateway-sql/tls/server.key"

USER nobody
EXPOSE $API_GATEWAY_SQL_PORT

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]