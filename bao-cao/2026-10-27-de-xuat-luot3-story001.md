# Đề xuất lượt 3 — story 001 "Lõi chơi một ngón" (27/10/2026)

Người viết: game-designer (agent). Chủ game đã giao quyết định thiết kế cho agent, nên mỗi mục dưới đây là **quyết định**, không phải câu hỏi.
Không sửa file nào khác ngoài file này.

Đọc: `bao-cao/2026-10-27-choi-thu-story001-a.md`, `-b.md`, `-a2.md`, `-b2.md`; `production/qa/evidence/story-001-loi-choi-mot-ngon-evidence.md`
(mục "Việc cho lượt 3"); `docs/07-ky-thuat.md` §9.7; `docs/01-tong-quan.md` §2 (trụ cột, theo thứ tự ưu tiên); `docs/02-loi-choi.md` §1.2, §2.2–2.3, §3,
§4.1, §4.3, §5, §8, §11.1, §12, §13; `assets/data/nguoi_choi.json`, `ngan_sach.json`, `trum/thuong_luong.json`, `quai.json`, `phong/c1_01.json`,
`phong/c1_02.json`, khóa `toi` của mọi `phong/c1_*.json`.

Điểm hiện tại: **A 6 / 7 / 6**, **B 6 / 8 / 7** (đã tay / đọc được / công bằng). Cần cả ba ≥ 7 ở cả hai người.
Việc chính của lượt 3: **đã tay** (cả hai) và **công bằng** của A.

---

## 1. Chẩn đoán: vì sao "đã tay" đứng ở 6

Mức 7 của phiếu 07 §9.7 có **ba điều kiện cụ thể**: (1) mọi phản hồi 02 §12 có mặt và khớp nhịp; (2) né sát có "Né!"; (3) chuyển chạy–bắn
không vướng. Mức 10 thêm: "Hóa Rồng và hạ trùm có cao trào rõ". Đối chiếu với lời hai người chơi:

| Lời người chơi | Điều kiện phiếu bị hụt | Nguyên nhân gốc (theo dữ liệu) |
|---|---|---|
| "Hết rồng thì cao trào tắt, chỉ là người hiện ra đứng tự bắn" (B lượt 1 + 2); "không có cú đáp" (B lượt 1) | Hướng 10, nhưng làm cả hai người không cho 7 | Sóng kết thúc rồng có trong thiết kế (02 §3: bán kính 40, 300% ATK), nhưng **luật chỗ đáp đẩy Long Quân cách mọi quái ≥ 40 px** (`long_khi.dap_cach_quai` 40) và cách mọi mảnh trùm ≥ 48 px (`dap_cach_trum`). Sóng 40 px (`song_ban_kinh`) gần như **không bao giờ chạm được gì** nếu nó nổ ở chỗ đáp, và nếu nổ ở đầu rồng thì nổ xa chỗ người chơi đang nhìn. Lại không có dòng nào ở 02 §12 cho lúc **kết thúc** Hóa Rồng: §12 chỉ tả lúc bắt đầu (màn tối 30%, tiếng gầm). Kết quả là cú kết bị "tắt ngúm". |
| "Cả buổi không thấy chữ 'Né!' lần nào" (A lượt 1 + 2, B lượt 2) | Điều kiện (2), **hụt thẳng** | Có ba khả năng, chưa biết là cái nào: (a) chữ "Né!" vẫn là "chữ nhỏ" (02 §4.3) trong khi số sát thương đã được làm to ở lượt 2, nên trên ảnh ghép thu nhỏ không đọc được; (b) cửa sổ né sát quá hẹp: đạn phải đi qua ở khoảng cách 8–14 px (`hb_dan` 4 + `r_đạn` 4 + `dem_ne` 6), bot né rộng hơn thế, người đứng yên thì trúng; (c) sự kiện không bắn ra. Phải **đo** trước khi chỉnh số. |
| "Phòng 1 tự sạch trong ≤ 9 s khi mình chưa chạm gì, nên thấy game tự chơi" (A lượt 1 + 2) | Không phải điều kiện của phiếu, nhưng kéo cảm nhận xuống | Phòng 1: 3 Tôm Binh (`c1_01.gioi_han.tom_binh` 3) × 30 máu × 0,8 (lượt đầu) = 72 máu; người chơi 10 ATK × 1,2 đòn/s = 12 DPS → 6 s, cộng 0,6 s hiện quái và đi đạn là ≈ 9 s. Đúng như thiết kế: **đứng yên là đánh** (02 §2.2) và trụ cột 1 "đã tay trong 3 giây đầu". Cái thiếu là người chơi không biết *mình* đã làm gì: không có một dòng nào nói "thả tay là đánh". |
| "Trận trùm phụ dài và lặp: bot giỏi ~85 s chưa hạ" (B lượt 1 + 2) | Hướng 10 ("hạ trùm có cao trào"), và cảm giác nhịp | Có **hai** nguyên nhân. (1) **Lỗi cách thử:** cả hai người vào thẳng phòng trùm bằng `--phong=10`, nên Long Quân **không có kỹ năng nào** (12 DPS thô) trong khi bảng 02 §11.1 tính máu trùm cho phòng 10 với 8 lần chọn thẻ (35 DPS thô / 21 hiệu dụng). Với 12 DPS thô × 0,6 thì 960 máu (1.200 × 0,8) cần ≈ 130 s. Con số 85 s "chưa hạ" là hợp lý cho một Long Quân tay trắng, không phản ánh trận thật. (2) **Lỗi thiết kế thật, nhỏ hơn:** 20 s đầu chỉ có đòn A (`mo_dau.giay` 20, `chu_ky` ["A"]); trung vị của bot `trung_binh` là 71,8 s (ghi chú `thuong_luong.json`), sát trần 75 s của khoảng 45–75 s, xa mốc giữa 60 s. |
| "Đòn thường nhạt" (A lượt 1) | Điều kiện (1) | Phần lớn là do số bé, đã sửa ở lượt 2 (A2: "hết lời phàn nàn"). Phần còn lại: khựng hình, chớp trắng, đẩy lùi 3 px **không thấy được trên ảnh tĩnh**, nên người chơi không thể tích "có mặt và khớp nhịp". Không ai chứng minh được điều kiện (1) đã đủ. |
| "Âm thanh không chấm được (adb quay không có tiếng)" (A) | Điều kiện (1): một nửa §12 là tiếng (chiêng, gầm, "xẹt", trống đồng) | Hạn chế của công cụ, không phải của game. Nhưng nếu không có bằng chứng, người chấm sẽ tiếp tục giữ 6. |

**Kết luận chẩn đoán.** "Đã tay" 6 không phải vì cảm giác đánh tệ. Là vì **ba điều kiện của mức 7 chưa chứng minh được** (Né! chưa từng thấy,
§12 không thấy / không nghe được, chưa ai chơi tay đủ để chấm chạy–bắn), cộng thêm **hai khoảnh khắc cao trào bị xì hơi** (kết thúc Hóa Rồng,
trận trùm phụ kéo dài). Lượt 3 phải sửa cả hai: làm cho cao trào nổ thật, và làm cho người chấm *thấy được* bằng chứng.

---

## 2. Sáu thay đổi, xếp theo tác động dự kiến lên điểm

Quy ước rủi ro: **dải bot** = bot `trung_binh` qua phòng 10 trong 45–65%; **hoàn hảo** = bot `hoan_hao` không chết ở Thuồng Luồng (Thường và
Ác Mộng, 20 seed); **phát lại** = mọi đổi số / AI làm lệch bản ghi `tests/phat_lai/`, phải ghi lại bằng `tools/phat_lai.gd -- --ghi-lai` trong
cùng commit.

### T1. "Cú Đáp Rồng": sóng kết thúc nổ ở chỗ đáp, to hơn, có phản hồi riêng

| File / khóa | Trước → Sau |
|---|---|
| `assets/data/nguoi_choi.json` `long_khi.song_ban_kinh` | 40 → **64** |
| `assets/data/nguoi_choi.json` `long_khi.song_he_so` | 3.0 → **4.0** |
| Mã Hóa Rồng (chỗ tạo sóng kết thúc, cạnh logic chỗ đáp) | Tâm sóng: đầu rồng lúc hết → **chỗ Long Quân đáp**, nổ đúng khung Long Quân hiện lại |
| Cùng chỗ | Sóng **xóa mọi đạn địch** trong `song_ban_kinh` (dùng lại hàm xóa đạn của `xoa_dan_ban_kinh`) |
| Phản hồi (dùng lại các khối đã có ở 02 §12) | khựng hình **80 ms** (vẫn tính vào trần 100 ms/giây), rung màn **4 px 0,2 s**, rung máy **30 ms** (như lúc bắt đầu Hóa Rồng, 02 §2.5), vòng nước tỏa ra bằng bán kính sóng trong 0,25 s, tiếng sóng vỗ (âm sóng đã có trong tiếng gầm Hóa Rồng) |

- **Trả lời:** B lượt 1 + 2 ("cao trào tắt ngúm, không có cú đáp, người hiện ra đứng tự bắn"); A ("Hóa Rồng đã" nhưng chỉ ở đoạn đầu).
  Thêm một lợi ích: sóng xóa đạn quanh chỗ đáp, nên **sửa luôn** lỗi B2 #2 ("đạn nằm sẵn trên người lúc nháy, trúng ngay khi hết nháy").
- **Vì sao 64:** phải lớn hơn rõ khoảng cách đáp tối thiểu (40 px tới quái, 48 px tới mảnh trùm) thì sóng mới chạm được thứ gì. 64 px là 4 ô,
  ≈ 2/7 bề ngang sàn 224 px: đủ thấy là "một vụ nổ", chưa tới mức dọn phòng.
- **Điểm dự kiến:** B đã tay 6 → 7 (đây là lời trừ điểm chính của B suốt hai lượt); A đã tay +0,5. B công bằng giữ 7, có thể lên 8.
- **Rủi ro:** Sát thương thêm nhỏ. Trước: 30 (và gần như không trúng). Sau: 40 ATK mỗi mục tiêu trong 64 px, mỗi lần Hóa Rồng (≈ 33 s một lần).
  Ở trùm: 40 × 0,5–1,0 = 20–40 trên 960–1.200 máu, < 4%. Xóa đạn làm người chơi mất ít máu hơn sau rồng, nên **dải bot** có thể tăng
  khoảng +1–2 điểm; phải đo. **Hoàn hảo:** chỉ có lợi. **Phát lại:** lệch, ghi lại.

### T2. "Né!" phải thấy được, và phải chứng minh là có bắn ra

| File / khóa | Trước → Sau |
|---|---|
| Mã chữ nổi "Né!" (cùng chỗ với số sát thương) | Cỡ chữ "nhỏ" → **bằng số sát thương thường (16 px)**, xanh ngọc, viền tối 1 px, nổi 12 px trong 0,5 s, kèm chớp vòng xanh ngọc 6 px quanh Long Quân 0,1 s. **Không** khựng hình: khựng giữa lúc né sẽ phá cú né |
| Bản đo (bot, xem mục 5 bước 1) | Đếm số sự kiện né mỗi phòng chiến đấu, bot `trung_binh`, 100 seed |
| `assets/data/nguoi_choi.json` `dem_ne` | 6 → **6 nếu trung vị ≥ 1 lần né mỗi phòng; 8 nếu < 1** (quyết định theo số đo, không chỉnh mù) |
| `tests/kich_ban/` (file mới, ví dụ `ne_sat.txt`) | Kịch bản chạm đi ngang qua làn đạn Tôm Binh ở phòng 1 sao cho một viên đi qua cách 10–12 px, để người chấm **chắc chắn** thấy "Né!" ít nhất một lần |

- **Trả lời:** A lượt 1 + 2, B lượt 2 ("chưa thấy 'Né!' lần nào"), đúng điều kiện (2) của mức 7.
- **Điểm dự kiến:** gỡ một điều kiện bắt buộc của mức 7 cho cả hai người. Riêng T2 không nâng điểm, nhưng **thiếu T2 thì không ai cho 7**.
- **Rủi ro:** chữ to hơn có thể che đạn. Giữ nguyên lớp vẽ: chữ ở dưới lớp đạn địch (02 §5.2, đạn ở trên cùng). Nếu phải nâng `dem_ne` lên 8:
  cửa sổ né sát từ 8–14 px thành 8–16 px. Long Khí +2 mỗi lần, nội nghỉ 0,5 s vẫn giữ, nên Hóa Rồng chỉ đến sớm hơn chút. **Dải bot:** +0–1 điểm.
  Mặt Trống "Nước Lách" (8 / 10) khi đó không còn là nâng cấp. Ghi lại cho economy-designer xử ở story 004: đổi thành 10 / 12 ở 04 §3. Không đụng
  trong story 001. **Hoàn hảo:** không ảnh hưởng. **Phát lại:** chữ chỉ là hiển thị nên không lệch; `dem_ne` mà đổi thì lệch (Long Khí đổi).

### T3. Trận Thuồng Luồng: ngắn lại về giữa khoảng mục tiêu, bớt đoạn mở đầu một đòn

| File / khóa | Trước → Sau |
|---|---|
| `assets/data/trum/thuong_luong.json` `mau` | 1200 → **1080** (−10%) |
| `assets/data/trum/thuong_luong.json` `mo_dau.giay` | 20.0 → **12.0** |
| Cờ thử `--phong=N` (luồng chạy thử / `tools/pixel3.sh chay`) | Vào phòng N **tay trắng** → vào phòng N với **N−2 lần chọn thẻ tự động** (theo bộ chọn của bot, theo seed, tất định). Phòng 10 = 8 lần chọn, khớp giả định của 02 §11.1. Có sẵn cờ tương tự thì chỉ cần ghi vào hướng dẫn chơi thử |

- **Trả lời:** B lượt 1 + 2 ("trận trùm dài, lặp, bot giỏi 85 s chưa hạ"), A (xem trận trùm qua bot).
- **Tính:** `máu_trùm = DPS_hiệu_dụng × T × V_tb` (02 §11.1). Trung vị đo được 71,8 s ở 1.200 máu, nên 1.080 máu cho ≈ 64,6 s, gần mốc giữa
  60 s và an toàn trong 45–75 s. Cắt mở đầu 20 → 12 s: đòn B (`lan_troi`, trồi lên — cảnh "đã" nhất của trận) đến sớm hơn 8 s. Trận đổi nhịp
  sớm hơn nên bớt cảm giác lặp. Giữ một chu kỳ A đầu trận vì đó là lúc người chơi học vạch son.
- **Điểm dự kiến:** B đã tay +0,5 (cao trào "hạ trùm" đến được). Cờ `--phong` sửa là cái lớn hơn: người chấm sẽ thấy trận trùm thật ≈ 60–65 s,
  thay vì một trận 130 s với Long Quân tay trắng.
- **Rủi ro:** **Dải bot:** trùm ngắn hơn thì người chơi ít bị đánh hơn, qua phòng 10 dễ hơn: dự kiến +2–4 điểm. Nếu đo ra > 65% thì **lùi
  `mau` về 1140 trước**, giữ `mo_dau.giay` 12. **Hoàn hảo:** đòn B/C đến sớm hơn nhưng đều có báo (0,75 s / 0,7 s ≥ 0,45 s, 02 §5.1), nên
  bot biết trước đạn vẫn né được. Phải chạy lại 20 seed Thường + Ác Mộng. Ác Mộng có `mo_dau.chu_ky` rỗng nên không đổi gì ở mở đầu.
  **Phát lại:** lệch, ghi lại.

### T4. Chứng minh đủ phản hồi 02 §12 (thấy và nghe), và cho đòn thường thêm lực

| File / khóa | Trước → Sau |
|---|---|
| Test mới `tests/test_cam_giac_danh.gd` (runner riêng của dự án) | Một test cho mỗi hàng 02 §12: cài một cảnh tất định, bắn sự kiện, kiểm phản hồi được gọi với đúng số (chớp 2 khung, đẩy lùi, số nổi, khựng 40 / 60 ms, trần 100 ms/giây, rung màn 2 / 3 / 4 px, viền đỏ, chiêng khi sạch phòng, nhạc giảm 6 dB, thẻ lật cách 0,08 s, màn tối 30% khi Hóa Rồng) |
| Nhật ký âm thanh (bản dev, cờ chạy thử) | Mỗi lần phát một tiếng thì in một dòng `AM <id_tieng> t=<giây mô phỏng>` vào log. Người chấm đọc bằng `pixel3.sh log` và đối chiếu với giờ của sự kiện (trúng, sạch phòng, Né!, Hóa Rồng). Nếu máy có `scrcpy` ≥ 2.0 thì quay luôn tiếng (Pixel 3 chạy Android 11+); không có thì nhật ký là đủ |
| `assets/data/nguoi_choi.json` `day_lui` | 3 → **4** |

- **Trả lời:** A lượt 1 ("đòn thường nhạt"), A lượt 2 ("âm thanh không chấm được"), cả hai ("chưa đủ bằng chứng cho mức 7"). Đúng điều kiện (1).
- **Điểm dự kiến:** gỡ điều kiện (1) cho cả hai. +4 px đẩy lùi cho đòn thường thêm "lực" thấy được trên video 60 khung.
- **Rủi ro:** `day_lui` 4 đẩy quái lùi xa hơn một chút khi bị bắn. Quái cận chiến (Cá Kiếm, Cua Đá) tới chậm hơn, nên **dải bot** có thể
  +0–1 điểm. Trùm vẫn 0 (02 §12). Hiển thị thì không lệch phát lại; `day_lui` có lệch. Nhật ký âm thanh chỉ ở bản dev, không lệch.

### T5. Lần đầu mở game: phòng 1 và phòng 2 công bằng, có chữ dẫn

| File / khóa | Trước → Sau |
|---|---|
| `assets/data/ngan_sach.json` `hien_quai` | khóa mới **`tre_don_dau`: 1.0** (giây) và **`tre_don_dau_den_phong`: 4**: ở phòng 1–4, quái thường không ra đòn đầu tiên trước khi hết hiện **+ 1,0 s** |
| Dòng mẹo (cơ chế băng mẹo đã có ở trùm phụ) cho `c1_01`, chỉ hiện khi hồ sơ mới | Không có → **"Thả tay là phóng lao. Kéo để chạy, né đạn hồng."** (khóa dịch mới cho phía F) |
| Mũi tên cửa ở `c1_01` | ~8 px, vẽ đè lên mỏ neo → **14 px, đặt ở cột 8–9 hàng 2** (đoạn thông ngay dưới cửa, bên phải mỏ neo, theo ghi chú `c1_01`), không đè ô chặn nào |

- **Trả lời:** A lượt 1 + 2 ("vào phòng 2 mất 6 máu trong 3 s đầu, chưa kịp nhìn"; "vừa vào game trận đã xong rồi mất máu khó hiểu"; "mũi tên
  đè lên mỏ neo, trông như chỉ vào hòn đá").
- **Tính:** phòng 2 (`c1_02`), điểm hiện gần `P (6, 24)` nhất cách ≈ 187 px. Đạn Tôm 90 px/s tới người sau ≈ 2,1 s, cộng 0,6 s hiện quái là
  ≈ 2,7 s, khớp với "−6 trong ~3 s" của A. Có `tre_don_dau` thì viên đầu tới lúc ≈ 3,7 s: người mới có hơn 3 s để nhìn phòng, và viên đạn bay
  đủ chậm để thấy được (đó lại là lúc "Né!" lần đầu có thể xảy ra).
- **Điểm dự kiến:** A công bằng 6 → 7 (hai trong ba lời trừ của A nằm ở đây). A đã tay +0,5: dòng mẹo biến "game tự chơi" thành "mình đứng
  yên là nó đánh".
- **Rủi ro:** chỉ phòng 1–4, nên **dải bot** +0–1 điểm. Phòng 6–9 (nơi bot chết nhiều) không đổi. **Hoàn hảo:** không ảnh hưởng.
  **Phát lại:** lệch ở các bản ghi có phòng 1–4, ghi lại. Mẹo và mũi tên chỉ là hiển thị, không lệch.

### T6. Chỗ đáp vẫn rơi vào hốc 2/4 lần: tìm và sửa nguyên nhân

| File / khóa | Trước → Sau |
|---|---|
| Mã chọn chỗ đáp (luật hốc / góc, bậc 0 / bậc 1) | Tái hiện đúng hai ca của B2: `c1_07` seed 4 ô (3, 12); `c1_phu` seed 7 ô (12, 24). Tìm vì sao ô bậc 0 bị loại (gần đầu trùm, gần quái, trên đường đạn?) rồi rơi về bậc 1 |
| `assets/data/nguoi_choi.json` `long_khi.dap_goc_ban_kinh` 48, `dap_goc_so_phia` 2 | **Giữ nguyên** trừ khi tìm ra lỗi do số. Nếu ô thoáng bị loại vì `dap_cach_quai` 40 ở phòng đông quái thì ưu tiên "không hốc" hơn "xa quái", vì T1 đã cho sóng 64 px dọn quanh chỗ đáp |

- **Trả lời:** B lượt 1 + 2 (đáp vào hốc, "y hệt lượt 1" ở phòng 7). Kết hợp T1: đáp ở chỗ thoáng, sát trận, có sóng là đúng "cú đáp".
- **Điểm dự kiến:** B công bằng 7 → 8. Giữ cho A, B khỏi trừ đã tay vì "đáp kẹt".
- **Rủi ro:** đổi thứ tự ưu tiên có thể cho đáp gần quái hơn (≥ 40 px vẫn giữ, chỉ đổi khi phải chọn giữa hốc và gần). **Phát lại:** lệch ở bản ghi
  có Hóa Rồng, ghi lại. Thêm test: hai ca của B2 phải ra ô bậc 0.

**Tổng dự kiến sau T1–T6:** A ≈ 7 / 7 / 7, B ≈ 7 / 8 / 8. Dải bot có thể cộng dồn +3–8 điểm (chủ yếu từ T3 và T1). Phải đo lại một lần sau khi đổi
xong, và lùi theo thứ tự ghi ở mục 5 nếu vượt 65%.

---

## 3. Các việc còn mở: quyết định

| Việc | Quyết định | Vì sao |
|---|---|---|
| **Phòng 1 tự sạch trong 9 s khi không chạm** | **Không đổi luật** (đứng yên vẫn là đánh, 3 Tôm Binh giữ nguyên). **Sửa trong story 001:** dòng mẹo + `tre_don_dau` (T5). **Hoãn sang story 004 (meta / hướng dẫn):** một phòng dạy thật sự, ví dụ đợt quái thứ hai chỉ hiện sau lần kéo đầu tiên | Trụ cột 1 ("đã tay trong 3 giây đầu") được giao đúng bằng cái tự đánh này: mở game là thấy lao bay, quái chớp, số nổi. Bắt người chơi kéo trước khi được đánh là đi ngược trụ cột số 1. Cái hỏng không phải 9 s, mà là người chơi không biết vì sao mình thắng. Chữ dẫn sửa được chuyện đó với giá gần bằng 0. Làm phòng dạy có điều kiện là tính năng mới, thuộc phần hướng dẫn của story 004. |
| **−6 máu trong ~3 s đầu phòng 2** | **Sửa trong story 001** (T5: `tre_don_dau` 1,0 s ở phòng 1–4) | Đây là lời trừ "công bằng" của A, mục duy nhất của A còn dưới 7 ngoài đã tay. Không giảm sát thương (Tôm 8 nằm trong 8–15 của 02 §13), chỉ cho người chơi thời gian nhìn. Chỉ áp ở phòng 1–4 để không chạm vào phòng 6–9, nơi giữ dải bot. |
| **Đường ra cửa phòng 1 bị xương cá voi + mỏ neo chắn** | **Sửa một phần trong story 001:** mũi tên to hơn và dời khỏi mỏ neo (T5). **Không dời ô lưới.** **Hoãn sang story 007 (polish):** vệt dẫn đường (dấu chân / đá lát vòng bên phải mỏ neo), đã ghi là việc của D2 trong `c1_01` | Ghi chú `c1_01` khóa vị trí đá 2×1 hàng 12 cột 7–8, mỏ neo, cột 10 thông cho test `test_core` (trượt góc) và kịch bản `co_ban`. Dời ô thì vỡ test của luồng khác. Lối thẳng đã có (cột 8–9 hàng 1–11, cột 10 cả phòng); người chơi chỉ không thấy nó. A đã tìm ra cửa trong ~15 s (trước ~4 phút), và đọc được của A đã 7. |
| **2–3 vạch báo cùng hướng chập thành một dải** | **Hoãn sang story 007 (polish).** Hướng sửa gợi ý: mỗi vạch lệch pha sọc trắng, hoặc ghi số viên ở đầu vạch | B vẫn cho đọc được 8. Đòn A (`boi_vong`) đạn chậm 60 px/s, 8 sát thương, nên đếm sai số viên không làm chết oan. Sửa bây giờ là đụng vào lớp vẽ báo trước, đúng chỗ đang đạt; rủi ro hơn lợi. |
| **Hang tối phòng 9** (sơ đồ `c1_05` "Hang Ngầm") | **Sửa trong story 001, chỉ đổi dữ liệu:** `assets/data/phong/c1_05.json` `toi` **0.55 → 0.75**. **Hoãn sang story 002 (chương 1):** viền sáng 1 px cho quái nhỏ (Ốc Con) ở phòng tối, và cách viền đỏ máu thấp không làm tối thêm mép màn | Đây là chỗ A trừ điểm **công bằng** (bot chết vì "Ốc Con (chạm thân)" không nhìn ra, hai lượt liền), không chỉ đọc được. `toi` 0,55 là mức tối nhất chương (các phòng khác 0,85–1,0). Lên 0,75 vẫn tối hơn mọi phòng khác nên hang vẫn là hang. Báo art-director biết. Viền quái là việc vẽ / shader, thuộc story 002. |
| **Nhím biển đen trang trí trông như bẫy** (phòng 7, `c1_07`) | **Hoãn sang story 002 (chương 1, nướng lại nền).** Đặt luật cho nền: **chỉ ô `^` mới được vẽ giống nhím biển** | Đây là lỗi đọc được thật: `c1_02` và `c1_06` "Bãi Nhím Biển" dùng nhím biển làm **gai thật** (`^`, 8 sát thương mỗi 0,5 s). Cùng một hình mà hai luật là phạm 02 §5. Nhưng nó làm người chơi *né thừa*, không làm *chết oan*, và B vẫn cho 8. Sửa thì phải nướng lại nền HD bằng `tools/sinh_hinh`, việc của story 002. |

---

## 4. Những thứ KHÔNG được đổi (giữ trụ cột)

1. **Đứng yên là đánh:** `dung_yen_de_danh` 0,08 s, `ra_tay` 0,1 s, hồi đòn vẫn chạy khi chạy (02 §2.2). Đây là động từ cốt lõi, là trụ cột 1.
   Không thêm nút bắn, không bắt kéo trước khi được đánh ở phòng 1.
2. **Hóa Rồng:** thời lượng 3,0 s (`hoa_rong_thoi_gian`), luật chạm đúp (150 ms / 250 ms / 24 px), bất tử 1,0 + 0,5 s sau rồng, Long Khí +3/s,
   vào trùm tối thiểu 50. T1 chỉ đổi **cú kết**, không đổi thân rồng.
3. **Luật đọc được 02 §5:** báo trước ≥ 0,45 / 0,6 s, vạch son 0,6 s của `boi_vong`, hai màu đạn dành riêng, đạn ở lớp trên cùng, trần tốc
   đạn 110 / 140, trần 30 viên chương 1. Chữ "Né!" to hơn vẫn phải vẽ **dưới** lớp đạn.
4. **Số sát thương 16 / 22 / ~33 px** và khung đỏ số Hóa Rồng: cả hai người đều khen. Không thu nhỏ.
5. **Hitbox người chơi 4 px**, bất tử sau trúng 0,6 / 1,0 s: đây là nền của "công bằng" (B lên 7 nhờ nó).
6. **Bộ đòn và bản sắc Thuồng Luồng:** A / B / C, vạch son, trồi lặn quanh hồ xoáy, băng tên và dòng mẹo (A: "khoảnh khắc đẹp nhất buổi
   chơi"). T3 chỉ đổi máu và độ dài mở đầu, không đổi đòn.
7. **Bậc thang Tinh Anh phòng 6–9** (20 / 30 / 60%) và `chia_dot`: đây là cái đang giữ dải bot 45–65%. Không bù độ khó ở đây cho T1–T5;
   nếu dải lệch thì lùi T3 trước (mục 5).
8. **Sát thương quái chương 1 trong 8–15** (02 §13) và hệ số lượt đầu ×0,8. T5 cho thời gian nhìn, không giảm sát thương.
9. **Không có gì trong đề xuất này chạm tới tiền / quảng cáo** (trụ cột 4).

---

## 5. Danh sách làm cho lập trình viên (theo thứ tự)

Mỗi bước vừa một agent trong ≈ 15 lần gọi công cụ. Chạy test bằng `GODOT --headless --path . -s res://tests/run_tests.gd`. Không mở cửa sổ
Godot trên Mac. Ảnh và quay phim lấy từ Pixel 3 qua `tools/pixel3.sh` (`giu` / `tha`).

1. **Đo nền (trước khi đổi gì).** Bot `trung_binh` 200 seed tới phòng 10: tỉ lệ qua phòng 10, trung vị thời gian Thuồng Luồng, **số sự kiện
   né mỗi phòng chiến đấu** (trung vị). Bot `hoan_hao` 20 seed Thuồng Luồng Thường + Ác Mộng. Ghi vào `bao-cao/2026-10-27-luot3-do-nen.md`.
   Số "né mỗi phòng" quyết định `dem_ne` ở bước 3.
2. **T1 Cú Đáp Rồng.** Chuyển tâm sóng kết thúc về chỗ đáp, nổ đúng khung hiện lại; `song_ban_kinh` 40 → 64, `song_he_so` 3.0 → 4.0; sóng xóa
   đạn trong bán kính; khựng 80 ms, rung màn 4 px 0,2 s, rung máy 30 ms, vòng nước 0,25 s. Test: quái ở 50 px trúng sóng; đạn ở 30 px bị xóa;
   khựng không vượt trần 100 ms/giây.
3. **T2 "Né!".** Chữ 16 px xanh ngọc viền tối, vòng chớp 6 px 0,1 s, vẽ dưới lớp đạn. Thêm `tests/kich_ban/ne_sat.txt` (một viên đi qua cách
   10–12 px ở phòng 1). Test: viên đi qua 10 px bắn sự kiện né đúng một lần, 20 px thì không. Nếu bước 1 ra trung vị < 1 lần né mỗi phòng:
   `dem_ne` 6 → 8 và ghi một dòng cho story 004 về "Nước Lách".
4. **T5a `tre_don_dau`.** Thêm `hien_quai.tre_don_dau` 1.0 và `tre_don_dau_den_phong` 4 vào `ngan_sach.json` (kèm ghi chú), Spawner đọc khóa.
   Test: Tôm Binh ở phòng 2 không bắn trước 0,6 + 1,0 s; ở phòng 6 vẫn bắn như cũ.
5. **T5b Mẹo và mũi tên phòng 1.** Dòng mẹo "Thả tay là phóng lao. Kéo để chạy, né đạn hồng." cho `c1_01`, chỉ khi hồ sơ mới (dùng lại cơ chế
   băng mẹo của trùm phụ, thêm khóa dịch). Mũi tên cửa 14 px ở cột 8–9 hàng 2, không đè ô chặn. Chụp ảnh Pixel 3 vào
   `production/qa/evidence/story-001-loi-choi-mot-ngon/`.
6. **Hang tối.** `phong/c1_05.json` `toi` 0.55 → 0.75. Chụp phòng có Ốc Con trên Pixel 3, so với ảnh lượt 2.
7. **T6 Chỗ đáp vào hốc.** Tái hiện `c1_07` seed 4 và `c1_phu` seed 7 bằng test headless; tìm vì sao ô bậc 0 bị loại; sửa; hai ca phải ra ô bậc 0.
8. **T3a Thuồng Luồng.** `thuong_luong.json` `mau` 1200 → 1080, `mo_dau.giay` 20.0 → 12.0; sửa `_ghi_chu` / `_luoc_do` cho khớp.
9. **T3b Cờ `--phong=N` có thẻ.** Vào phòng N với N−2 lần chọn thẻ tự động, tất định theo seed (dùng bộ chọn của bot). Kiểm `pixel3.sh chay`
   chuyển cờ đi đúng. Ghi cách dùng vào `bao-cao/choi-thu/PIXEL3.md`. Có cờ tương tự rồi thì chỉ cần ghi.
10. **T4a Test phản hồi §12.** `tests/test_cam_giac_danh.gd`, mỗi hàng 02 §12 một test (xem bảng T4). Phản hồi nào chưa có thì ghi lỗi, không
    tự thêm tính năng mới ngoài danh sách §12.
11. **T4b Nhật ký âm thanh + `day_lui`.** Dòng log `AM <id> t=<giây mô phỏng>` ở bản dev; `day_lui` 3 → 4.
12. **Ghi lại phát lại và đo lại.** `tools/phat_lai.gd -- --ghi-lai`; chạy lại đúng bộ đo của bước 1. Nếu `trung_binh` qua phòng 10 > 65%:
    `mau` Thuồng Luồng → 1140 rồi đo lại; còn > 65% thì bỏ `day_lui` 4 (về 3). Nếu < 45%: báo lại, không tự chỉnh. `hoan_hao` chết dù chỉ
    một lần là lỗi chặn: lùi T3. Cập nhật docs 02 §3 (sóng), §4.3 (chữ "Né!"), §12 (thêm hàng "kết thúc Hóa Rồng"), §1.2 (`tre_don_dau`)
    trong cùng commit.

### Ghi chú cho đợt chơi thử lượt 3 (để người chấm có bằng chứng cho mức 7)

- Mỗi người chơi **chạy tay ít nhất 3 phòng** (lượt 2 cả hai gần như chỉ dùng bot / kịch bản, nên chưa ai chấm được "chuyển chạy–bắn
  không vướng").
- Chạy `tests/kich_ban/ne_sat.txt` một lần để chắc chắn thấy "Né!".
- Vào trùm phụ bằng cờ có thẻ (bước 9), không vào tay trắng.
- Đọc nhật ký `AM …` để chấm phần tiếng của §12.
