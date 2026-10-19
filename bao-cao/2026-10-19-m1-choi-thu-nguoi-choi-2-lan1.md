# Chơi thử M1: người chơi 2, lượt 1 (19/10/2026, bản làm lại 18:40)

> **Bản này thay bản 14:57.** Bản 14:57 chơi bằng cửa sổ Godot trên Mac (`--always-on-top`, `--write-movie`). Chủ dự án phàn nàn
> "sao tao vẫn thấy chạy game trên máy mac??", nên lượt làm lại này **không mở cửa sổ Godot nào trên Mac**. Trên Mac tôi chỉ chạy `--headless`,
> còn chơi có hình thì làm trên Pixel 3 (`tools/pixel3.sh`). Kết quả cũ chỉ còn để đối chiếu (§6).

Bản: `worktree-lac-long-quan` @ `8ec5b88` cộng các thay đổi chưa commit. APK debug build lúc 17:19, đã cài lên máy lúc 17:46.
Máy: Pixel 3 (Android 12, 1080 × 2160). Trên Mac chỉ chạy `--headless`.
Người chấm: **người chơi 2**. Tôi mới chơi game mobile, không phải lập trình viên, không sửa code.
Ảnh và log dẫn chứng: `bao-cao/anh-2026-10-19-m1-choi-thu-nc2-lan1-p3/`. Kịch bản: `bao-cao/choi-thu/nc2_l1_*.txt`. Lượt này có thêm `nc2_l1_vo_dau.txt`.

```
Đã tay: 6/10 (tạm)    Đọc được: 6/10    Công bằng khi chết: 5,5/10    Đẹp / cá tính: 6,5/10
Nhịp phòng: bot sạch phòng trung vị 12–14 s (02 §13 muốn 25–45 s); phòng 1 chỉ 9,2 s
Độ khó cảm nhận: phòng 1 nay dễ (người mới 0 máu mất); phòng 3 người mới đứng bắn mất 56/100 trong 13 s; Thuồng Luồng: người mới chết ở ~25 s ngay sau Hóa Rồng
Lỗi chặn: 3 (§4)   Lỗi thường: 6   Lỗi nhỏ: 4
Đạt phiếu 07 §9.7? KHÔNG (ba mục < 7, có lỗi chặn)
```

`run_tests.gd` (headless) lúc bắt đầu: **354 test, 28.509 kiểm tra, 0 lỗi** (71,1 s).

## 1. Lượt này bị cắt ngắn: Pixel 3 mất kết nối

- 17:46 tôi giữ máy (`giu nguoi-choi-2`) và cài APK 17:19 (`Success`). Trước đó máy do `gdmt` giữ từ 17:13.
- Khoảng 17:50, lần `chay` đầu tiên (kịch bản phòng 1–2, quay song song) mở được app, rồi **máy biến mất khỏi `adb devices`**.
  `ioreg -p IOUSB` và `system_profiler SPUSBHostDataType` không còn thấy thiết bị USB nào, tức là cáp bị rút hoặc máy hết pin hay tắt.
  Tôi chờ tới 18:33, máy vẫn không quay lại. Không có ảnh hay video nào từ lần chạy đó.
- Tôi **không** chuyển sang chạy có cửa sổ trên Mac, kể cả emulator, vì chủ dự án cấm. Phần lượt này còn làm được:
  1. Chạy 4 kịch bản chạm của tôi **headless** trên Mac, bỏ lệnh `anh` vì `anh` treo ở chế độ headless: lấy số máu, vị trí, trạng thái, vò dầu.
  2. Chạy bot 3 mức × 30 lượt bằng `mo_phong.gd` headless: tỉ lệ qua phòng, đòn kết liễu, vò dầu.
  3. Chấm hình bằng **ảnh Pixel 3 thật của agent tích hợp** (17:10, APK 16:54, cùng mã với APK tôi cài) đặt cạnh mockup.
     Đây là ảnh của người khác, nên điểm "Đẹp" và "Đã tay" là **điểm tạm**. Lượt 2 phải chơi lại trên máy.

## 2. Đã chơi gì

| # | Cách chơi | Cờ | Kết quả (headless, `kiem`) |
|---|---|---|---|
| 1 | `nc2_l1_phong1.txt`: người mới đứng bắn, lắc trái phải, chọn thẻ giữa, đi ra cửa | `--seed=21` | Phòng 1 chỉ có **3** quái, máu 100 → **100**, sạch phòng ở ~12 s, thẻ giữa `hoa_chim_lac`. Đi ra cửa thì kẹt: tôi giữ chéo lên trái từ (134,213) nên đi vòng sang trái mỏ neo (khối 3 × 3 chắn ngay dưới cửa) rồi dừng ở góc. Đây là do tôi đi sai đường, không phải lỗi game. Người mới thì không biết phải vòng sang phải (§3, lỗi nhỏ 1) |
| 2 | `nc2_l1_vo_dau.txt` (mới): phòng 3 "Thuyền Bị Nuốt", đi lên trái về phía vò, đứng bắn, lắc, lên giữa | `--seed=5 --phong=3` | Vò (3,13) **cháy ở ~6,5 s** (`3,13:chay`) rồi nổ. Số quái 5 → 1, máu 100 → 76 → **44** trong 13 s. Vò (11,6) còn nguyên tới hết phòng |
| 3 | `nc2_l1_mieu.txt`: phòng 5, đi thẳng lên bàn thờ, chọn Thần khí, vòng trái lên cửa | `--seed=8 --phong=5` | Lần này dừng ở (136,143) là kích hoạt Miếu (lỗi "đứng sát mà không kích hoạt" ở bản 14:57 không gặp lại). Sang phòng 6 bình thường |
| 4 | `nc2_l1_thuong_luong_b.txt`: người mới đứng bắn, lắc, chạm đúp liên tục | `--seed=5 --phong=10 --long-khi=60` | Máu 100 → 60 → 50 → 40, Long Khí đầy, **`dragon`** ở ~16 s. Ngay sau rồng máu 40 → **20**, rồi **0** ở ~25 s (`dead`) → Hồi sinh → Thôi → Kết quả. **Giống hệt chuỗi chết ở bản 14:57** (§4.1) |
| 5 | Bot `de` / `trung_binh` / `gioi`, mỗi mức 30 lượt, hồ sơ trống | `mo_phong --seed=101 --dung-phong=11` | Qua phòng 10: **13,3% / 53,3% / 100%**. Thuồng Luồng bị hạ 27% / 76% / 100% số trận (log `mp_*.log`) |
| 6 | (dự định, không làm được) Chạm tay thật qua `adb`, quay `screenrecord` phòng 1 → 10 | | Máy mất kết nối (§1) |

## 3. Chấm điểm (phiếu 07 §9.7 + đẹp/cá tính)

### Đã tay: 6/10 (tạm, chưa tự chạm trên máy)
- Có: số sát thương nổi, nổ khi hạ quái (ảnh tích hợp phòng 4 và 8), "Né!". Bot đếm được 15–18 lần "Né!" mỗi lượt.
  Hóa Rồng có nổ nhũ khi hết (`hoa_rong_het_no_nhu.png` của tích hợp).
- Chưa tới 7, vì cao trào yếu:
  - **Hóa Rồng là một con "cá" vàng chàm cao chừng 2,5 ô**, nằm dưới cạnh hồ. Mockup có rồng cuộn chữ S chiếm khoảng ⅓ màn (`so_sanh_mockup_trum_vs_hoa_rong_33pt.png`).
  - Số sát thương thường xuyên chồng lên nhau ("15" đè "15" ngay trên đầu rồng). Chí mạng chưa có ô triện đỏ như số "142" và "450" của mockup.
- Chưa tự cảm được độ trễ chạm và chuyển chạy–bắn trên Pixel 3. Lượt 2 phải đo phần này.

### Đọc được: 6/10
- Tốt: đạn hồng và chanh có vành mực, nổi trên cát lẫn trên nước chàm. Vạch đỏ báo trước (vòng phục kích, dải húc) rõ ở cảnh thường.
  Phòng hang `c1_05` tối nhưng đạn vẫn thấy rõ (`so_sanh_mockup_tran_vs_phong_7_4_8_nho.png`, ô 4).
- Chưa đạt:
  1. **Thuồng Luồng ở ảnh nhỏ chỉ là một dải đen có khía chạy dọc mép hồ.** Không thấy đầu, không có hàm đỏ hay mắt khắc chừa trắng như Ngư Tinh trong mockup.
     Thử luật 06 §0.1 câu 2 (tô đen toàn bộ có còn nhận ra không) thì **không đạt**.
  2. Quái và Long Quân chỉ cao khoảng 1–1,5 ô. Ở khung nhỏ, Tôm Binh, Cua và Ốc chỉ còn là chấm đỏ cam. Trong mockup, nhân vật to gấp khoảng 1,5–2 lần so với khung.
  3. Trên Pixel 3, dưới hàng đá đáy còn một **dải cát khoảng 90 px logic** trông như đi được (thấy ở mọi phòng trong ảnh bot của tích hợp).
  4. Số sát thương chồng nhau (như trên).

### Công bằng khi chết: 5,5/10
- Tốt: màn Kết quả ghi nguyên nhân và có mẹo (bản 14:57, `anh-2026-10-19-m1-choi-thu-nc2-lan1/nc2_tlb_ket_qua.png`).
- Chưa đạt:
  1. **Chuỗi chết sau Hóa Rồng ở Thuồng Luồng vẫn còn** (§4.1). Cùng seed và cờ, người mới chết ở ~25 s, 9 s sau khi hết rồng: 40 → 20 → 0.
  2. **Đòn kết liễu phần lớn là chạm thân**, tức là kiểu chết người mới khó hiểu nhất. Bot `de`: `cua_da:cham` 7, `thuong_luong:boi_vong` 6, `thuong_luong:lan_troi` 5, `ca_kiem:cham` 3.
     Bot `trung_binh`: `ca_kiem:cham` 4, `cua_da:cham` 4. Ít khi là đạn.
  3. **Luật "vò dầu nổ cả hai phe" gần như không bao giờ xảy ra với người chơi.** Qua 90 lượt bot có 214 lần nổ, **0 lần trúng người chơi**,
     và chỉ 22 lần là do đạn quái làm vỡ. Người mới sẽ không học được rằng vò cũng nguy hiểm cho mình. Đây không phải chỗ bất công,
     nhưng là một cơ chế ghi trong thiết kế mà người chơi không cảm thấy.
  4. Phòng 3 (lần đầu gặp vò dầu): người mới đứng bắn mất 56 máu trong 13 s. Bot `de` mất trung bình 26,8 máu ở phòng 3, đau nhất trong các phòng thường.

### Đẹp / cá tính: 6,5/10 (tạm, ảnh của tích hợp)
So với bản 14:57, **phòng nay có hình dạng thật**: biển lấn mép, vách lượn, xác thuyền bị cắn đôi (phòng 4), cầu đá qua lạch (phòng 7),
hang có ánh sáng rọi và nhũ đá (phòng 8), Miếu hình bầu với lối lát đá, phễu cọc đáy (phòng 9). Chất mực, dao khắc và giấy đúng hướng, không có bloom.
Ảnh: `so_sanh_mockup_tran_vs_phong_7_4_8_nho.png` (trái là mockup, rồi phòng 7, 4, 8).
Vẫn **chưa bằng mockup ở ảnh nhỏ**:
- Khung trận thưa và xa hơn mockup. Nhân vật nhỏ, cát trống nhiều. Mockup có bờ sóng chéo, lưới phơi có phao, lửa trại, lá dừa lấn vào, đồ vật dày.
- **Hai "khoảnh khắc store" vẫn nhạt**: hồ Thuồng Luồng là hình chữ nhật bo góc giữa sân cát, Thuồng Luồng là dải mảnh, rồng nhỏ.
  Đây đúng là chỗ chủ dự án từng chê "nhạt, thiếu chi tiết".
- Thẻ kỹ năng (`the_bieu_tuong.png` của tích hợp) gần mockup: biểu tượng HD, nhãn bậc, bánh xe Ngũ hành. Đạt.

## 4. Lỗi chặn

### 4.1. Hóa Rồng xong bị phục kích, không né kịp (công bằng). Còn từ bản 14:57
Headless `nc2_l1_thuong_luong_b.txt --seed=5 --phong=10 --long-khi=60`: dòng 55 máu 40 → dòng 59 `dragon` → dòng 71 máu **20** → dòng 88 máu **0**, `dead`.
Bản 14:57 có hình của đúng chuỗi này: vòng đỏ hiện lúc người chơi còn là rồng, nổ nhũ che vòng, Long Quân hiện lại trong vòng rồi bị thân trồi và vòng đạn
cùng trúng (`anh-2026-10-19-m1-choi-thu-nc2-lan1/tl2_sau_rong.png`).
- *Luồng B* (`scripts/core/boss/`): không chọn người chơi làm đích phục kích khi đang `dragon`. Bắt đầu đếm vòng đỏ ≥ 0,6 s sau khi hết rồng.
- *Luồng A* (`scripts/core/`): bất tử 0,4–0,5 s sau khi hết rồng, ghi rõ vào 02 §2.3.
- *Luồng F* (`scripts/view/`): vạch báo trước vẽ **trên** lớp nổ nhũ.

### 4.2. Hóa Rồng và Thuồng Luồng chưa đạt mockup ở 33% (luật 06 §0: "ít nhất bằng mockup")
`so_sanh_mockup_trum_vs_hoa_rong_33pt.png`.
- *Luồng D* (`godot/assets/`, `tools/sinh_hinh/`): rồng cao ≥ 6 ô, cuộn chữ S, có bờm nghệ và nhũ vàng (≤ 5% màn). Thuồng Luồng có **đầu** rõ
  (mắt khắc chừa trắng, hàm đỏ son), thân dày ≥ 1,5 ô, đoạn thân trồi khỏi nước có bọt sóng Đông Sơn.
- *Luồng G* (`data/phong/c1_phu.json`): hồ có bờ đá lượn, không phải hình chữ nhật. *D2* nướng bờ hồ bằng đá mực.
- *Luồng F* (`scripts/view/`): khung Hóa Rồng có cao trào, ví dụ màn tối 30% trong 0,1 s như 02 §12 cộng chữ triện "HÓA RỒNG".

### 4.3. Không có máy để chơi có hình (chặn kiểm thử, không chặn người chơi)
Pixel 3 `89NX0C3U2` mất khỏi USB từ khoảng 17:50 (§1). Mọi luồng chơi thử và đo hiệu năng đều đứng.
- *Chủ dự án / trưởng nhóm*: cắm lại cáp, kiểm tra pin. Có thể cần bấm "Cho phép gỡ lỗi USB" lại trên máy.
- *Luồng Q / M* (`tools/pixel3.sh`): `can_may` nên phân biệt "máy rút cáp" với "có người giữ", và `doi` nên thoát sớm khi `adb` mất máy thay vì treo.

## 5. Lỗi thường và lỗi nhỏ

### Lỗi thường
1. **Đòn kết liễu chủ yếu là chạm thân** (Cua Đá, Cá Kiếm, Thuồng Luồng bơi vòng). *Luồng B*: chạm thân cần báo trước rõ hơn
   (Cua giơ càng, Cá Kiếm đã có dải đỏ khi húc nhưng `ca_kiem:cham` vẫn nhiều). *Luồng F*: mẹo Kết quả cho từng đòn chạm.
2. **Vò dầu không bao giờ trúng người chơi** (0/214 lần nổ trong 90 lượt bot). *Luồng B*: quái thỉnh thoảng bắn vỡ vò khi người chơi đứng gần.
   *Luồng C*: kiểm bằng `mo_phong` (hiện chỉ đếm "nổ trúng người chơi").
3. **Phòng 3 đau với người mới** (−56 trong 13 s khi đứng bắn; bot `de` −26,8 TB, gấp đôi phòng 2 và 4). *Luồng G* (`c1_03`: 6 quái, 2 cụm điểm hiện sát vò), *luồng C* (ngân sách phòng dạy vò dầu).
4. **Nhịp phòng ngắn**: trung vị 12–14 s, so với 25–45 s của 02 §13. Phòng 1 chỉ 9,2 s, bị `mo_phong` đánh dấu "lệch quá 30%". *Luồng C / G*.
5. **Kỹ năng lệch ±15 điểm %** (02 §13) ở bot `trung_binh`: `hoa_chim_lac` +30, `kim_da_tia` +26,7, `kim_lien_xa` +25,2, `tr_toc_danh` −17. Mẫu 30 lượt còn nhỏ. *Luồng C*.
6. **Số sát thương chồng nhau** ("15" đè "15"). *Luồng F*: lệch ngang hoặc gộp số khi cùng mục tiêu trong 0,1 s. Chí mạng dùng ô triện đỏ như mockup.

### Lỗi nhỏ
1. Phòng 1: mỏ neo 3 × 3 chắn ngay dưới cửa, nên người mới giữ hướng lên sẽ đâm vào nó, và nếu giữ chéo trái thì trôi vào góc. Nên có lối dẫn bằng vệt
   (dấu chân hay đá lát) vòng sang phải. *Luồng G / D2*.
2. Dải cát khoảng 90 px dưới hàng đá đáy trên Pixel 3 (màn 270 × 540) trông như đi được. *D2 / F*: phủ mực hoặc làm tối vùng ngoài phòng.
3. Lệnh `anh` treo vô hạn khi chạy kịch bản `--headless`, nên phải tự bỏ dòng `anh` mới chạy được. *Luồng F* (`main.gd`): dưới headless thì bỏ qua
   `anh` và in cảnh báo. *Luồng Q*: ghi vào `tests/kich_ban/README.md`.
4. Kết quả cũ (bản 14:57) chưa xác nhận lại trên máy: thanh đỏ lơ lửng trên đầu Long Quân, nền màn chọn thẻ chưa tối như mockup,
   Miếu không có khói hương khi dâng, `--tu-dong` không tự thoát sau Kết quả. *Luồng F / D*. Lượt 2 phải kiểm lại.

## 6. Đối chiếu với bản 14:57 (cửa sổ Mac, đã bỏ)
| Mục 14:57 | Bây giờ |
|---|---|
| Phòng 1 người mới −32 máu (5 Tôm Binh) | **Đã sửa**: 3 quái, −0 (G đổi `gioi_han`) |
| Miếu: đứng sát bàn thờ không kích hoạt | Không gặp lại với seed 8 |
| Phòng là hộp chữ nhật, lưới ô caro | **Đã cải thiện nhiều** (G bỏ "hộp cát", ảnh tích hợp 17:10) |
| Hóa Rồng xong bị phục kích chết | **Còn** (§4.1) |
| Rồng và Thuồng Luồng nhỏ, mảnh | **Còn** (§4.2) |
| Kịch bản không tất định do `anh` giữ World | Chưa kiểm lại (lượt này không chạy `anh`) |

## 7. Lượt 2 cần làm (khi Pixel 3 cắm lại)
`tools/pixel3.sh giu nguoi-choi-2 45` →
`chay --kich-ban=<nc2_l1_*.txt> ...` song song với `quay 120 x.mp4` →
chạm tay `vuot` / `cham` / `cham_dup` cả lượt `--seed=21` không bất tử, phòng 1 → 10 →
cắt khung bằng `ffmpeg` →
so 100% và 33% với `mockup_tran.png` và `mockup_trum.png` →
`tha nguoi-choi-2`.
Phải đo thêm: độ trễ chạm, nước nông làm chậm, bãi triều, lưới, Tinh Anh, Lao Đồng nâng cấp. Nhớ tăng âm lượng media của máy (đang 0) trước khi chấm âm.
