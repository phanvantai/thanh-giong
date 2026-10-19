#!/bin/bash
# Chạy một dãy lệnh pixel3.sh (mỗi đối số là một lệnh, dạng "vuot 135 400 135 370 5500"), cuối cùng chụp màn vào p3/<tên>.png
export LLQ_P3=nguoi-choi-1
P3=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot/tools/pixel3.sh
S=/private/tmp/claude-501/-Users-november-Project-games-asset-gamemaker/fd747847-96b4-4658-b663-8299c331bacb/scratchpad
ten=$1; shift
for l in "$@"; do
  if [[ "$l" == ngu* ]]; then sleep "${l#ngu }"; else "$P3" $l; fi
done
"$P3" anh "$S/p3/$ten.png" > /dev/null
sips -Z 900 "$S/p3/$ten.png" --out "$S/p3/v_$ten.png" > /dev/null
date +%T
