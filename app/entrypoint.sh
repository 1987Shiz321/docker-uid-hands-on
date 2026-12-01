#!/bin/sh
# 実務のイメージでよく見かける entrypoint のパターン:
#   1. root で起動する
#   2. データディレクトリの所有者を PUID:PGID に揃える
#   3. PUID のユーザーに切り替えてアプリ本体を実行する
set -eu

PUID="${PUID:-1000}"
PGID="${PGID:-1000}"

mkdir -p /data
chown -R "$PUID:$PGID" /data

if [ "$PUID" = "0" ]; then
  # PUID=0 のときは root のまま実行する
  exec "$@"
fi

exec su-exec "$PUID:$PGID" "$@"
