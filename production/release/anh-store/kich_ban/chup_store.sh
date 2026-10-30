#!/usr/bin/env bash
# chup_store.sh — chụp ảnh store trên Pixel 3 thật (story 008, production/release/anh-store/README.md).
#
#   chup_store.sh <play|ios> <vi|en> <thư mục ra> [cảnh ...]
#
#   play: màn gốc Pixel 3 1080 × 2160 (vùng logic 270 × 540, không tai thỏ).
#   ios : `wm size 1320x2868` + `wm density 538` (iPhone 6,9" dọc; s = 1320/270 = 4,889 → 270 × 587) + `--dem-an-toan=37`
#         (đảo động 59 pt × 3 = 177 px ÷ 4,889 ≈ 36,2 → 37 px logic). Luôn trả `wm size reset` + `wm density reset` khi thoát.
#   cảnh: hoa_rong ngu_tinh ho_tinh moc_tinh the meta (mặc định: tất cả).
#
# Người gọi giữ máy trước: `tools/pixel3.sh giu anh-store 60`, và trả sau: `tools/pixel3.sh tha anh-store`.
# APK: LLQ_APK (mặc định export/android/anh_store.apk, dựng bằng `LLQ_APK=… tools/pixel3.sh build`). Ảnh do game chụp (lệnh `anh`
# của kịch bản = khung hình của game, không thanh trạng thái). Bản debug: không chụp màn nào có nút quảng cáo / giá (1.0 không có).
set -euo pipefail

GD="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
K="$GD/production/release/anh-store/kich_ban"
P3="$GD/tools/pixel3.sh"
PKG="studio.boolery.laclongquan"
SERIAL="${ADB_SERIAL:-89NX0C3U2}"
export LLQ_P3=anh-store
export LLQ_APK="${LLQ_APK:-$GD/export/android/anh_store.apk}"

khung="${1:?play|ios}"; lang="${2:?vi|en}"; out="${3:?thư mục ra}"; shift 3
canh=("$@"); ((${#canh[@]})) || canh=(hoa_rong ngu_tinh ho_tinh moc_tinh the meta)

SKL=tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu
TRUM=(--moi --bat-tu --phong=20 --het-sau=0 --ky-nang=$SKL)

them=()
[[ "$lang" == en ]] && them+=(--ngon-ngu=en)

tra_man() { adb -s "$SERIAL" shell wm size reset; adb -s "$SERIAL" shell wm density reset; }
trap tra_man EXIT
if [[ "$khung" == ios ]]; then
	adb -s "$SERIAL" shell wm size 1320x2868
	adb -s "$SERIAL" shell wm density 538
	them+=(--dem-an-toan=37)
else
	tra_man
fi
adb -s "$SERIAL" shell wm size | tr -d '\r'

# Hồ sơ mẫu cho màn meta → user://anh_store_ho_so.json (ngoài thư mục kiểm thử, --ho-so không xóa nó).
adb -s "$SERIAL" shell "run-as $PKG sh -c 'cat > files/anh_store_ho_so.json'" < "$K/ho_so_store.json"

mkdir -p "$out"
for c in "${canh[@]}"; do
	case "$c" in
		hoa_rong) kb=store_hoa_rong.txt; co=(--seed=5 --long-khi=100 "${TRUM[@]}") ;;
		ngu_tinh) kb=store_ngu_tinh.txt; co=(--seed=5 "${TRUM[@]}") ;;
		ho_tinh)  kb=store_ho_tinh.txt;  co=(--seed=5 --chuong=2 "${TRUM[@]}") ;;
		moc_tinh) kb=store_moc_tinh.txt; co=(--seed=5 --chuong=3 "${TRUM[@]}") ;;
		the)      kb=store_the.txt;      co=(--seed=21 --moi --bat-tu --ky-nang=kim_da_tia,thuy_song_cham,hoa_hoa_khi) ;;
		meta)     kb=store_meta_$lang.txt; co=(--seed=5 --lang --ngay=20261029 --ho-so=user://anh_store_ho_so.json) ;;
		*) echo "cảnh lạ: $c" >&2; exit 2 ;;
	esac
	echo "=== $khung/$lang/$c"
	"$P3" chay --kich-ban="$K/$kb" "${co[@]}" ${them[@]+"${them[@]}"}
	"$P3" doi 400 > "$out/$c.log" 2>&1 || true
	grep -a "KIỂM\|Đã chụp\|LỖI\|SCRIPT ERROR\|E/godot\|F/DEBUG\|hết giờ\|pixel3.sh" "$out/$c.log" || true
	"$P3" lay_anh "$out/$c"
done
