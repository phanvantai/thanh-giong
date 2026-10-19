#!/bin/bash
# nguoi-choi-1 lượt 3 — một đoạn chơi trên Pixel 3: chay <cờ> → quay video nền → chờ app vào trận → chạy dãy lệnh tay (nc1_l3_tay.sh)
# bash nc1_l3_doan.sh <tên> <giây quay> <file lệnh> <cờ...>      (file lệnh: mỗi dòng một lệnh của nc1_l3_tay.sh; dòng trống/# bỏ)
export LLQ_P3=nguoi-choi-1
P3=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/tools/pixel3.sh
TAY=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/bao-cao/choi-thu/nc1_l3_tay.sh
export RA=/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad/l3/p3
mkdir -p "$RA"
ten=$1; q=$2; lenh=$3; shift 3
"$P3" chay "$@" 2>&1 | tail -1
"$P3" quay "$q" "$RA/$ten.mp4" > "$RA/$ten.quay.log" 2>&1 &
sleep 7
echo "bat dau tay $(date +%T)"
cmds=()
while IFS= read -r l; do [[ -z "$l" || "$l" == \#* ]] || cmds+=("$l"); done < "$lenh"
bash "$TAY" "${cmds[@]}"
wait
"$P3" log 2>&1 | grep -E "SCRIPT ERROR|E/godot|FATAL|ANR" | head -5
echo "xong $(date +%T)"
