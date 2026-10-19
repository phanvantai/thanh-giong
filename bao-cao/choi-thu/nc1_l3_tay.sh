#!/bin/bash
# nguoi-choi-1 lượt 3 — chạm tay trên Pixel 3 thật, GIỮ NGÓN thật bằng `input motionevent` (DOWN … MOVE … UP),
# không chỉ `input swipe` (swipe kết thúc là nhấc ngón). Toạ độ LOGIC 270 × 540 (×4 ra px màn).
# Dùng sau `pixel3.sh giu nguoi-choi-1 <phút>`. Mỗi đối số là một lệnh:
#   "giu X Y DX DY GIAY"   đặt ngón ở (X,Y), kéo tới (X+DX, Y+DY) trong 0,15 s rồi GIỮ thêm GIAY giây, nhấc ngón
#   "cham X Y" | "dup X Y" | "ngu GIAY" | "anh TEN"  (anh: screencap vào $RA/TEN.png)
SERIAL=89NX0C3U2
RA=${RA:?đặt RA=<thư mục ảnh>}
mkdir -p "$RA"
s=4
for l in "$@"; do
  set -- $l
  case "$1" in
    giu)
      x=$(($2*s)); y=$(($3*s)); x2=$((($2+$4)*s)); y2=$((($3+$5)*s)); xm=$(((x+x2)/2)); ym=$(((y+y2)/2))
      adb -s $SERIAL shell "input motionevent DOWN $x $y; input motionevent MOVE $xm $ym; input motionevent MOVE $x2 $y2; sleep $6; input motionevent UP $x2 $y2" ;;
    cham) adb -s $SERIAL shell input tap $(($2*s)) $(($3*s)) ;;
    dup) adb -s $SERIAL shell "input tap $(($2*s)) $(($3*s)); input tap $(($2*s)) $(($3*s))" ;;
    ngu) sleep "$2" ;;
    anh) adb -s $SERIAL exec-out screencap -p > "$RA/$2.png" ;;
  esac
done
date +%T
