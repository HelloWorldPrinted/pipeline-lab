#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
umask 077
mkdir -p jcr-keys
if [ ! -s jcr-keys/master.key ]; then openssl rand -hex 32 >jcr-keys/master.key; fi
if [ ! -e .env ]; then
  printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 24)" >.env
fi
docker compose up -d --wait --wait-timeout 600
