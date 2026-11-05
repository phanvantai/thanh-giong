#!/usr/bin/env bash
# build_phat_hanh.sh — bản PHÁT HÀNH 1.0 (story 008, docs/BUILD.md §6.3–6.4). Mac chỉ --headless (không mở cửa sổ Godot).
#
#   tools/build_phat_hanh.sh aab       AAB cho Google Play, preset "Android Release" (Gradle), ký bằng UPLOAD KEY
#                                      → export/android/lac_long_quan.aab
#   tools/build_phat_hanh.sh thu       AAB + APK release ký bằng KHÓA DEBUG (~/.android/debug.keystore) — CHỈ ĐỂ THỬ TRÊN MÁY, KHÔNG NỘP STORE
#                                      → export/android/KHONG_NOP_STORE_lac_long_quan_release.{aab,apk}
#                                      cài APK: LLQ_APK=export/android/KHONG_NOP_STORE_lac_long_quan_release.apk tools/pixel3.sh cai
#   tools/build_phat_hanh.sh thu_qc    APK THỬ kiếm tiền thật 1.0.1 (preset "Android KiemTienThu": Gradle release + AdMob + Play Billing,
#                                      MÃ THỬ của Google, thẻ thu_kiem_tien đọc file cờ thử), ký KHÓA DEBUG — KHÔNG NỘP STORE
#                                      → export/android/KHONG_NOP_STORE_kiem_tien_thu.apk (docs/07 §14.6)
#   tools/build_phat_hanh.sh ios       project Xcode + archive + IPA (preset "iOS", team K6GZTHQ9Z5, ký tự động) → export/ios/
#                                      Không tải lên App Store Connect (việc của chủ dự án: BUILD.md §6.4).
#   tools/build_phat_hanh.sh ios_thu   bản THỬ iOS: release + StoreKit sandbox + MÃ THỬ quảng cáo, ký Development (cài thẳng iPhone) — KHÔNG NỘP STORE
#                                      → export/ios_thu/KHONG_NOP_STORE_LacLongQuan.ipa
#
# Upload key: biến môi trường GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD; thiếu thì lấy ~/keys/laclongquan-upload.jks,
# alias "upload", mật khẩu trong Keychain service "laclongquan-android-upload" (tạo bằng tools/tao_keystore.sh). Không mật khẩu nào
# nằm trong repo; Godot có thể ghi đường dẫn khóa vào .godot/export_credentials.cfg (đã .gitignore).
# Trước mỗi lần nộp: tăng version/code (Android) và application/version (iOS) trong export_presets.cfg.
# Gradle build: template cài vào android/ (gitignore) ở lần đầu; JDK 17 = JBR của Android Studio (editor settings), SDK ~/Library/Android/sdk.
# 1.0.1 kiếm tiền thật (docs/07 §14): mọi lệnh đồng bộ project.godot [admob] ← assets/data/kiem_tien.json trước (tools/dong_bo_kiem_tien.gd);
# aab / ios TỪ CHỐI build khi kiem_tien_that bật mà kiem_tien.json còn mã thử của Google (ca-app-pub-3940256099942544).
set -euo pipefail

GD="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$GD"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
MODE="${1:-}"
OUT="$GD/export/android"
mkdir -p "$OUT" "$GD/export/ios"
touch "$GD/export/.gdignore"   # Godot không quét / import bản xuất (PNG icon trong project Xcode)

die() { echo "build_phat_hanh.sh: $*" >&2; exit 1; }
TEMPLATE=()
[[ -f android/.build_version ]] || TEMPLATE=(--install-android-build-template)

kiem_test() {
	echo "== test trước khi build (BUILD.md §3)"
	"$GODOT" --headless --path . -s res://tests/run_tests.gd 2>&1 | tail -3 | tee /dev/stderr | grep -q " 0 lỗi" || die "test có lỗi — không build"
}

dong_bo() {   # $1 = "" | android | ios (nộp store: chặn mã thử)
	local rc=0
	"$GODOT" --headless --path . -s res://tools/dong_bo_kiem_tien.gd -- ${1:+--nop-store=$1} 2>&1 | grep "dong_bo_kiem_tien" || true
	"$GODOT" --headless --path . -s res://tools/dong_bo_kiem_tien.gd -- --kiem ${1:+--nop-store=$1} >/dev/null 2>&1 || rc=$?
	(( rc == 0 )) || die "kiem_tien.json chưa sẵn sàng để nộp store (mã $rc) — xem dòng dong_bo_kiem_tien ở trên"
}

# Bản THỬ (thu_qc, ios_thu) KHÔNG BAO GIỜ dùng mã AdMob thật: tự xem / bấm quảng cáo thật của mình là vi phạm chính sách AdMob.
# ma_thu_bat tạm thay mã trong kiem_tien.json bằng mã thử của Google (bản gốc giữ ở export/); ma_thu_tat trả lại rồi đồng bộ lại project.godot.
KT="$GD/assets/data/kiem_tien.json"
KT_GOC="$GD/export/.kiem_tien.json.goc"
ma_thu_bat() {
	cp "$KT" "$KT_GOC"
	python3 - "$KT" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding="utf-8"))
thu = {"android": ("ca-app-pub-3940256099942544~3347511713", "ca-app-pub-3940256099942544/5224354917"),
       "ios": ("ca-app-pub-3940256099942544~1458002511", "ca-app-pub-3940256099942544/1712485313")}
for nen, (app, rew) in thu.items():
    q = d["quang_cao"][nen]
    q["app_id"], q["rewarded_id"], q["rewarded_theo_diem"] = app, rew, {}
with open(p, "w", encoding="utf-8") as f:
    json.dump(d, f, ensure_ascii=False, indent="\t")
    f.write("\n")
PY
}
ma_thu_tat() {
	[[ -f "$KT_GOC" ]] || return 0
	mv "$KT_GOC" "$KT"
	dong_bo
}

xuat_android() {   # $1 = đường ra, $2 = định dạng (0 APK, 1 AAB)
	local ra="$1" fmt="$2"
	cp export_presets.cfg "$OUT/.export_presets.cfg.goc"
	trap 'mv "$OUT/.export_presets.cfg.goc" "$GD/export_presets.cfg"; ma_thu_tat' EXIT   # khôi phục cả khi lỗi giữa chừng
	# Chỉ đổi định dạng của preset "Android Release" (preset.2) cho lần xuất này; khôi phục file khi xong.
	awk -v f="$fmt" '/^\[preset\.2\.options\]/{p=1} /^\[preset\.3\]/{p=0} p && /^gradle_build\/export_format=/{$0="gradle_build/export_format=" f} {print}' \
		"$OUT/.export_presets.cfg.goc" > export_presets.cfg
	local rc=0
	"$GODOT" --headless --path . ${TEMPLATE[@]+"${TEMPLATE[@]}"} --export-release "Android Release" "$ra" || rc=$?
	mv "$OUT/.export_presets.cfg.goc" "$GD/export_presets.cfg"
	trap ma_thu_tat EXIT
	TEMPLATE=()
	(( rc == 0 )) || die "Godot xuất lỗi (mã $rc)"
	[[ -s "$ra" ]] || die "không xuất được $ra"
	ls -l "$ra"
}

trap ma_thu_tat EXIT   # bản thử: luôn trả mã thật về kiem_tien.json, kể cả khi lỗi
case "$MODE" in
	aab)
		: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:=$HOME/keys/laclongquan-upload.jks}"
		: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:=upload}"
		[[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]] || die "chưa có upload key $GODOT_ANDROID_KEYSTORE_RELEASE_PATH — chạy tools/tao_keystore.sh"
		if [[ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ]]; then
			GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(security find-generic-password -s laclongquan-android-upload -w 2>/dev/null)" \
				|| die "không có mật khẩu upload key (biến môi trường hoặc Keychain laclongquan-android-upload)"
		fi
		export GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
		dong_bo android
		kiem_test
		xuat_android "$OUT/lac_long_quan.aab" 1
		echo "Xong: $OUT/lac_long_quan.aab — tải lên Play Console › Thử nghiệm nội bộ (chủ dự án)."
		;;
	thu)
		# Khóa debug (giống pixel3.sh build) — bản này KHÔNG được nộp: Play từ chối khóa debug, và nó không phải upload key.
		DKS="$HOME/.android/debug.keystore"
		[[ -f "$DKS" ]] || DKS="$HOME/Library/Application Support/Godot/keystores/debug.keystore"
		[[ -f "$DKS" ]] || die "không thấy debug.keystore (chạy tools/pixel3.sh build một lần)"
		export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$DKS" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey \
			GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
		ma_thu_bat
		dong_bo
		xuat_android "$OUT/KHONG_NOP_STORE_lac_long_quan_release.aab" 1
		xuat_android "$OUT/KHONG_NOP_STORE_lac_long_quan_release.apk" 0
		ma_thu_tat
		echo "Xong (KHÔNG NỘP STORE — ký bằng khóa debug): $OUT/KHONG_NOP_STORE_lac_long_quan_release.{aab,apk}"
		;;
	thu_qc)
		DKS="$HOME/.android/debug.keystore"
		[[ -f "$DKS" ]] || DKS="$HOME/Library/Application Support/Godot/keystores/debug.keystore"
		[[ -f "$DKS" ]] || die "không thấy debug.keystore (chạy tools/pixel3.sh build một lần)"
		export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$DKS" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey \
			GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
		ma_thu_bat
		dong_bo
		ra="$OUT/KHONG_NOP_STORE_kiem_tien_thu.apk"
		rc=0
		"$GODOT" --headless --path . ${TEMPLATE[@]+"${TEMPLATE[@]}"} --export-release "Android KiemTienThu" "$ra" || rc=$?
		ma_thu_tat
		(( rc == 0 )) || die "Godot xuất lỗi (mã $rc)"
		[[ -s "$ra" ]] || die "không xuất được $ra"
		ls -l "$ra"
		echo "Xong (KHÔNG NỘP STORE — mã quảng cáo THỬ, khóa debug): cài bằng LLQ_APK=$ra tools/pixel3.sh cai"
		;;
	ios)
		dong_bo ios
		kiem_test
		"$GODOT" --headless --path . --export-release "iOS" "$GD/export/ios/LacLongQuan.ipa"
		ls -l "$GD/export/ios/"
		;;
	ios_thu)
		# Bản THỬ iOS (release + StoreKit sandbox + quảng cáo THỬ của Google), ký Development để cài thẳng lên iPhone — KHÔNG NỘP STORE.
		# Chỉ đổi export_method_release của preset "iOS" (preset.3) thành 1 (Development) cho lần xuất này; khôi phục file khi xong.
		ma_thu_bat
		dong_bo
		mkdir -p "$GD/export/ios_thu"
		cp export_presets.cfg "$GD/export/ios_thu/.export_presets.cfg.goc"
		trap 'mv "$GD/export/ios_thu/.export_presets.cfg.goc" "$GD/export_presets.cfg"; ma_thu_tat' EXIT
		awk '/^\[preset\.3\.options\]/{p=1} /^\[preset\.4\]/{p=0} p && /^application\/export_method_release=/{$0="application/export_method_release=1"} {print}' \
			"$GD/export/ios_thu/.export_presets.cfg.goc" > export_presets.cfg
		rc=0
		"$GODOT" --headless --path . --export-release "iOS" "$GD/export/ios_thu/KHONG_NOP_STORE_LacLongQuan.ipa" || rc=$?
		mv "$GD/export/ios_thu/.export_presets.cfg.goc" "$GD/export_presets.cfg"
		trap ma_thu_tat EXIT
		ma_thu_tat
		(( rc == 0 )) || die "Godot xuất lỗi (mã $rc)"
		ls -l "$GD/export/ios_thu/"
		echo "Xong (KHÔNG NỘP STORE): xcrun devicectl device install app --device <UDID> export/ios_thu/KHONG_NOP_STORE_LacLongQuan.ipa"
		;;
	*)
		sed -n '2,16p' "$0"; exit 1 ;;
esac
