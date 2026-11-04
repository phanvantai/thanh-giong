#!/usr/bin/env bash
# Đưa laclongquan-landing/ lên VPS examino-dev (/opt/laclongquan-landing) và bật lại container.
# Xem trước: https://laclongquan.103-116-38-177.sslip.io  ·  Chính thức (sau khi có DNS A
# laclongquan → 103.116.38.177, Cloudflare "DNS only"): https://laclongquan.taiphanvan.dev
set -euo pipefail
cd "$(dirname "$0")/.."
HOST=${LLQ_VPS:-examino-dev}
DIR=/opt/laclongquan-landing
ssh "$HOST" "mkdir -p $DIR/site $DIR/du-lieu && chmod 777 $DIR/du-lieu"
rsync -az --delete --delete-excluded --exclude .gdignore --exclude .claude --exclude '*.profraw' --exclude 'privacy-1.0.1.html' laclongquan-landing/ "$HOST:$DIR/site/"
rsync -az --inplace trien-khai-web/docker-compose.yml trien-khai-web/nginx.conf "$HOST:$DIR/"
ssh "$HOST" "cd $DIR && docker compose up -d && docker compose exec -T web nginx -t && docker compose exec -T web nginx -s reload && docker compose ps"
