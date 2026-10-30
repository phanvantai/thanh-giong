#!/usr/bin/env bash
# pixel3.sh — build / cài / chạy "Lạc Long Quân: Trừ Yêu" trên Pixel 3 thật qua USB (bao-cao/choi-thu/PIXEL3.md).
# Chạy từ bất kỳ đâu:  tools/pixel3.sh <lệnh> [...]
#
#   choi [cờ...]            build + cai + chay (một lệnh cho agent chơi thử)
#   build                   xuất APK debug arm64 → export/android/lac_long_quan_debug.apk
#   build_do [đường dẫn]    xuất bản ĐO HIỆU NĂNG release (preset "Android HieuNang": template release + thẻ hieu_nang; ký bằng khóa debug)
#                           → export/android/lac_long_quan_hieu_nang.apk; cài: LLQ_APK=<file> cai. Cờ của `chay` đi qua thư mục ngoài
#                           của app (/sdcard/Android/data/<gói>/files/co_thu.txt) vì release không run-as được (không lay_anh / PSS smaps).
#   cai                     adb install -r APK (giữ dữ liệu app)
#   chay [cờ...]            dừng app, ghi cờ vào user://co_thu.txt (không cờ = xóa file → chơi thường), mở app
#                           --kich-ban=<file trên Mac> được đẩy lên user://kich_ban/<tên> rồi tự đổi đường dẫn;
#                           (dòng `anh /đường/dẫn/x.png` đổi thành `anh x.png` → user://anh/x.png);
#                           --kich-ban=res://... dùng kịch bản đóng gói trong APK (tests/kich_ban/*.txt);
#                           --anh=/đường/dẫn/x.png đổi thành --anh=x.png. Mỗi lần chay xóa user://anh/ cũ.
#   doi [giây]              chờ app tự thoát (kịch bản xong / --anh) tối đa N giây (mặc định 300); in log của lần chạy
#   lay_anh <thư mục>       kéo mọi ảnh user://anh/*.png (+ .json) của lần chạy về thư mục trên Mac
#   dung                    force-stop app
#   cham X Y                chạm 1 cú theo toạ độ LOGIC (px 270 × 540 của game; ×4 ra px màn 1080 × 2160)
#   cham_dup X Y            chạm đúp (Hóa Rồng khi Long Khí đầy) — hai cú tap trong một lần adb shell
#   vuot X1 Y1 X2 Y2 [ms]   kéo theo toạ độ logic (mặc định 600 ms) — giữ ngón suốt thời gian kéo
#   quay <giây> <file.mp4>  adb screenrecord (≤ 180 s) rồi kéo file về
#   anh <file.png>          chụp màn hình thật (screencap)
#   lay <đường dẫn user://> <file>   kéo một file trong user:// về (vd. lay anh/co_ban_chon_the.png /tmp/a.png)
#   log [-f]                logcat từ lần `chay` gần nhất, lọc godot / app / crash (-f: theo dõi tiếp)
#   hieu_nang [giây] [cờ...] bot trung_binh bất tử chơi phòng 1 → 10 có --log-hieu-nang; ghi nhiệt độ + bộ nhớ;
#                           in các dòng HN-PHONG / HN-TONG; log đầy đủ → export/hieu_nang_<giờ>.log
#   khoi_dong [lần]         đo khởi động lạnh (07 §10 ≤ 3 s tới Làng): force-stop → am start; logcat "START u0" → "OnGodotMainLoopStarted"
#                           (main.tscn đã _ready, Làng dựng xong). Mặc định 3 lần. Chạy được cả bản release (không cần cờ)
#   thong_tin               máy, màn, nhiệt, gói đã cài
#   giu <tên> [phút]        GIỮ MÁY cho riêng mình (chờ tới khi máy rảnh; tự hết hạn sau N phút, mặc định 15)
#   tha <tên>               trả máy;  ai: xem ai đang giữ
#   Khi có người giữ, mọi lệnh đụng máy của người khác phải chờ. Người giữ gọi lệnh với LLQ_P3=<tên>:
#     LLQ_P3=sua-D tools/pixel3.sh choi --phong=4
#
# Biến môi trường: ADB_SERIAL (mặc định 89NX0C3U2), GODOT (mặc định /Applications/Godot.app/Contents/MacOS/Godot),
#   LLQ_APK (đường dẫn APK cho build / cai, mặc định export/android/lac_long_quan_debug.apk).
# Chỉ đụng tới gói studio.boolery.laclongquan (và bản dev cũ com.example.laclongquan) — không gỡ / xóa dữ liệu app khác.
set -euo pipefail

SERIAL="${ADB_SERIAL:-89NX0C3U2}"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PKG="studio.boolery.laclongquan"   # mã ứng dụng thật (story 008, 30/10); bản cài cũ com.example.laclongquan cũng là của dự án
GD="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APK="${LLQ_APK:-$GD/export/android/lac_long_quan_debug.apk}"   # LLQ_APK=<đường dẫn>: build/cài APK riêng (không đè APK chung của agent khác)
STAMP="$GD/export/.lan_chay_cuoi"
SCALE=4   # Pixel 3 1080 × 2160: s = min(1080/270, 2160/480) = 4 → vùng logic 270 × 540

adb_() { adb -s "$SERIAL" "$@"; }
die() { echo "pixel3.sh: $*" >&2; exit 1; }

KHOA="$GD/export/.khoa_pixel3.d"

# In "<tên> <hết hạn epoch>" nếu đang có người giữ máy (khóa hết hạn thì tự gỡ).
chu_khoa() {
	[[ -f "$KHOA/chu" ]] || return 0
	local ten het; read -r ten het < "$KHOA/chu" || true
	if (( $(date +%s) > ${het:-0} )); then rm -rf "$KHOA"; return 0; fi
	echo "$ten $het"
}

cho_luot() {
	local ai
	while ai="$(chu_khoa)"; [[ -n "$ai" && "${ai%% *}" != "${LLQ_P3:-}" ]]; do
		echo "pixel3.sh: máy đang được '${ai%% *}' giữ — chờ..." >&2; sleep 15
	done
}

# Máy mất USB (19/10 ~17:50) → báo ngay, không giữ khóa / không xếp hàng chờ một máy không có.
co_may() {
	adb_ get-state >/dev/null 2>&1 || die "không thấy máy $SERIAL trên USB (adb devices rỗng) — không giữ máy. Báo chủ dự án / trưởng nhóm cắm lại cáp."
}

cmd_giu() {
	local ten="${1:?tên người giữ}" phut="${2:-15}"
	co_may
	mkdir -p "$GD/export"
	while true; do
		chu_khoa >/dev/null
		if mkdir "$KHOA" 2>/dev/null || [[ "$(chu_khoa | cut -d' ' -f1)" == "$ten" ]]; then
			echo "$ten $(( $(date +%s) + phut * 60 ))" > "$KHOA/chu"; break
		fi
		echo "pixel3.sh: máy đang được '$(chu_khoa | cut -d' ' -f1)' giữ — chờ..." >&2; sleep 15
		co_may
	done
	echo "== '$ten' giữ máy $phut phút. Gọi lệnh với LLQ_P3=$ten; xong: $0 tha $ten"
}

cmd_tha() {
	if [[ "$(chu_khoa | cut -d' ' -f1)" == "${1:-}" ]]; then rm -rf "$KHOA"; echo "== đã trả máy"; else echo "== '${1:-}' không giữ máy"; fi
}

can_may() {
	cho_luot
	co_may
}

cmd_build() {
	mkdir -p "$(dirname "$APK")" "$GD/export"
	touch "$GD/export/.gdignore"   # Godot không quét / import bản xuất (export/ios có PNG icon)
	[[ -f "$HOME/.android/debug.keystore" ]] || keytool -genkeypair -v -keystore "$HOME/.android/debug.keystore" \
		-storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
		-dname "CN=Android Debug,O=Android,C=US"
	echo "== export Android debug → $APK"
	local t0=$SECONDS
	GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$HOME/.android/debug.keystore" \
	GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey" \
	GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android" \
		"$GODOT" --headless --path "$GD" --export-debug "Android" "$APK" 2>&1 | grep -v "^\s*$" | tail -25
	[[ -f "$APK" ]] || die "export không ra APK"
	# Dung lượng thật (byte): `du -h` đếm khối đĩa, từng báo 98 M cho APK 94,6 MB và 80 M cho 67,7 MB (07 §10: ≤ 80 MB).
	echo "== xong ($((SECONDS - t0)) s): $(( $(stat -f%z "$APK") / 1000000 )) MB $APK"
}

cmd_build_do() {
	local out="${1:-$GD/export/android/lac_long_quan_hieu_nang.apk}"
	mkdir -p "$(dirname "$out")"
	local t0=$SECONDS
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.android/debug.keystore" \
	GODOT_ANDROID_KEYSTORE_RELEASE_USER="androiddebugkey" \
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="android" \
		"$GODOT" --headless --path "$GD" --export-release "Android HieuNang" "$out" 2>&1 | grep -v "^\s*$" | tail -5
	[[ -f "$out" ]] || die "export không ra APK"
	echo "== xong ($((SECONDS - t0)) s): $(( $(stat -f%z "$out") / 1000000 )) MB $out (release đo hiệu năng)"
}

cmd_cai() {
	can_may
	[[ -f "$APK" ]] || die "chưa có APK — chạy: $0 build"
	adb_ install -r --no-incremental "$APK"
}

cmd_dung() { can_may; adb_ shell am force-stop "$PKG"; }

# Ghi stdin vào files/<đường dẫn> của app (run-as: chỉ app debuggable).
ghi_file() {
	local rel="$1"
	adb_ shell "run-as $PKG sh -c 'mkdir -p files/$(dirname "$rel") && cat > files/$rel'"
}

# Bản đang cài debuggable? (run-as được). Bản đo release (preset "Android HieuNang", story 007) thì không — cờ đi qua thư mục ngoài riêng
# của app (src/co_thu.gd FILE_HIEU_NANG), không có lay_anh / kịch bản đẩy lên user://.
NGOAI="/sdcard/Android/data/$PKG/files"
co_run_as() { adb_ shell "run-as $PKG true" >/dev/null 2>&1; }

# Mã / tài nguyên trên Mac mới hơn APK → cảnh báo (APK đang cài chạy bản cũ; kịch bản thì đã tự đẩy bản mới, xem cmd_chay).
canh_bao_apk_cu() {
	[[ -f "$APK" ]] || return 0
	local moi; moi="$(cd "$GD" && find project.godot src scenes tests assets localization -newer "$APK" -type f \
		\( -name '*.gd' -o -name '*.tscn' -o -name '*.tres' -o -name '*.json' -o -name '*.png' -o -name '*.wav' -o -name '*.ogg' \
		-o -name 'project.godot' \) 2>/dev/null | grep -v '^tests/kich_ban/' || true)"
	[[ -n "$moi" ]] || return 0
	echo "pixel3.sh: CẢNH BÁO APK ($(date -r "$APK" '+%d/%m %H:%M')) cũ hơn $(wc -l <<< "$moi" | tr -d ' ') file trên Mac, vd. $(head -3 <<< "$moi" | tr '\n' ' ')" >&2
	echo "pixel3.sh:   → máy đang chạy mã cũ; build lại (không cần giữ máy): $0 build, rồi $0 cai" >&2
}

cmd_chay() {
	can_may
	canh_bao_apk_cu
	adb_ shell pm path "$PKG" >/dev/null 2>&1 || die "chưa cài $PKG — chạy: $0 cai"
	adb_ shell am force-stop "$PKG"
	local flags=()
	for a in "$@"; do
		if [[ "$a" == --kich-ban=* ]]; then
			local f="${a#--kich-ban=}"
			# res://tests/kich_ban/x.txt: APK chỉ giữ bản lúc build (lượt 2, 19/10: vo_dau.txt sửa 20:24 sau build 20:18 → chạy bản cũ, số sai
			# README). Có file cùng tên trên Mac thì luôn đẩy bản Mac hiện tại lên user:// — kịch bản không phụ thuộc lần build.
			if [[ "$f" == res://* && -f "$GD/${f#res://}" ]]; then
				echo "== kịch bản $f → đẩy bản Mac hiện tại (không dùng bản đóng gói trong APK)"
				f="$GD/${f#res://}"
			fi
			if [[ "$f" != res://* && "$f" != user://* ]]; then
				[[ -f "$f" ]] || die "không thấy kịch bản $f"
				local nm; nm="$(basename "$f")"
				# `anh /đường/dẫn/Mac/x.png` không ghi được trên máy → đổi thành `anh x.png` (user://anh/x.png; lấy về: lay_anh).
				sed -E 's#^([[:space:]]*anh[[:space:]]+)/.*/([^/]+)$#\1\2#' "$f" | ghi_file "kich_ban/$nm"
				a="--kich-ban=user://kich_ban/$nm"
			fi
		elif [[ "$a" == --anh=/* ]]; then
			a="--anh=$(basename "${a#--anh=}")"
		fi
		flags+=("$a")
	done
	if co_run_as; then
		adb_ shell "run-as $PKG rm -rf files/anh"   # ảnh của lần chạy trước
		if ((${#flags[@]})); then
			printf '%s\n' "${flags[@]}" | ghi_file co_thu.txt
			echo "== cờ: ${flags[*]}"
		else
			adb_ shell "run-as $PKG rm -f files/co_thu.txt"
			echo "== không cờ (chơi thường)"
		fi
	else
		# bản release đo hiệu năng (không debuggable): cờ ghi vào thư mục ngoài riêng của app
		if ((${#flags[@]})); then
			adb_ shell "mkdir -p $NGOAI && echo '${flags[*]}' > $NGOAI/co_thu.txt"
			echo "== cờ (bản release đo, $NGOAI/co_thu.txt): ${flags[*]}"
		else
			adb_ shell "rm -f $NGOAI/co_thu.txt"
			echo "== không cờ (chơi thường, bản release)"
		fi
	fi
	adb_ shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r' > "$STAMP"
	local act
	act="$(adb_ shell cmd package resolve-activity --brief "$PKG" | tr -d '\r' | tail -1)"
	adb_ shell am start -n "$act" >/dev/null
	echo "== đã mở $act"
}

cmd_doi() {
	can_may
	local lim="${1:-300}" t=0
	sleep 2
	while adb_ shell pidof "$PKG" >/dev/null 2>&1; do
		sleep 2; t=$((t + 2))
		((t < lim)) || { echo "== hết $lim s, app vẫn chạy"; break; }
	done
	cmd_log
}

cmd_log() {
	can_may
	local since; since="$(cat "$STAMP" 2>/dev/null || echo "")"
	local args=(-v time)
	[[ -n "$since" ]] && args+=(-T "$since")
	# Tag godot (print/push_error/SCRIPT ERROR), GodotActivity (intent), crash Java/native, ANR / chết tiến trình của app.
	local re="/godot |/GodotActivity|E/AndroidRuntime|F/DEBUG|F/libc|ANR in $PKG|ActivityManager.*$PKG.*(died|Kill|crash)"
	if [[ "${1:-}" == "-f" ]]; then
		adb_ logcat "${args[@]}" | grep --line-buffered -E "$re" | grep --line-buffered -v "/adbd"
	else
		adb_ logcat -d "${args[@]}" | grep -E "$re" | grep -v "/adbd" || true
	fi
}

cmd_cham() {
	can_may
	[[ $# -eq 2 ]] || die "cham X Y (toạ độ logic)"
	adb_ shell input tap $(($1 * SCALE)) $(($2 * SCALE))
}

# Hai cú `input tap` trong CÙNG một lần adb shell (cách ~0,2–0,3 s, lọt luật chạm đúp ≤ 250 ms của 07 §7 — thử 19/10: Hóa Rồng được).
# Gọi hai lần `cham` riêng thì mỗi lần tốn ~0,4 s → quá 250 ms, không Hóa Rồng.
cmd_cham_dup() {
	can_may
	[[ $# -eq 2 ]] || die "cham_dup X Y (toạ độ logic)"
	local x=$(($1 * SCALE)) y=$(($2 * SCALE))
	adb_ shell "input tap $x $y; input tap $x $y"
}

cmd_vuot() {
	can_may
	[[ $# -ge 4 ]] || die "vuot X1 Y1 X2 Y2 [ms] (toạ độ logic)"
	adb_ shell input swipe $(($1 * SCALE)) $(($2 * SCALE)) $(($3 * SCALE)) $(($4 * SCALE)) "${5:-600}"
}

cmd_quay() {
	can_may
	[[ $# -eq 2 ]] || die "quay <giây> <file.mp4>"
	local s="$1" out="$2" tmp="/sdcard/llq_quay_$$.mp4"
	((s <= 180)) || die "screenrecord tối đa 180 s"
	echo "== quay $s s ..."
	adb_ shell screenrecord --time-limit "$s" --bit-rate 8000000 "$tmp"
	sleep 1
	mkdir -p "$(dirname "$out")"
	# Kéo hỏng thì báo lỗi, giữ file trên máy để kéo tay (trước 19/10 tối lỗi bị nuốt, file nằm lại /sdcard).
	adb_ pull "$tmp" "$out" >/dev/null || die "adb pull hỏng — video còn trên máy: $tmp"
	adb_ shell rm -f "$tmp"
	echo "== $out"
}

cmd_anh() {
	can_may
	[[ $# -eq 1 ]] || die "anh <file.png>"
	adb_ exec-out screencap -p > "$1"
	echo "== $1"
}

cmd_lay() {
	can_may
	[[ $# -eq 2 ]] || die "lay <đường dẫn trong user://> <file>"
	adb_ exec-out run-as "$PKG" cat "files/${1#user://}" > "$2"
	[[ -s "$2" ]] || die "file rỗng / không có: user://${1#user://}"
	echo "== $2"
}

cmd_lay_anh() {
	can_may
	[[ $# -eq 1 ]] || die "lay_anh <thư mục trên Mac>"
	mkdir -p "$1"
	local f n=0
	for f in $(adb_ shell "run-as $PKG ls files/anh 2>/dev/null" | tr -d '\r'); do
		adb_ exec-out run-as "$PKG" cat "files/anh/$f" > "$1/$f"; n=$((n + 1))
	done
	echo "== $n file → $1"
}

nhiet() {
	# Nhiệt độ (°C) từ thermalservice: CPU/GPU/da máy + trạng thái ga (0 = không ga).
	adb_ shell dumpsys thermalservice 2>/dev/null | tr -d '\r' | awk '
		/Current temperatures from HAL/ {f=1; next}
		/Current cooling devices/ {f=0}
		f && /mName=/ { match($0, /mValue=[0-9.]+/); v=substr($0, RSTART+7, RLENGTH-7) + 0;
			match($0, /mName=[^,]+/); n=substr($0, RSTART+6, RLENGTH-6);
			if (n ~ /^cpu/ && v > c) c = v; if (n ~ /^gpu/ && v > g) g = v; if (n == "fps-therm-monitor") k = v }
		/Thermal Status:/ { s=$NF }
		END { printf "cpu=%.1f gpu=%.1f vo=%.1f throttle=%s", c, g, k, s }'
}

# Thời điểm hiện hình thật của lớp SurfaceView của game (SurfaceFlinger giữ 128 khung gần nhất ≈ 2,1 s) → nối vào $1.
sf_mau() {
	adb_ shell "dumpsys SurfaceFlinger --latency 'SurfaceView[$PKG/com.godot.game.GodotAppLauncher](BLAST)#0'" 2>/dev/null \
		| tr -d '\r' | awk 'NF == 3 && $2 > 0 && $2 < 9000000000000000000 {print $2}' >> "$1"
	echo "--" >> "$1"   # ranh giới mẫu: không tính khoảng cách giữa hai mẫu (có thể hụt khung giữa hai lần lấy)
}

# Thống kê khoảng cách giữa hai lần hiện hình (ms): fps, TB, p99, max, số khung > 25 / > 33 ms (rớt 1 / 2 vsync).
sf_tong() {
	python3 -I - "$1" <<'PY'
import sys
pairs, batch = set(), []
for l in list(open(sys.argv[1])) + ["--"]:
    l = l.strip()
    if l == "--":
        b = sorted(set(batch))
        pairs.update(zip(b, b[1:]))
        batch = []
    elif l:
        batch.append(int(l))
iv = [(b - a) / 1e6 for a, b in sorted(pairs) if 0 < (b - a) / 1e6 < 1000]
if not iv:
    print("SF: không có mẫu"); sys.exit()
s = sorted(iv)
print("SF-TONG khung=%d fps=%.1f tb=%.2f p99=%.2f max=%.2f tre25=%d tre33=%d (%.2f%% khung rớt vsync)" % (
    len(iv), 1000 * len(iv) / sum(iv), sum(iv) / len(iv), s[min(len(s) - 1, int(len(s) * 0.99))], s[-1],
    sum(x > 25 for x in iv), sum(x > 33.4 for x in iv), 100 * sum(x > 25 for x in iv) / len(iv)))
PY
}

cmd_hieu_nang() {
	can_may
	local lim=900
	if [[ "${1:-}" =~ ^[0-9]+$ ]]; then lim="$1"; shift; fi
	local extra=("$@")
	((${#extra[@]})) || extra=(--seed=1)
	local log="$GD/export/hieu_nang_$(date +%Y%m%d_%H%M%S).log"
	: > "$log.sf"
	cmd_chay --tu-dong=trung_binh --bat-tu --log-hieu-nang "${extra[@]}"
	echo "== nhiệt lúc đầu: $(nhiet)" | tee "$log.nhiet"
	local t=0
	while ((t < lim)); do
		sleep 2; t=$((t + 2))
		sf_mau "$log.sf"
		((t % 10 == 0)) || continue
		# PSS đọc từ /proc/<pid>/smaps_rollup (nhân tính, không gọi vào app). Lượt 2, 19/10: `dumpsys meminfo` mỗi 10 s gọi binder vào chính
		# tiến trình game → một khung 70–85 ms đều đặn = nhiễu đo, không phải lỗi game. meminfo đầy đủ chỉ lấy một lần sau khi game xong.
		local pid mem; pid="$(adb_ shell pidof "$PKG" 2>/dev/null | tr -d '\r' | awk '{print $1}' || true)"
		mem="$( [[ -n "$pid" ]] && adb_ shell "run-as $PKG cat /proc/$pid/smaps_rollup" 2>/dev/null | tr -d '\r' | awk '/^Pss:/ {print $2; exit}' || true)"
		echo "t=${t}s $(nhiet) pss_cpu_kb=${mem:-?}" | tee -a "$log.nhiet"
		if adb_ logcat -d -v time -T "$(cat "$STAMP")" 2>/dev/null | grep -q "HN-TONG"; then break; fi
		adb_ shell pidof "$PKG" >/dev/null 2>&1 || { echo "== app đã thoát"; break; }
	done
	cmd_log > "$log"
	adb_ shell dumpsys meminfo "$PKG" 2>/dev/null | tr -d '\r' > "$log.mem" || true
	adb_ shell am force-stop "$PKG"
	echo "== log: $log  (+ .nhiet, .sf, .mem)"
	awk '/App Summary/,/TOTAL SWAP/' "$log.mem" | sed -n '3,12p'
	grep -E "HN-BAT|HN-PHONG|HN-TONG|SCRIPT ERROR|ERROR" "$log" | sed -E 's/^.*(HN-|SCRIPT|ERROR)/\1/' | head -60
	sf_tong "$log.sf" | tee -a "$log.nhiet"
}

cmd_khoi_dong() {
	can_may
	local n="${1:-3}" i log
	log="$(mktemp)"
	adb_ shell "rm -f $NGOAI/co_thu.txt" >/dev/null 2>&1 || true
	co_run_as && adb_ shell "run-as $PKG rm -f files/co_thu.txt"
	for ((i = 1; i <= n; i++)); do
		adb_ shell am force-stop "$PKG"; sleep 3; adb_ logcat -c
		adb_ shell am start -n "$PKG/com.godot.game.GodotAppLauncher" >/dev/null; sleep 9
		adb_ logcat -d -v epoch > "$log"
		python3 -I - "$log" "$i" <<'PY'
import sys
s = e = m = None
for l in open(sys.argv[1], errors="ignore"):
    t = l.split()[0] if l.split() else ""
    if s is None and "START u0" in l and "laclongquan" in l: s = float(t)
    if e is None and "Godot Engine v" in l: e = float(t)
    if m is None and "OnGodotMainLoopStarted" in l: m = float(t)
print("KHOI-DONG lần %s: tới Làng %.2f s (engine %.2f s)" % (sys.argv[2], m - s, e - s) if None not in (s, e, m) else "KHOI-DONG lần %s: thiếu mốc log" % sys.argv[2])
PY
	done
	rm -f "$log"
	echo "== nhiệt: $(nhiet)"
	adb_ shell am force-stop "$PKG"
}

cmd_thong_tin() {
	can_may
	echo "máy: $(adb_ shell getprop ro.product.model | tr -d '\r'), Android $(adb_ shell getprop ro.build.version.release | tr -d '\r')"
	echo "màn: $(adb_ shell wm size | tr -d '\r' | tail -1), $(adb_ shell wm density | tr -d '\r' | tail -1)"
	echo "nhiệt: $(nhiet)"
	echo "gói: $(adb_ shell pm path "$PKG" 2>/dev/null | tr -d '\r' || echo 'chưa cài')"
}

cmd="${1:-}"; shift || true
case "$cmd" in
	choi) cmd_build; cmd_cai; cmd_chay "$@" ;;
	build) cmd_build ;;
	build_do) cmd_build_do "$@" ;;
	cai) cmd_cai ;;
	chay) cmd_chay "$@" ;;
	doi) cmd_doi "$@" ;;
	dung) cmd_dung ;;
	cham) cmd_cham "$@" ;;
	cham_dup) cmd_cham_dup "$@" ;;
	vuot) cmd_vuot "$@" ;;
	quay) cmd_quay "$@" ;;
	anh) cmd_anh "$@" ;;
	lay) cmd_lay "$@" ;;
	lay_anh) cmd_lay_anh "$@" ;;
	log) cmd_log "$@" ;;
	hieu_nang) cmd_hieu_nang "$@" ;;
	thong_tin) cmd_thong_tin ;;
	khoi_dong) cmd_khoi_dong "$@" ;;
	giu) cmd_giu "$@" ;;
	tha) cmd_tha "$@" ;;
	ai) chu_khoa ;;
	*) sed -n '2,33p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; [[ -z "$cmd" ]] || exit 1 ;;
esac
