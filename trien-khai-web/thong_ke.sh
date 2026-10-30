#!/usr/bin/env bash
# Thống kê nút "Tôi muốn chơi" trên https://laclongquan.taiphanvan.dev (đọc /opt/laclongquan-landing/du-lieu/quantam.log trên VPS).
#   trien-khai-web/thong_ke.sh          # tổng, theo ngày, theo ngôn ngữ / máy / vị trí nút
set -euo pipefail
HOST=${LLQ_VPS:-examino-dev}
ssh "$HOST" "cat /opt/laclongquan-landing/du-lieu/quantam.log 2>/dev/null || true" | awk -F'\t' '
  $5=="test" { next }
  $2==1 { n++; ngay[substr($1,1,10)]++; lang[$3]++; src[$5]++ }
  $2==2 { m++; may[$4]++ }
  END {
    printf "Người quan tâm: %d   (đã chọn máy: %d)\n", n, m
    for (k in may) printf "  %-8s %d (%.0f%%)\n", k, may[k], (m ? 100*may[k]/m : 0)
    print "Ngôn ngữ trang:"; for (k in lang) printf "  %-8s %d\n", k, lang[k]
    print "Nút bấm ở:";      for (k in src)  printf "  %-8s %d\n", k, src[k]
    print "Theo ngày:";      for (k in ngay) printf "  %s %d\n", k, ngay[k] | "sort"
  }'
