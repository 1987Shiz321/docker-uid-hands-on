#!/bin/sh
# アプリ本体の代わり。DB・ログ・生成物に見立てたファイルを /data に書き込む
set -eu

mkdir -p /data/db /data/logs /data/generated

[ -f /data/db/app.db ] || echo "dummy database" > /data/db/app.db
echo "generated at $(date '+%F %T')" > /data/generated/report.txt

while true; do
  echo "$(date '+%F %T') uid=$(id -u) heartbeat" >> /data/logs/app.log
  sleep 5
done
