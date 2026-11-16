#!/usr/bin/env bash
# Thống kê trang https://laclongquan.taiphanvan.dev (đọc nhật ký ẩn danh trong /opt/laclongquan-landing/du-lieu/ trên VPS).
#   trien-khai-web/thong_ke.sh            # lượt xem, nguồn, lượt bấm sang store, theo ngày (giờ Việt Nam)
#   trien-khai-web/thong_ke.sh 7          # chỉ 7 ngày gần nhất
#   trien-khai-web/thong_ke.sh --quan-tam # nút "Tôi muốn chơi" cũ (trước khi game lên store, 10/2026)
# tally.log: thời gian, t (v xem / s cuộn tới mục / c bấm), trang, ngôn ngữ, máy (m cảm ứng / d máy tính), nguồn, đích@vị trí.
set -euo pipefail
HOST=${LLQ_VPS:-examino-dev}
DIR=/opt/laclongquan-landing/du-lieu

if [ "${1:-}" = "--quan-tam" ]; then
  ssh "$HOST" "cat $DIR/quantam.log 2>/dev/null || true" | awk -F'\t' '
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
  exit 0
fi

ssh "$HOST" "cat $DIR/tally.log 2>/dev/null || true" | python3 -c '
import sys, collections, datetime as dt, urllib.parse as u
days = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 0
vn = dt.timezone(dt.timedelta(hours=7))
rows = []
for line in sys.stdin:
    f = line.rstrip("\n").split("\t")
    if len(f) < 7: continue
    if f[5] == "deploy-check": continue   # lượt kiểm tra sau khi deploy, không phải người xem
    t = dt.datetime.fromisoformat(f[0]).astimezone(vn)
    rows.append((t, f[1], u.unquote(f[2]), f[3], f[4], u.unquote(f[5]), u.unquote(f[6])))
if days:
    since = dt.datetime.now(vn) - dt.timedelta(days=days)
    rows = [r for r in rows if r[0] >= since]
if not rows:
    print("Chưa có sự kiện nào."); sys.exit(0)
C = collections.Counter
v = [r for r in rows if r[1] == "v"]; c = [r for r in rows if r[1] == "c"]; s = [r for r in rows if r[1] == "s"]
def store(x):
    return "Google Play" if x.startswith("play.google.com") else "App Store" if x.startswith("apps.apple.com") else None
st = [r for r in c if store(r[6])]
pct = lambda a, b: "%.0f%%" % (100.0 * a / b) if b else "-"
def show(title, counter, n=10, total=None):
    print(title)
    for k, x in counter.most_common(n):
        print("  %-32s %5d  %s" % (k or "(trống)", x, pct(x, total) if total else ""))
entry = sum(1 for r in v if r[2] in ("/", "/index.html", "/tai"))
print("Từ %s đến %s (giờ VN)" % (rows[0][0].strftime("%d/%m %H:%M"), rows[-1][0].strftime("%d/%m %H:%M")))
print("Lượt xem trang: %d   Lượt bấm sang store: %d (%s so với lượt xem trang chủ + QR)" % (len(v), len(st), pct(len(st), entry)))
print("  (đếm lượt, không đếm người: không lưu IP hay mã người xem)")
show("Lượt xem theo trang:", C(r[2] for r in v), total=len(v))
show("Nguồn (\"-\" gõ thẳng / không rõ, \"in\" từ trang khác của site, \"qr\" quét mã QR):", C(r[5] for r in v), 12, len(v))
show("Bấm sang store:", C(store(r[6]) for r in st), total=len(st))
show("  theo vị trí nút:", C("%s @%s" % (store(r[6]), r[6].rpartition("@")[2] if "@" in r[6] else "?") for r in st), 12)
show("Máy (m cảm ứng / d máy tính):", C(r[4] for r in v), total=len(v))
show("Ngôn ngữ:", C(r[3] for r in v), total=len(v))
home = sum(1 for r in v if r[2] in ("/", "/index.html"))
show("Mục trang chủ đã cuộn tới (so với lượt xem trang chủ):", C(r[6] for r in s if r[2] in ("/", "/index.html")), 12, home)
show("Bấm khác (không phải store):", C(r[6] for r in c if not store(r[6])), 10)
print("Theo ngày:   xem   store")
vd, sd = C(r[0].strftime("%Y-%m-%d") for r in v), C(r[0].strftime("%Y-%m-%d") for r in st)
for d in sorted(set(vd) | set(sd)):
    print("  %s %5d %7d" % (d, vd[d], sd[d]))
' "${1:-}"
