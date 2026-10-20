#!/usr/bin/env bash
# Chạy tools/mo_phong.gd song song nhiều tiến trình rồi gộp bằng tools/tong_hop_mo_phong.py (docs/07 §9.3).
#
#   tools/mo_phong_song_song.sh 8 --lan=500 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11 [--seed-dau=1] [--ra=bao-cao/mp.json]
#
# Tham số 1 = số tiến trình; còn lại chuyển nguyên cho mo_phong.gd, trừ --lan (chia đều), --seed-dau/--seed (mỗi tiến trình một dải seed
# liền nhau) và --ra (file gộp; mặc định không ghi). Mỗi tiến trình ghi ra thư mục tạm, in một dòng tóm tắt; mã thoát ≠ 0 nếu có tiến trình lỗi.
# GODOT lấy từ biến môi trường, mặc định /Applications/Godot.app/Contents/MacOS/Godot. Chạy từ bất kỳ đâu.
set -u
DIR="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
N="${1:?số tiến trình}"
shift
LAN=100
SEED=1
RA=""
PASS=()
for a in "$@"; do
  case "$a" in
    --lan=*) LAN="${a#--lan=}" ;;
    --seed-dau=*|--seed=*) SEED="${a#*=}" ;;
    --ra=*) RA="${a#--ra=}" ;;
    *) PASS+=("$a") ;;
  esac
done
TMP="$(mktemp -d "${TMPDIR:-/tmp}/mo_phong.XXXXXX")"
PER=$(( (LAN + N - 1) / N ))
PIDS=()
FILES=()
# Bị ngắt (Ctrl-C, kill) thì tắt luôn mọi tiến trình con — không để mo_phong mồ côi (tồn M1). Mỗi mo_phong còn tự canh hạn giờ (--han-giay).
trap 'for p in "${PIDS[@]+"${PIDS[@]}"}"; do kill "$p" 2>/dev/null; done; exit 130' INT TERM HUP
s=$SEED
left=$LAN
for i in $(seq 1 "$N"); do
  [ "$left" -le 0 ] && break
  k=$(( left < PER ? left : PER ))
  f="$TMP/mp_$i.json"
  FILES+=("$f")
  "$GODOT" --headless --path "$DIR/godot" -s res://tools/mo_phong.gd -- --im --lan="$k" --seed-dau="$s" --ra="$f" "${PASS[@]+"${PASS[@]}"}" \
    > "$TMP/log_$i.txt" 2>&1 &
  PIDS+=($!)
  s=$(( s + k ))
  left=$(( left - k ))
done
CODE=0
for i in "${!PIDS[@]}"; do
  if ! wait "${PIDS[$i]}"; then
    CODE=1
    echo "tiến trình $((i + 1)) lỗi — xem $TMP/log_$((i + 1)).txt" >&2
  fi
done
grep -h "SCRIPT ERROR" "$TMP"/log_*.txt | sort | uniq -c | sort -rn | head -5 >&2
ARGS=("${FILES[@]}")
[ -n "$RA" ] && ARGS=("--ra=$RA" "${FILES[@]}")
python3 "$DIR/tools/tong_hop_mo_phong.py" "${ARGS[@]}" || CODE=1
echo "Nhật ký từng tiến trình: $TMP"
exit $CODE
