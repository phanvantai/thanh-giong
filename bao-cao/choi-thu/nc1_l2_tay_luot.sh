#!/bin/bash
# Lượt chạm tay: chay <cờ> + quay video nền + nhịp né, rồi chụp màn.
# s1.sh <tên> <giây quay> <số nhịp> <cờ...>
export LLQ_P3=nguoi-choi-1
P3=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/tools/pixel3.sh
S=/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad
ten=$1; q=$2; n=$3; shift 3
mkdir -p "$S/p3"
"$P3" chay "$@" 2>&1 | tail -2
"$P3" quay "$q" "$S/p3/$ten.mp4" > "$S/p3/$ten.quay.log" 2>&1 &
sleep 8
date +%T
if (( n > 0 )); then bash "$S/tay_trum.sh" "$n" 2>&1 | tail -1; fi
"$P3" anh "$S/p3/${ten}_sau.png" > /dev/null
date +%T
echo ok
