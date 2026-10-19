#!/bin/bash
# Chạm tay thật qua adb ở phòng Thuồng Luồng: đứng bắn ~1,4 s, né ngang/dọc 0,4 s, cứ 3 nhịp chạm đúp (Hóa Rồng nếu đầy).
# Gọi khi game đã vào trận. Đối số: số nhịp.
export LLQ_P3=nguoi-choi-1
P3=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/tools/pixel3.sh
N=${1:-40}
huong=( "-30 0" "30 0" "30 0" "-30 0" "0 -30" "0 30" )
for ((i=0;i<N;i++)); do
  sleep 1.2
  read dx dy <<< "${huong[$((i % 6))]}"
  "$P3" vuot 135 330 $((135+dx)) $((330+dy)) 400
  if (( i % 3 == 2 )); then "$P3" cham_dup 135 330; fi
  echo "nhip $i $(date +%T)"
done
