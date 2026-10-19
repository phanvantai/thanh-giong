# Chơi thử M1, người chơi 1, lượt 4 (20/10/2026, 01:02–01:25), trên Pixel 3 thật

> **Lượt này không mở cửa sổ game nào trên Mac.** Hình, chạm và video đều làm trên **Pixel 3 thật** (`89NX0C3U2`) qua
> `godot/tools/pixel3.sh`. Trên Mac tôi chỉ chạy `--headless` (`tools/mo_phong.gd`, 110 lượt bot).
>
> **Về câu hỏi "sao tao vẫn thấy chạy game trên máy Mac??"** Tôi kiểm `ps` trên Mac lúc 01:02 và 01:24. Cửa sổ game duy nhất trên Mac là
> **`/Users/november/Developer/mistmarch/build/Mistmarch.app`** (pid **70620**, mở 19/10 lúc 19:49). Đây là **dự án khác (Mistmarch)**, không phải
> Lạc Long Quân. Mọi tiến trình Godot khác đều `--headless`, không có cửa sổ:
> - pid 18791: `mo_phong.gd` của Lạc Long Quân, treo từ 19/10 21:40.
> - pid 30226: `GdUnitCmdTool.gd`, của một dự án khác, chạy lúc 01:24.
>
> Tôi không tắt Mistmarch, vì đó là app của dự án khác. Muốn hết thấy cửa sổ đó thì chủ dự án bấm Cmd+Q trong cửa sổ "Mistmarch (DEBUG)",
> hoặc chạy `kill 70620`. Tiến trình mồ côi 18791 cũng nên tắt (`kill 18791`).

Bản chơi: APK debug build lúc 00:27 (agent thiết bị Q build và cài). Lúc 01:03 tôi kiểm: sau giờ đó không file `.gd/.tscn/.png/.json/.wav` nào đổi,
nên máy chạy đúng mã hiện tại. Không cần build lại.
Người chơi: nguoi-choi-1, mê game hành động (đã chơi Archero, Soul Knight). Tôi không phải lập trình viên và không sửa code.
Giữ máy hai lần, gọi `tha` ngay sau mỗi lần:
- `giu nguoi-choi-1 15`: **01:04:10 → 01:13:47**.
- `giu nguoi-choi-1 6`: **01:20:27 → 01:22:31**.

Lúc nhận máy throttle 2 (vỏ 41,2 °C). Lúc trả máy throttle 4 (CPU 59,8 °C, vỏ 50,3 °C). Ở phút ~2:25 của lượt bot,
Android hiện thông báo **"Phone is getting warm"** đè lên game (ảnh 16, hàng 4).
Ảnh: `bao-cao/anh-2026-10-20-m1-choi-thu-nc1-lan4-p3/` (19 JPG). Script: `bao-cao/choi-thu/nc1_l4_*.sh` và `nc1_l4_*.txt`.

```
Đã tay: 8/10   Đọc được: 7/10   Công bằng khi chết: 6/10   Đẹp/cá tính: 8/10
Nhịp phòng: phòng 1 chạm tay sạch sau ~8 s; bot 14–16 s mỗi phòng; cả lượt bot giỏi 3:29 (×2 tốc)
Độ khó cảm nhận: phòng 1–3 vừa. Bức tường phòng 6 đã hết (bot de mất 14,3 máu, lượt 3: 29,8). Nay phòng 7–8 nặng nhất.
                 Thuồng Luồng vẫn là bức tường với tay tôi: 2 lần chết, trùm còn ~23% và ~20%
Lỗi chặn: 1 (Hóa Rồng đáp xong bị kẹt ở dải bờ hẹp sát trùm; cả 2 lần chết đều bắt đầu ngay sau lúc đáp)
Lỗi thường: 4   Lỗi nhỏ: 4
Kết luận: CHƯA ĐẠT (07 §9.7: "Công bằng" 6 < 7, còn 1 lỗi chặn). Hai lỗi chặn của lượt 3 (C1 thẻ bị chọn hộ, C2 phòng 11) ĐÃ HẾT.
          Đã tay và Đẹp lên 8.
```

## 1. Tôi đã chơi gì (tất cả trên Pixel 3)

Cách chạm như lượt 3: `adb shell input motionevent DOWN … MOVE … sleep … UP` (`nc1_l4_tay.sh`). Ngón được giữ thật khi chạy và nhấc thật khi muốn đánh.
Tôi vẫn gửi cả dãy lệnh trước rồi mới xem video. Vì vậy tôi **né theo nhịp, không né theo mắt**, và số máu mất cao hơn người có phản xạ.

| # | Cách chơi | Lệnh | Kết quả |
|---|---|---|---|
| A | **Tay, phòng 1, không bất tử**, seed 11 (giống lượt 3). Né trái/phải giữ ngón 0,5 s, đứng 1 s giữa hai lần né. Sau khi sạch phòng tôi **vẫn né tiếp ~25 s, ngón đặt ở (135, 420)**, đúng mép dưới thẻ 3. Lượt 3 chính cú này đã làm thẻ bị chọn hộ. Sau đó tôi chạm đúp ở (135, 420) | `nc1_l4_doan.sh a_p1 50 nc1_l4_a_phong1.txt --seed=11` | Sạch phòng sau **~8 s**, máu **100 → 92**. Màn Chọn kỹ năng hiện (Sóng Chậm / Bước Nhanh / Chim Lạc Lửa) và **đứng yên suốt ~30 s tôi kéo né trên vùng thẻ, không thẻ nào bị chọn** (ảnh 01, 02). Chạm đúp lên thẻ 3 thì nhận ngay. Đó là một cú gõ thật lên thẻ, nên đúng luật |
| B | **Tay, vò dầu** phòng 3, seed 5, bất tử. Chạy chéo lên trái 2,3 s tới vò, nhấc ngón, đứng tự đánh | `nc1_l4_doan.sh e_vo 30 nc1_l4_e_vo_dau.txt --seed=5 --phong=3 --bat-tu` | Vò bị bắn cháy, **ngọn lửa vẽ TRÊN người tôi** (vò không còn bị nhân vật che, ảnh 05). Có vòng son gạch chéo ~0,6 s, rồi nổ thành sao son + nghệ to, mảnh sành bay, số "13" trúng Ốc (ảnh 04) |
| C | **Tay, Miếu** phòng 5, seed 5, bất tử. Giữ ngón kéo lên 3,6 s rồi nhấc, chạm thẻ 2, kéo lên thêm 3 s | `nc1_l4_doan.sh b_mieu 32 nc1_l4_b_mieu.txt --seed=5 --phong=5 --bat-tu` | Tôi dừng ở mép dưới mặt trống đồng thì Miếu **chưa mở**, chữ "Lại gần để dâng hương" hiện. Kéo lên thêm thì mở: Hồi 40% máu ("Máu đã đầy — không hồi thêm") / Vảy Rồng Mẹ (ảnh 06). Đúng luật vòng 54 px, đọc được |
| D | **Tay, Thuồng Luồng, BẤT TỬ**, Long Khí 60, build Đá Tia / Sóng Chậm / Lửa Thiêu / Chí Mạng. Mỗi nhịp đứng 1,2 s, né ngang 0,4 s, chạm đúp | `nc1_l4_doan.sh c2_trum_bt 90 nc1_l4_c_trum_bat_tu.txt --seed=5 --phong=10 --bat-tu --long-khi=60 --ky-nang=…` | Mẩu giấy "Chạm đúp để Hóa Rồng" hiện. **Hóa Rồng ở giây ~31**, số rồng gộp thành mộc son to **8 → 16 → 24 → 30 → 45** (ảnh 08). **Hạ trùm ở giây ~80**: bông nổ, triện **TRỪ YÊU** đập xuống, thân chìm, mực loang. Sau ~2 s hiện bảng **"QUA PHÒNG 10" trên nền hồ Thuồng Luồng**: HUD "Phòng 10/10", máu 100/100 không đổi, Vỏ sò 25, 1:10 (ảnh 09) |
| E | **Tay, Thuồng Luồng, KHÔNG bất tử**, lần 1, giống lượt 3 (né ngang + dọc), Long Khí 50 | `nc1_l4_doan.sh c_trum 95 nc1_l4_c_trum.txt --seed=5 --phong=10 --long-khi=50 --ky-nang=…` | Máu 100 → 76 (giây ~25) → **8 (giây ~50, đứng ở bờ trái-trên sát trùm)** → 0. Lúc chết trùm còn **~23%** (ảnh 10, 11). *Video chỉ ghi được 16,5 s: `screenrecord` tự dừng, lỗi công cụ, không phải game. Chỉ còn 3 ảnh chụp* |
| F | **Tay, Thuồng Luồng, KHÔNG bất tử**, lần 2. Rút kinh nghiệm lần 1: **chỉ né ngang, ở bờ dưới** | `nc1_l4_doan.sh c3_trum 100 nc1_l4_c3_trum_ne_ngang.txt --seed=5 --phong=10 --long-khi=50 --ky-nang=…` | Ở bờ dưới: 100 → 92 → 84 → 76 → 68 → **40** → 32. Mất 28 máu trong ~2 s, vì đầu trùm trồi ngay mép hồ dưới, đè lên người tôi (ảnh 13). **Hóa Rồng ở giây ~40** (32 máu). Rồng hết thì **Long Quân được đặt ở dải bờ hẹp trái-trên**, giữa vách và hồ. Trùm trồi ngay cạnh và bắn vòng đạn chanh cách 1–2 ô: **32 → 24 → 16 → 0 trong ~8 s** (ảnh 14, 15). Trùm còn ~20% |
| G | **Bot `gioi --seed=13 --toc=2`, cả lượt**, quay 170 s | `nc1_l4_doan.sh d_bot_gioi 170 nc1_l4_cho.txt --tu-dong=gioi --seed=13 --toc=2` | Đi đủ phòng 1 → 10: neo, lưới, thuyền, ao, Miếu hồ lô, cầu đá + vò dầu, hang ngao, sứa, bãi cọc lưới, Thuồng Luồng. Hóa Rồng ở phòng 6, 8, 10. **"QUA PHÒNG 10", 3:29, 46 quái, Vỏ sò 172**, trên nền phòng trùm, máu 83/120 không đổi (ảnh 16, 17). Có thông báo "Phone is getting warm" của Android |
| H | Mô phỏng **headless** trên Mac: 30 lượt mỗi mức `de / trung_binh / gioi` (hồ sơ trống, `--dung-phong=11`, seed 101–130), cộng 20 lượt `de --luyen-trum` | `bash bao-cao/choi-thu/nc1_l4_mo_phong.sh <thư mục>` | §5 |

## 2. Chấm điểm

### Đã tay: 8/10 (lượt 3: 7)
- **Tốt, cảm nhận trên máy thật.**
  1. Giữ ngón là chạy ngay, nhấc là đứng bắn ngay.
  2. Long Quân và quái to ×1,6 nên đọc được dáng, hướng đánh, cú giật khi trúng (ảnh 03, 19).
  3. **Hóa Rồng có số gộp to**: mộc son 16 / 24 / 30 / 45, lớn gấp 2–3 lần số thường. Băng "HÓA RỒNG — quật Thuồng Luồng giữa sóng" + triện.
     Lần này tôi thấy rõ rồng mạnh hơn lao (ảnh 08). Lỗi T2 của lượt 3 đã hết.
  4. **Hạ trùm có khoảnh khắc**: bông nổ, triện TRỪ YÊU đập xuống, thân chìm, mực loang, rồi bảng Kết quả trên nền hồ (ảnh 09).
     Đây là phần thưởng tôi chờ từ lượt 2.
  5. Vò dầu nổ to, có mảnh sành và khói mực. Thấy "nổ cả hai phe" bằng mắt (ảnh 04).
  6. Màn chọn thẻ không còn cướp quyết định của tôi.
- **Chưa tới 10.**
  1. Rồng chỉ ~3 s mỗi lần hóa. Vừa thấy đã hết, và lần nào hết rồng cũng đẩy tôi vào chỗ nguy (lỗi chặn C1).
  2. Máy nóng lên throttle 4 và Android hiện "Phone is getting warm" sau ~2,5 phút chơi. Người chơi thật sẽ thấy thông báo này.
     Q đo được p99 khung 32,9 ms (`2026-10-19-m1-pixel3-lan4.md`). Mắt tôi không thấy giật rõ trong video, nhưng máy nóng thì sẽ tụt.
  3. Đòn thường vào trùm chỉ hiện số "2" / "8" nhỏ. Đánh trùm 60–80 s mà số nhỏ thì thấy "gãi ngứa".

### Đọc được: 7/10 (giữ như lượt 3)
- Đạn hồng/chanh nổi trên cát và nước, ở 100% lẫn 33% (ảnh 18). Vòng son gạch chéo (vò dầu, chỗ trùm trồi) đọc được ngay.
- Vò cháy nay vẽ trên nhân vật, ngọn lửa nhô quá đầu (ảnh 05). Lỗi T3 của lượt 3 đã hết.
- Màn Miếu: chữ "Lại gần để dâng hương" nằm đè lên chân/thân Long Quân. Chữ và nhân vật lẫn vào nhau (ảnh 06, trái).
- **Đầu Thuồng Luồng nay to gấp ~2 lần** (đẹp, xem §2 Đẹp), nhưng khi trồi ở mép hồ dưới thì đè kín người tôi (ảnh 13, hàng 2 khung 3–5).
  Lúc đó tôi không biết mình trúng đầu hay trúng đạn. Phải xem chậm mới biết là đạn chanh bắn ra từ thân.
- Thanh máu trùm đã thành giấy dó có mép xé và triện, đẹp hơn, nhưng ruột đỏ vẫn mảnh (~8 px màn, ảnh 11). Lúc né tôi không liếc kịp.

### Công bằng khi chết: 6/10 (giữ như lượt 3)
- Cái đã tốt hơn:
  - Thẻ không còn bị chọn hộ.
  - Bức tường phòng 6 đã hết: bot `de` qua phòng 10 **16,7%** (lượt 3: 3,3%).
- **Hai lần chết ở trùm thì cả hai đều bắt đầu ngay sau lúc rồng đáp** (lỗi chặn C1).
  - Hóa Rồng là nút "cứu nguy" của tôi. Tôi bấm khi còn 32 máu, rồng hết thì tôi bị đặt vào dải bờ hẹp trái-trên: vách đá bên trái, hồ bên phải,
    rộng ~3 ô. Thuồng Luồng trồi ngay cạnh và bắn vòng đạn chanh từ thân, chỉ cách 1–2 ô. Đạn bay tới người chưa tới 0,3 s.
  - Tôi biết vì sao chết: lẽ ra phải chạy xuống bờ dưới-trái rộng ngay khi đáp. Nhưng chỗ đáp là game chọn, không phải tôi.
    Vì vậy cảm giác là "bị phạt vì dùng chiêu cuối".
  - Lần 1 tôi né cả dọc nên trôi lên bờ trên. Lần 2 tôi chỉ né ngang, ở bờ dưới. Cả hai lần sau khi đáp tôi đều ở cùng chỗ trái-trên (ảnh 10 giữa, ảnh 14).
- Bảng "Hồi sinh?" vẫn hiện nút "30 Ngọc" mờ khi tôi có 0 Ngọc (ảnh 10 phải, ảnh 12). Lần 2 tôi không bấm gì và bảng đứng đó ~50 s.

### Đẹp / cá tính: 8/10 (lượt 3: 7)
- **Ở 100% (ảnh 03, 05, 19) đạt mockup**, có chỗ hơn:
  - Long Quân có mào lông, mặt khắc, áo chàm. Tôm Binh, Cua Đá, Ốc Mượn Hồn, Sứa, Ốc Con mỗi con một dáng.
  - Bông trúng son-nghệ giống hệt bông "142" của mockup. Vò dầu nổ thành sao son có mảnh sành.
  - Mỗi phòng có một điểm nhấn lớn riêng:
    - neo khắc gỗ, xương cá;
    - xác thuyền gãy đôi;
    - Miếu hồ lô có trống đồng;
    - cầu đá có hai vò;
    - ao ngao;
    - bãi cọc lưới chữ V.
- **Phòng trùm**: Thuồng Luồng nay là con cá-rồng đen khổng lồ, mào đỏ, răng trắng, vảy khắc, dài nửa hồ (ảnh 07, 12). Đã gần mockup "Ngư Tinh".
  Triện TRỪ YÊU và rồng xanh sừng vàng rất "ván in".
- **Ở 33% (ảnh 18) vẫn thưa hơn mockup.**
  - Mockup có đuốc lửa, lưới phơi, số đỏ to, nhiều đạn hồng, vùng nước tràn nửa màn.
  - Phòng thường trong game còn nhiều cát trống. Số sát thương thường nhỏ ("13"). Ít lửa.
  - Đã gần hơn lượt 3 nhiều. Nhân vật nay đã đúng cỡ mockup.
- Luật bản sắc ("in được bằng ván khắc gỗ"): mọi thứ tôi thấy đều qua luật này. Chỉ vòng joystick nét đứt và đạn tròn sáng phẳng là lạc,
  nhưng hai thứ này để đọc được nên tôi chấp nhận.

## 3. Lỗi chặn

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| C1 | **Hết Hóa Rồng ở phòng Thuồng Luồng, Long Quân bị đặt vào dải bờ hẹp trái-trên, sát hồ và sát trùm. Ngay sau đó trùm trồi cạnh và bắn vòng đạn chanh tầm 1–2 ô.** Hai lần tay không bất tử: lần 1 tôi đang 8 máu ở chỗ đó rồi chết. Lần 2 tôi 32 → 0 trong ~8 s sau khi đáp. Lần bất tử cũng đáp đúng chỗ ấy. Luật đáp hiện tại (`long_khi.gd::land_player`) là: "cách mép nước sâu và mảnh trùm ≥ 48 px (`dap_cach_trum`), lấy ô gần nhất". Rồng hết ở gần trùm, nên ô gần nhất thỏa 48 px là dải bờ hẹp kẹp giữa vách và hồ. `tranh_diem_dap` 2 s chỉ dời đòn **B (lan_troi)**, không chặn đòn **vòng đạn (boi_vong)** bắn từ thân. Thân lại vẽ to hơn hitbox nhiều (D báo: đầu vẽ r≈28 so với hb 9) | Ảnh 14 (hàng 1 khung 7–8: đáp; hàng 2: 32 → 24 → 16), ảnh 15 (5 khung/s: đạn chanh ra từ thân, cách người 1–2 ô), ảnh 10 giữa | **A** (`scripts/core/long_khi.gd` chọn chỗ đáp), **B** (`scripts/core/boss/thuong_luong.gd`, `data/trum/thuong_luong.json`: giữ boi_vong sau khi đáp), **C** (`data/nguoi_choi.json` `long_khi.dap_cach_trum`) | (1) Chọn chỗ đáp theo **độ thoáng lớn nhất**, ví dụ ≥ 96 px tới đầu trùm, ≥ 48 px tới nước, ưu tiên vùng bờ rộng (bờ dưới-trái của c1_trum). Đừng lấy "ô gần nhất đủ 48 px". (2) Sau khi đáp: 0,8–1,0 s bất tử có viền nghệ nhấp nháy, và trong `tranh_diem_dap` thì trùm **không bắn boi_vong** khi đầu trong 80 px quanh chỗ đáp. (3) Thêm kịch bản Q: `--phong=10 --long-khi=100 --seed=5`, chạm đúp, chờ hết rồng, `kiem` khoảng cách Long Quân tới đầu trùm ≥ 96 trong 1,5 s đầu. Đo lại `de --luyen-trum` (C) |

Đã hết so với lượt 3:
- **C1 lượt 3 (thẻ bị chọn hộ khi kéo né): HẾT.** Tôi kéo né ~25 s trên vùng thẻ, không thẻ nào bị chọn. Chạm đúp lên thẻ thì nhận ngay (ảnh 02).
- **C2 lượt 3 (hạ trùm xong nạp phòng 11 + hồi máu): HẾT.** Tay (ảnh 09) và bot (ảnh 16) đều dừng ở "Phòng 10/10", máu không đổi, nền là hồ trùm.
- T2 (số Hóa Rồng nhỏ, hạ trùm không có khoảnh khắc): HẾT. T3 (vò cháy bị nhân vật che): HẾT. T1 (bức tường phòng 4–6): phần lớn đã hết (§5).

## 4. Lỗi thường

| # | Lỗi | Dẫn chứng | Luồng | Đề xuất |
|---|---|---|---|---|
| T1 | **Đầu Thuồng Luồng trồi ở mép hồ dưới thì đè kín người chơi**. Bờ dưới của hồ hẹp, chỉ ~2–3 ô. Trong 2 s tôi mất 28 máu và không thấy rõ đòn nào (68 → 40) | Ảnh 13 (hàng 2 khung 3–5), ảnh 12 hàng 2 | **F** (`scripts/view/chain_view.gd`: in lại Long Quân trên trùm mọi lúc, không chỉ sau khi đáp), **G** (`data/phong/` c1_trum: bờ dưới rộng hơn 1–2 ô), **B** (hitbox đầu/đốt khớp hình hơn, như D đề xuất) | Long Quân luôn in lại đủ màu + viền nghệ khi chồng lên trùm. Lúc đạn vừa ra khỏi thân, vẽ chấm báo trắng 0,15 s. G nới bờ dưới để có chỗ né |
| T2 | **Máy nóng**: sau ~2,5 phút bot, Android hiện "Phone is getting warm" đè lên game. Lúc trả máy throttle 4, vỏ 50,3 °C. Q đo p99 32,9 ms, phòng 8 tụt 48–54 fps | Ảnh 16 (hàng 4 khung 4), `2026-10-19-m1-pixel3-lan4.md` §2 | **D / F** | Như Q đã giao: gom lô lớp giấy/đạn, nén VRAM ảnh HD, cắt các lớp thêm sau lượt 3 nếu tốn. Đo lại khi máy nguội |
| T3 | Đòn thường vào trùm chỉ hiện số nhỏ "2" / "8". Trận 60–80 s mà số nhỏ thì thấy "gãi ngứa", nhất là khi so với số rồng "45" | Ảnh 07, 13 | **F** (`scripts/view/` số nổi), **C** (nếu sát thương lên trùm thật sự thấp) | Gộp số đòn thường vào trùm mỗi 0,4 s thành một số (như đã làm cho rồng), cỡ ×1,2 |
| T4 | Ở 33% phòng thường vẫn thưa hơn mockup: nhiều cát trống, ít lửa/đuốc, số thường nhỏ | Ảnh 18 | **D** (`godot/assets/`), **G** (đặt đuốc, lưới, vật trang trí ở vùng trống) | Mỗi phòng ≥ 2 nguồn lửa/đuốc như mockup. Phủ thêm vật nền (lưới phơi, mảnh thuyền, rong) ở nửa dưới phòng, nơi cát còn trống nhất |

## 5. Số liệu bot headless (Mac, `--headless`, hồ sơ trống, seed 101–130)

| Mức | Qua phòng 10 | Phòng chết trung vị | Trùm: hạ | Hạ trùm trung vị | Máu mất ở trùm | Hóa Rồng / trận trùm |
|---|---|---|---|---|---|---|
| de (30) | **16,7%** (lượt 3: 3,3%) | 9 | 5/17 (29%) | 50,7 s | 30,6 | 1,3 |
| trung_binh (30) | **60%** (lượt 3: 50%) | 10 | 18/25 (72%) | 59,9 s | 21,6 | 1,9 |
| gioi (30) | 100% | — | 30/30 | 59,1 s | 0,9 | 2,1 |
| de `--luyen-trum` (20) | 80% (lượt 3: 80%) | — | 16/20 | 57,2 s | 69,2 | 2,1 |

- Máu mất theo phòng (`de`): p1 3,7 · p2 10,5 · p3 9,7 · p4 14,3 · **p6 14,3** (lượt 3: 29,8) · p7 19,8 · **p8 20,5** · p9 10,8 · p10 17,3.
  Độ khó nay tăng dần tới phòng 8. Cái nặng nhất nay là phòng 7–8 (Tinh Anh 20–45%), không còn là cú nhảy ở phòng 6.
- Chết theo sơ đồ (`de`): c1_04 17,4% · c1_06 11,5% · c1_02 10,5% · c1_09 10,5%. Lượt 3 c1_04 / 05 / 06 mỗi cái 26%.
- Vò dầu: `de` bị nổ trúng 4 lần / 30 lượt, `trung_binh` 3, `gioi` 0. Quái trúng vò 39–76 lượt mỗi mức. Vò đã là thứ người chơi phải để ý.
- Trùm vẫn chặn `de`: 17/30 lượt tới trùm, hạ 29%. Đòn chính là `thuong_luong:boi_vong` (50 lần trúng, 6 lần kết liễu).
  Cùng đòn tôi chết bằng tay (C1).
- Quái kẹt 0,07–0,53%. 0 `SCRIPT ERROR` trong 110 lượt. 30 lượt ≈ 31 s chạy thật (×163).

## 6. Lỗi nhỏ

| # | Lỗi | Luồng | Đề xuất |
|---|---|---|---|
| N1 | Bảng "Hồi sinh?" vẫn hiện khi có 0 Ngọc (nút "30 Ngọc" mờ + "Đang có 0 Ngọc — cần 30"). Còn từ lượt 2 | **F** | 0 Ngọc và không có quảng cáo thì vào thẳng màn Thua |
| N2 | Ruột thanh máu trùm vẫn mảnh (~8 px màn), dù khung đã là giấy dó đẹp | **F** | Ruột dày gấp đôi, vạch chia 25% |
| N3 | Miếu: chữ "Lại gần để dâng hương" đè lên chân và thân Long Quân | **F** (`world_view.gd::_draw_shrine_hint`) | Đặt chữ dưới chân thêm ~14 px, hoặc trên mép dưới mặt trống |
| N4 | Bảng Kết quả đếm Vỏ sò 10 → 18 → 25 trong khi HUD mờ phía sau đã ghi 25 (ảnh 09 hàng 2). Còn từ lượt 3 | **F** | Ẩn số HUD khi bảng hiện |

Ghi chú công cụ, không phải lỗi game: `screenrecord` của lần E tự dừng ở 16,5 s (lệnh `quay 95`). Các lần khác ghi đủ.

## 7. So với mockup (ảnh 18 ở 33%, ảnh 19 ở 100%; thứ tự ảnh 18: mockup trận, game phòng 8, mockup trùm, game Thuồng Luồng + Hóa Rồng)

| Tiêu chí | Mockup | Game (Pixel 3 thật) | Nhận xét |
|---|---|---|---|
| Nhân vật, quái ở 100% | Nét gạch, viền mực, mắt khắc, bông trúng son-nghệ | Như mockup, cùng cỡ (ảnh 19) | **Đạt** |
| Phòng thường ở 33% | Biển, bờ, lửa, lưới, thuyền, dày cảnh, số to | Mỗi phòng một điểm nhấn lớn, nhân vật đúng cỡ; còn cát trống, ít lửa, số nhỏ | **Gần đạt** (gần hơn lượt 3) |
| Phòng trùm ở 33% | Đầu trùm khổng lồ, sóng, mây, lò | Cá-rồng đen khổng lồ mào đỏ, dài nửa hồ, bọt trồi | **Đạt** (lượt 3: gần đạt) |
| Hóa Rồng | Rồng nửa màn, mây, chữ HÓA RỒNG, số 450 | Rồng xanh sừng vàng, mây cuộn, băng chữ + triện, số mộc son gộp 45 | **Đạt** (lượt 3: gần đạt) |
| Hạ trùm | (không có mockup) | Bông nổ, triện TRỪ YÊU, thân chìm, Kết quả trên nền hồ | **Tốt** |
| Báo trước, đạn, vò dầu | Vạch son gạch chéo, đĩa hồng/chanh | Như mockup, vò nổ sao son có mảnh sành | **Đạt** |
| Thẻ, Miếu, Kết quả | Khung gỗ, triện, bậc | Như mockup | **Đạt** |

## 8. Ảnh dẫn chứng (`bao-cao/anh-2026-10-20-m1-choi-thu-nc1-lan4-p3/`, tất cả từ Pixel 3)

| File | Nội dung |
|---|---|
| `01_tay_p1_tong_quan_1s.jpg` | Phòng 1 chạm tay, 1 khung/s: 100 → 92, sạch phòng ~8 s, màn thẻ đứng yên ~30 s dù tôi kéo né trên vùng thẻ |
| `02_tay_p1_ne_tren_the_khong_bi_chon_roi_cham_dup_chon.jpg` | Thẻ còn nguyên sau các cú né; chạm đúp lên thẻ 3 thì nhận; đi lên phòng |
| `03_tay_p1_100pct.jpg` | Phòng 1 ở 100%: neo, xương cá, vò, bãi triều; màn Chọn kỹ năng |
| `04_tay_vo_dau_bao_truoc_roi_no.jpg` | Vò dầu: vòng son gạch chéo quanh tôi → nổ sao son, mảnh sành |
| `05_tay_vo_dau_chay_ve_tren_nguoi_100pct.jpg` | Vò cháy vẽ trên Long Quân (lửa nhô quá đầu); khung nổ ở 100% |
| `06_tay_mieu_goi_y_va_man_mieu.jpg` | Miếu: đứng mép dưới trống thì có chữ gợi ý (đè lên người); vào gần thì màn Miếu mở |
| `07_tay_trum_bat_tu_tong_quan_2s.jpg` | Thuồng Luồng bất tử, 2 s/khung: Hóa Rồng, hạ trùm, QUA PHÒNG 10 |
| `08_tay_hoa_rong_so_gop_2khung_s.jpg` | Hóa Rồng 2 khung/s: băng chữ + triện, số mộc son 8 → 16 → 24 → 30 → 45 |
| `09_tay_ha_trum_tru_yeu_ket_qua_4khung_s.jpg` | Hạ trùm 4 khung/s: bông nổ → triện TRỪ YÊU → Kết quả trên nền hồ, Phòng 10/10, máu không đổi |
| `10_tay_trum_lan1_76_8_chet.jpg` | Lần 1 không bất tử: 76/100 → 8/100 ở bờ trái-trên sát trùm → Hồi sinh? (0 Ngọc) |
| `11_tay_trum_lan1_thanh_mau_trum.jpg` | Thanh máu trùm ở ba thời điểm: ~70% → ~37% → ~23% lúc tôi chết |
| `12_tay_trum_lan2_tong_quan_2s.jpg` | Lần 2 không bất tử, 2 s/khung: 100 → 0 trong ~30 s đánh; bảng Hồi sinh đứng ~50 s |
| `13_tay_trum_lan2_bo_duoi_dau_trum_de_nguoi.jpg` | Bờ dưới: đầu trùm trồi đè kín Long Quân, 92 → 84 (T1) |
| `14_tay_trum_lan2_hoa_rong_dap_goc_trai_tren.jpg` | Hóa Rồng ở 32 máu → đáp ở dải bờ hẹp trái-trên → 24 → 16 (C1) |
| `15_tay_trum_lan2_dan_vong_sat_nguoi_5khung_s.jpg` | 5 khung/s: trùm trồi cạnh chỗ đáp, đạn chanh ra từ thân cách 1–2 ô, 32 → 24 (C1) |
| `16_bot_gioi_ca_luot_4s.jpg` | Bot `gioi` cả lượt, 4 s/khung: 10 phòng, QUA PHÒNG 10 lúc 3:29; thông báo "Phone is getting warm" (T2) |
| `17_bot_gioi_phong7_9_1s.jpg` | Phòng 7–9 1 khung/s: hang ngao, sứa + cua, Hóa Rồng "cuộn sóng Biển Đông", bãi cọc lưới |
| `18_so_mockup_33pct.jpg` | Mockup trận / game phòng 8 / mockup trùm / game Thuồng Luồng + rồng, ở 33% |
| `19_so_mockup_100pct.jpg` | Mockup trận / game phòng 9, cắt ở 100% |
