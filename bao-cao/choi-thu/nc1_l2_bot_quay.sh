#!/bin/bash
# Bot chơi cả lượt trên máy, quay video nền, chờ app tự thoát hoặc hết giờ; in log.
# s2.sh <tên> <giây quay> <giây chờ> <cờ...>
export LLQ_P3=nguoi-choi-1
P3=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/tools/pixel3.sh
S=/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad
ten=$1; q=$2; d=$3; shift 3
"$P3" chay "$@" 2>&1 | tail -2
date +%T
"$P3" quay "$q" "$S/p3/$ten.mp4" > "$S/p3/$ten.quay.log" 2>&1 &
sleep "$d"
"$P3" anh "$S/p3/${ten}_cuoi.png" > /dev/null
sips -Z 900 "$S/p3/${ten}_cuoi.png" --out "$S/p3/v_${ten}_cuoi.png" > /dev/null
"$P3" log 2>&1 | grep -vE "^\s*$" | grep -iE "SCRIPT ERROR|E/godot|FATAL|ANR|phong|ket qua|kết quả|QUA|THUA|bot" | tail -25
wait
date +%T
