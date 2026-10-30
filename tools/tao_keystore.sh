#!/usr/bin/env bash
# tao_keystore.sh — tạo UPLOAD KEY Android cho Google Play (story 008, docs/BUILD.md §6.3). CHỦ DỰ ÁN chạy một lần, giữ file và sao lưu.
#
#   tools/tao_keystore.sh            # in các bước, rồi hỏi mật khẩu và tạo ~/keys/laclongquan-upload.jks (alias "upload")
#   tools/tao_keystore.sh --in       # chỉ in hướng dẫn, không tạo gì
#
# - Keystore nằm NGOÀI repo (~/keys/, quyền 700/600) — .gitignore còn chặn *.jks / *.keystore / export_credentials.cfg phòng khi lỡ chép vào.
# - Mật khẩu KHÔNG ghi vào repo hay export_presets.cfg: script lưu vào Keychain của macOS (service "laclongquan-android-upload");
#   tools/build_phat_hanh.sh đọc lại từ Keychain (hoặc từ biến môi trường GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD).
# - Đây là upload key: bật Play App Signing (mặc định với app mới) → Google giữ khóa ký app; mất upload key thì xin Google đặt lại,
#   không mất app. Vẫn phải sao lưu: ~/keys/laclongquan-upload.jks + mật khẩu (trình quản lý mật khẩu / ổ ngoài).
# - Không tạo lại nếu file đã có (không bao giờ ghi đè khóa).
set -euo pipefail

KEYS_DIR="${LLQ_KEYS_DIR:-$HOME/keys}"
KS="$KEYS_DIR/laclongquan-upload.jks"
ALIAS="upload"
SERVICE="laclongquan-android-upload"
JBR="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
KEYTOOL="${KEYTOOL:-$JBR/bin/keytool}"
[[ -x "$KEYTOOL" ]] || KEYTOOL="$(command -v keytool || true)"

huong_dan() {
	cat <<EOF
== Upload key Android — Lạc Long Quân: Trừ Yêu (studio.boolery.laclongquan)
File:     $KS   (ngoài repo, KHÔNG commit)
Alias:    $ALIAS
Thuật toán: RSA 4096, hạn 10000 ngày (~27 năm; Play yêu cầu hết hạn sau 22/10/2033)
Mật khẩu: một mật khẩu cho cả keystore và khóa (PKCS12) — lưu vào Keychain service "$SERVICE"

Lệnh tương đương nếu muốn tự gõ:
  mkdir -p "$KEYS_DIR" && chmod 700 "$KEYS_DIR"
  "$KEYTOOL" -genkeypair -v -storetype PKCS12 -keystore "$KS" -alias $ALIAS \\
      -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Tai Phan Van, O=Boolery Studio, C=VN"
  security add-generic-password -a "\$USER" -s $SERVICE -w '<mật khẩu>'
  chmod 600 "$KS"

Sau đó:
  1. Sao lưu $KS + mật khẩu (2 nơi, ngoài máy này).
  2. tools/build_phat_hanh.sh aab   → export/android/lac_long_quan.aab (ký bằng upload key này)
  3. Play Console › tạo app › Thử nghiệm nội bộ › tải AAB lên; Play App Signing: chọn "Google tạo và quản lý khóa ký app".
EOF
}

huong_dan
[[ "${1:-}" == "--in" ]] && exit 0
[[ -n "$KEYTOOL" ]] || { echo "tao_keystore.sh: không thấy keytool (cài Android Studio hoặc JDK 17)" >&2; exit 1; }
if [[ -e "$KS" ]]; then
	echo "Đã có $KS — không tạo lại (không bao giờ ghi đè khóa phát hành)."
	"$KEYTOOL" -list -keystore "$KS" -alias "$ALIAS" -storetype PKCS12 || true
	exit 0
fi
echo
read -r -s -p "Mật khẩu mới cho upload key (≥ 12 ký tự): " PW; echo
read -r -s -p "Nhập lại: " PW2; echo
[[ "$PW" == "$PW2" ]] || { echo "Hai lần không khớp." >&2; exit 1; }
(( ${#PW} >= 12 )) || { echo "Mật khẩu quá ngắn." >&2; exit 1; }
mkdir -p "$KEYS_DIR" && chmod 700 "$KEYS_DIR"
export LLQ_PW="$PW"   # keytool đọc từ biến môi trường (không lộ trên dòng lệnh / ps)
"$KEYTOOL" -genkeypair -v -storetype PKCS12 -keystore "$KS" -alias "$ALIAS" -keyalg RSA -keysize 4096 -validity 10000 \
	-dname "CN=Tai Phan Van, O=Boolery Studio, C=VN" -storepass:env LLQ_PW -keypass:env LLQ_PW
chmod 600 "$KS"
security add-generic-password -U -a "$USER" -s "$SERVICE" -w "$PW"
echo "Xong: $KS (alias $ALIAS), mật khẩu trong Keychain \"$SERVICE\". NHỚ SAO LƯU."
