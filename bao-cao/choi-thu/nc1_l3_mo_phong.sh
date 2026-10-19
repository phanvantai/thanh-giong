#!/bin/bash
# nguoi-choi-1 lượt 3: bot HEADLESS trên Mac (không cửa sổ), 30 lượt mỗi mức, hồ sơ trống, dừng khi vào phòng 11.
# bash nc1_l3_mo_phong.sh <thư mục ra>
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
GD=/Users/november/Project/games/asset-gamemaker/.claude/worktrees/lac-long-quan/games/lac-long-quan/godot
RA=${1:?thư mục ra}
mkdir -p "$RA"
cd "$GD" || exit 1
for m in de trung_binh gioi; do
  "$GODOT" --headless --path . -s res://tools/mo_phong.gd -- --lan=30 --seed=101 --bot=$m \
    --ho-so=res://tests/ho_so/trong.json --dung-phong=11 --im > "$RA/mp_$m.txt" 2>&1
done
"$GODOT" --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --seed=101 --bot=de --luyen-trum --im > "$RA/mp_de_trum.txt" 2>&1
echo xong
