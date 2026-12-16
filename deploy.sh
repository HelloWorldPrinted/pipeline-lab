#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export VERSION=${1:?Укажите версию для деплоя}
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
compose=(docker compose -f docker-compose.deploy.yml)
"${compose[@]}" pull app
"${compose[@]}" up -d --wait --wait-timeout 60
health=$(curl -fsS localhost:8080/health)
echo "$health"
jq -e '.status=="ok"' <<< "$health" >/dev/null
index=$(curl -fsS localhost:8080/)
echo "$index"
jq -e --arg v "$VERSION" '.version==$v' <<< "$index" >/dev/null
"${compose[@]}" ps
