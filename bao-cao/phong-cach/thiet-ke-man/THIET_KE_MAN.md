# Thiết kế màn — Lạc Long Quân: Trừ Yêu

*Nhà thiết kế màn, 18/10/2026. Trả lời phản hồi của chủ dự án: "thiết kế màn chơi nhìn chán quá… phải có cá tính, đặc điểm nổi bật".*
Đây là **đề xuất**: chưa sửa `godot/` và chưa sửa docs 02/03/07. Mọi ảnh trong thư mục này đều sinh bằng code:

| File | Nội dung |
|---|---|
| `phong_mau.py` | 8 sơ đồ mẫu chương 1 (lưới 16 × 26, cùng lược đồ với `assets/data/phong/`) |
| `kiem_phong.py` | Bộ kiểm khả thi: liên thông, quái to đi được, góc chết, bãi né, đường bắn, AI lái thẳng và trường dòng. `--hien-tai` chạy trên c1_01..c1_08 đang có |
| `ve_so_do.py` | Vẽ `c1_m*.png` (trái: sơ đồ kỹ thuật, phải: phác thảo không khí), `c1_tong_hop.png`, `mau_phong_c1.json` |
| `c1_tong_hop.png` | 8 phác thảo đặt cạnh nhau — xem file này trước |

Chạy lại: `cd bao-cao/phong-cach/thiet-ke-man && python3 kiem_phong.py && python3 ve_so_do.py` (Pillow, numpy, scipy; mất khoảng 1 phút).

---

## 0. Tóm tắt

1. **Giữ lưới 16 × 26 ô, ô 16 px logic, không cuộn camera.** Phòng chán không phải vì kích thước mà vì *mọi phòng là cùng một hộp*: viền gạch xám, sàn cát phẳng,
   vài khối 2 × 2 rải đều, không có gì để chạm vào, không kể chuyện gì. Có ba thay đổi không động tới luật: viền được phép là `~` (biển mở),
   phần màn dư trên máy dài thành phông cảnh sống, và hình dạng phòng tạo bằng cách lấp lưới chứ không cần đổi kích thước (§2).
2. **Mỗi phòng một "câu"**: một hình bóng riêng, một cơ chế chính và một điểm nhấn kể chuyện (§3.1).
3. **6 kiểu vật thể dùng chung cho cả 3 chương, mỗi chương một lớp vỏ riêng gắn với tích** (§4). Ví dụ vật nổ là vò dầu rái ở chương 1, đèn dầu đổ cháy cỏ lau ở chương 2, nấm phấn ở chương 3.
   Quy tắc sinh lặp lại được, không phải 60 phòng vẽ tay từng phòng.
4. **8 phòng mẫu chương 1** (§5), cả 8 đạt 10/10 luật bắt buộc của `kiem_phong.py`.
5. **Phát hiện kỹ thuật quan trọng (§7.3):** AI quái hiện tại chỉ "lái thẳng" (`AIKit.move_first_free`), nên quái kẹt sau vật cản lõm.
   Ngay trên sơ đồ đang có, c1_03 Thuyền Đắm có **34%** cặp (điểm hiện, chỗ người chơi) mà quái cận chiến không bao giờ tới được. Với phòng có hình dạng thú vị hơn, con số này là 16–30%.
   Cách sửa: **trường dòng BFS** (416 ô, dựng lại mỗi 0,25 s). Khi đó **0%** cặp bị kẹt trên cả 16 sơ đồ đã kiểm. Phải làm việc này trước khi làm phòng mới.

---

## 1. Vì sao phòng hiện tại chán: chẩn đoán có số

Ảnh `bao-cao/anh-2026-10-18-m0b-lan3/l3_dau_phong.png` và `assets/data/phong/c1_01..08` cho thấy:

| Vấn đề | Bằng chứng |
|---|---|
| Hình bóng giống nhau | 8/8 sơ đồ có cùng khung chữ nhật viền `#` kín, khác nhau chỉ ở vài khối bên trong. Thu nhỏ còn 64 px thì c1_01, c1_02 và c1_06 gần như không phân biệt được |
| Không có gì để tương tác | 0 vật phá được, 0 vật nổ, 0 thứ thay đổi theo thời gian. Người chơi chỉ chạy và đứng |
| Không kể chuyện | Không có xác thuyền, lò rèn, dấu vết Ngư Tinh. "Thuyền Đắm" chỉ là 3 hàng `#` chéo |
| Vật cản chỉ có 2 loại | `#` (chặn hết) và `~` (chặn đi). Thiếu loại "chặn đi nhưng không chặn đạn", thiếu loại "làm chậm" và loại "vật che tạm" |
| Một số sơ đồ thiếu chiều sâu chiến thuật | c1_07 Vũng Triều: **0%** ô có vật chặn đạn trong vòng 2 ô, **100%** điểm hiện nhìn thẳng thấy P lúc vào phòng. c1_06: che chắn 17% |
| Có góc chết | c1_05: 4 hốc sâu 1 ô (ngõ cụt). c1_08: khe rộng 1 ô dọc mép trái và mép phải, và không có bãi né 5 × 5 nào ở nửa trận |
| Mỹ thuật nền | Cát một màu, tường gạch xám lặp, không ánh sáng, không bóng đổ, không chuyển động nền, không gợi biển hay chất Việt |

Bảng số đầy đủ của bộ kiểm cho 8 sơ đồ đang có nằm ở §7.2.

---

## 2. Kích thước phòng và lưới: giữ nguyên, mở rộng cách dùng

**Đề xuất: giữ 16 × 26 ô, ô 16 px logic (256 × 416), không cuộn.** Lý do:

- Màn dọc gốc 270 px, scale nguyên ×4 trên máy rộng 1080. Rộng hơn 16 ô thì ô nhỏ hơn 16 px, quái 16 px không còn đọc được ở cỡ điện thoại.
- Băng ngang phòng mất 3,1 s ở 72 px/s. Đây là nhịp Archero chuẩn: đủ rộng để né, đủ hẹp để không phải đi bộ lâu.
- Mọi số cân bằng (tầm 64–120 px của Tôm Binh, hiện quái cách 48 px, sóng quét Ngư Tinh, hình vuông trống đồng 144 px) đều đặt trên lưới này.
- Phòng cố định thì toàn bộ nguy hiểm luôn nằm trên màn. Đây là trụ cột "đọc được" (02 §5); cuộn camera sẽ phá trụ cột đó.

**Ba thay đổi không đụng tới luật, đủ để phòng hết giống cái hộp:**

1. **Viền theo ngữ cảnh.** Ô viền được phép là `#` **hoặc `~`** (hiện test bắt viền phải là `#`). Biển mở ở một hoặc hai mép (c1_m1, c1_m7) làm phòng trông như một khúc bờ biển chứ không phải sân gạch.
   Đạn bay ra quá `~` ở viền thì tan khi ra khỏi khung phòng (cần kiểm `BulletManager` đã xóa đạn ngoài khung chưa).
   Viền `#` vẽ thành vách đá, rạn hoặc bờ tre tùy chương, không lát một mẫu gạch.
2. **Phông cảnh sống ở phần màn dư.** Máy 1080 × 2400 có vùng logic 270 × 600 (05 §1), tức dư khoảng 120–144 px ngoài phòng.
   Phần này vẽ cảnh nối tiếp phòng: biển và chân trời phía trên cửa, bọt sóng và thuyền chài xa phía dưới, bóng Ngư Tinh lướt qua.
   Phần này chỉ để nhìn, không có luật nào chạy ở đó, nên không đổi cân bằng.
3. **Hình dạng phòng tạo bằng cách lấp lưới**, không cần lưới lớn hơn: đồng hồ cát (c1_m5), cầu tàu giữa biển (c1_m7), bờ chéo (c1_m1).
   Vùng chơi thật có thể chỉ là 55–80% lưới. Như vậy mỗi phòng có hình bóng riêng mà không đổi kích thước.

Lưới logic tách khỏi độ phân giải vẽ. Nếu hướng mỹ thuật mới vẽ ở mật độ texel ×2 (ô 32 px trên khung 540 × 960), mọi sơ đồ ở đây vẫn dùng nguyên.

---

## 3. Nguyên tắc thiết kế phòng cho roguelite một ngón

### 3.1. Mỗi phòng một "câu"

Mỗi sơ đồ phải trả lời được ba câu hỏi bằng một dòng (ghi trong `_ghi_chu`):

| Câu hỏi | Ví dụ (c1_m2 Thuyền Bị Nuốt) |
|---|---|
| **Hình bóng**: thu nhỏ còn 64 px có nhận ra không? | Một vệt chéo bị cắn đứt đôi |
| **Cơ chế chính**: phòng này bắt người chơi quyết định gì? | Đi qua khe cắn (nhanh, bị bắn từ hai phía) hay vòng ngoài (an toàn, xa) |
| **Điểm nhấn**: phòng kể chuyện gì về tích? | Ngư Tinh nuốt thuyền: thân thuyền gãy, vết răng ở khe |

Một phòng **không** dùng quá 3 loại vật thể tương tác (§3.4). Nhiều hơn thì người chơi mới vào không đọc kịp trong 0,6 s quái hiện.

### 3.2. Sáu khuôn hình dạng phòng

| Khuôn | Tạo ra lối chơi gì | Quái tỏa sáng | Mẫu |
|---|---|---|---|
| **Bãi mở + vật lẻ** | Né tự do, học cơ bản | Tôm Binh, Sứa | c1_m1 |
| **Vệt chéo / chia đôi có khe** | Chọn đường: khe nhanh nhưng lộ, vòng ngoài thì an toàn | Tôm Binh bắn chéo | c1_m2 |
| **Phễu / hàng cọc** | Chặn cận chiến nhưng không chặn đạn | Cá Kiếm (dụ húc cọc) | c1_m3 |
| **Sông ngang + cầu** | Điểm nghẽn, đạn bay qua nước | Ốc, Cua dồn lên cầu | c1_m4 |
| **Đồng hồ cát / eo** | Nhịp an toàn → căng → an toàn trong một phòng | Kỹ năng xuyên, nảy | c1_m5 |
| **Vòng / đảo giữa** | Chạy vòng thả diều có che chắn | Sứa giữa đầm | c1_m6 |
| **Lối đi trên nước** | Không gian hẹp, áp lực từ hai lớp (đất và bay) | Sứa trên biển, Ốc trên cầu | c1_m7 |

Trong mỗi chương, 12 sơ đồ chiến đấu phải phủ **≥ 5 trong 7 khuôn**. Hai sơ đồ chung khuôn phải khác cơ chế chính.

### 3.3. Vật cản tạo chiến thuật: ma trận "chặn gì"

Chiến thuật sinh ra khi vật cản khác nhau ở **thứ nó chặn**. Hiện game chỉ có hai ô trên bốn:

|  | **Chặn đạn** | **Không chặn đạn** |
|---|---|---|
| **Chặn đi** | `#` đá, vách, san hô (có). `o` vò (tạm thời, vỡ được) **mới** | `~` nước sâu (có). `\|` cọc đáy **mới**. `T` trống trên giá (có, chỉ ở trùm) |
| **Không chặn đi** | (không dùng: vật chặn đạn mà đi xuyên được thì gây khó hiểu) | `,` nước nông, `n` lưới, `t` bãi triều: **làm chậm**. `^` gai: **gây hại** |

Luật dùng:
- Mỗi phòng có **≥ 1 loại chặn đạn** (chỉ số che chắn 25–80%, §7) và **≥ 1 loại "chặn một nửa"** (`~`, `|`, `,`, `n`, `t`).
- Vật chặn đạn **không bao giờ** có lỗ nhìn xuyên chéo ở góc: hai ô `#` chạm góc thì cũng chặn đạn ở góc đó (DDA hiện tại đã đúng).
- Vật chặn đi mà không chặn đạn thì phải **nhìn khác hẳn** vật chặn cả hai: thấp, thưa, nhìn xuyên qua được (cọc mảnh, nước). Vật chặn đạn thì cao, đặc, đổ bóng dài.

### 3.4. Vật thể tương tác (số khởi điểm chương 1; chương 2/3 nhân hệ số sát thương chương như 02 §8)

| Ký tự | Tên (chương 1) | Luật | Vì sao có |
|---|---|---|---|
| `o` | **Vò sành / thùng** | Chặn đi + đạn. Vỡ sau **3 đòn**: mỗi viên đạn của **bất kỳ phía nào** là 1 đòn, đạn xuyên cũng chỉ 1. Vỡ thì thành sàn, 50% rơi 1 vỏ sò, 50% rơi 3 Long Khí. Tối đa 4 vò mỗi phòng | Chỗ nấp tạm: đứng sau vò thì quái bắn mòn vò, người chơi phải chuyển chỗ. Tạo nhịp di chuyển |
| `x` | **Vò dầu rái** (dầu xảm thuyền) | Như `o` nhưng **2 đòn**. Vỡ thì cháy âm ỉ **0,6 s** (vòng đỏ bán kính 28 px hiện ngay, đạt luật ≥ 0,45 s ở 02 §5), rồi nổ: người chơi mất **14** (≤ 15), quái thường mất **60**. Nổ lan sang vò dầu khác trong 28 px, vò đó cũng cháy 0,6 s. Cách P ≥ 4 ô; tối đa 3 vò mỗi phòng | Bẫy môi trường hai phía: người chơi một ngón cũng tạo được combo lớn |
| `\|` | **Cọc đáy** | Chặn đi cả người lẫn quái, **không chặn đạn**, không phá được. Cá Kiếm húc trúng cọc thì choáng 0,8 s như đâm tường | Nghề đóng đáy ven biển (cọc tre hình phễu giăng lưới). Tạo loại chỗ nấp chỉ chống cận chiến |
| `n` | **Lưới chài** | Đi được. Thực thể đi bộ (người **và** quái) chậm 40%. Hóa Rồng lướt qua thì xé lưới (thành sàn) | Lối tắt có giá. Đổi nhịp cho quái lao (Ốc Con) |
| `,` | **Nước nông** | Người chơi chậm 25% nhưng **+20% tốc đánh** (**đúng luật nước nông của Hồ Tinh pha 3**, dùng chung một luật cho cả game). Chương 1: quái biển không bị chậm (đây là nhà của chúng). Chương 2–3: quái cạn chậm 40% | Đổi tốc lấy sát thương; người chơi học luật này từ chương 1 để dùng ở trùm Hồ Tinh |
| `t` | **Bãi triều** | Chu kỳ 14 s: khô 8 s → **bọt trắng chạy dọc vạch triều 1,0 s** (báo trước) → nước nông 5 s → rút. Lệch pha theo seed luồng `map`. **Không bao giờ thành nước sâu** (không đẩy hay nhốt người chơi). ≤ 35% sàn mỗi phòng | Nền chuyển động theo nhịp, tạo căng–thả tự nhiên trong một phòng |
| `z` | **Sò tai tượng** | Chặn đi + đạn. Khép 5 s, hé 0,3 s, mở 2 s. Trúng 1 đòn lúc mở thì nhả ngọc: +8 Long Khí. Mỗi sò một lần mỗi phòng. Không gây hại | Phần thưởng phụ cho người dám đứng ở chỗ lộ |
| `^` | **Nhím biển** (hoặc than hồng ở xưởng rèn) | Như hiện tại (8 mỗi 0,5 s), **thêm: quái đi bộ cũng mất máu**. AI đi bộ tránh gai (trường dòng tính chi phí 6), nhưng quái lao thẳng (Cá Kiếm húc, Ốc Con) vẫn dính | "Môi trường công bằng": người chơi dụ quái vào gai |

**Tự ngắm với vật thể (một ngón vẫn chơi chiến thuật được):**
1. Ưu tiên quái như 02 §2.2.
2. **Vò dầu rái được chọn trước quái** khi: có ≥ 2 quái (không tính quái đang hiện) nằm trong bán kính nổ 28 px, người chơi ở ngoài 40 px, và có đường bắn.
3. Không quái nào có đường bắn thì nhắm vật tương tác gần nhất trong 120 px có đường bắn (vò, vò dầu, sò đang mở).

Nhờ vậy người chơi chỉ cần **đứng đúng chỗ** là game tự làm phần còn lại. Đứng đúng chỗ chính là kỹ năng của thể loại này.

**Luật đọc được cho vật thể:** vật nào có luật thì có **viền tối 2 px và bóng đổ**; trang trí thuần (sao biển, vỏ ốc, vân cát) **không viền**, độ tương phản thấp.
Gọi tắt là luật "có viền = có luật". Cảnh báo dùng vòng đỏ như 02 §5, không bao giờ dùng hồng tươi hay xanh chanh (màu dành riêng cho đạn địch).

### 3.5. Điểm nhấn thị giác mỗi phòng

- **Một điểm nhấn chính** chiếm 4–12 ô, đặt lệch tâm theo bố cục một phần ba, thường ở nửa trên gần cửa để kéo mắt về hướng đi.
  Ví dụ: mỏ neo gỉ, xác thuyền bị cắn, ngọc trai trong đầm, lò rèn đỏ lửa. Lưu trong trường `diem_nhan`, vẽ chồng lên ô `#` của nó.
- **Tỉ lệ 60 / 30 / 10**: 60% sàn sáng vừa, độ tương phản thấp (để đạn nổi); 30% vách và nước, đậm; 10% màu nhấn (san hô, đỏ son, vàng đồng) ở điểm nhấn và vài chi tiết.
- **Ánh sáng là cá tính**: bãi biển nắng (sáng ấm từ trên trái, bóng đổ xuống phải dưới); hang tối 0,55 với tia nắng xuyên khe (c1_m5); xưởng rèn có vũng sáng quanh lò (c1_m8).
  Ánh sáng **chỉ nhân vào lớp nền**: đạn, báo trước, quái và HUD không bao giờ bị làm tối. Mức tối thấp nhất là 0,5.
- **Chuyển động nền chậm**: sóng và bọt bờ, bóng Ngư Tinh khổng lồ lướt dưới nước mỗi khoảng 20 s, cờ trên cọc phấp phới.
  Tốc độ ≤ 8 px/s, không dùng màu đạn, tắt hết khi bật "Giảm chuyển động".
- **Nét khắc gỗ làm chữ ký**: sóng vảy cá kiểu tranh truyện (`tools/out/so_sanh_t2.png`), viền đen than, hoa văn răng cưa Đông Sơn ở mép vách viền.
  Như vậy phòng chơi và tranh truyện là một thế giới.

### 3.6. Công bằng: không góc chết, không bẫy bất công

Luật bắt buộc (bộ kiểm §7 đã cài):
1. Đi bộ từ P tới được mọi ô đi được, **coi vật phá được như còn nguyên** (trường hợp xấu nhất).
2. **Không ngõ cụt, không khe rộng 1 ô** (ô bị chặn cả hai bên trái–phải hoặc trên–dưới). Lối chính ≥ 2 ô, lối có quái đi qua ≥ 3 ô.
3. Mọi điểm `s` có đường đi rộng ≥ 2 ô (khối 2 × 2) tới P, để Cua Đá (hb 8) không bị kẹt.
4. Có **≥ 1 bãi né 5 × 5 sạch** ở nửa trận (hàng < 19).
5. **Vùng vào phòng** 5 × 3 quanh P sạch; vật nổ cách P ≥ 4 ô; điểm hiện cách P ≥ 48 px.
6. Chỉ báo (không loại sơ đồ, dùng để cân): che chắn 25–80%; ≤ 75% điểm hiện nhìn thẳng thấy P lúc vào; ≤ 35% sàn làm chậm.

Thêm luật thiết kế (người duyệt kiểm bằng mắt):
- Bẫy hai phía (vò dầu, gai, triều) **không bao giờ** đặt ở lối duy nhất dẫn tới cửa.
- Nước sâu và vực không bao giờ tạo vùng mà quái bay tấn công được còn người chơi không bắn tới (đạn bay qua `~` nên điều này luôn đúng; **không** dùng `#` bao quanh `~`).
- Sứa trên nước sâu phải có đường bắn tới từ bờ ở cách ≤ 120 px.

### 3.7. Nhịp căng–thả qua 20 phòng

Phòng chiến đấu rút ngẫu nhiên (02 §1.1), nên nhịp được điều bằng **thẻ cấp độ của sơ đồ** và **phòng mở yếu tố**, không phải thứ tự cứng:

- Mỗi sơ đồ có `cap` 1–3 (1 = mở và dễ đọc, 3 = hẹp, nhiều tương tác) và `yeu_to` (danh sách vật thể nó dùng).
- `chuong.json` thêm `yeu_to_tu_phong`, tương tự `quai_tu_phong`. Chương 1: `{"o":1,"t":1,"x":2,"|":3,"n":3,"z":3,"^":6}`. Sơ đồ chỉ được rút khi mọi yếu tố của nó đã mở.
  Nhờ vậy mỗi yếu tố mới xuất hiện lần đầu trong một phòng còn dễ.
- Luật rút thêm: **không hai phòng liền nhau cùng khuôn hình dạng** (§3.2), cạnh luật không trùng 5 sơ đồ gần nhất.

| Phòng | Vai trò | Cấp sơ đồ được rút | Ghi chú nhịp |
|---|---|---|---|
| 1 | Làm quen | 1 (c1_m1 cố định) | Dạy vò (chỗ nấp vỡ được) và triều (nền chuyển động) |
| 2–4 | Leo dốc nhẹ | 1–2, tối đa 1 phòng cấp 2 | Mỗi phòng tối đa 1 yếu tố mới |
| 5 | **Thả**: Miếu | — | Miếu Bà ven biển: khói hương, sóng vỗ, nhạc dịu |
| 6–9 | Căng dần | 1–3, tối đa 1 phòng cấp 3 | Tinh Anh bắt đầu xuất hiện |
| 10 | **Đỉnh 1**: trùm phụ Thuồng Luồng | Sơ đồ riêng | |
| 11 | **Thả**: Chợ phiên | — | Bến chài với thuyền thúng, Ông Lão Chài |
| 12–14 | Căng, 2 đợt | 2–3 | Đợt 2 hiện ở nửa phòng đối diện đợt 1 |
| 15 | **Thả**: Miếu | — | |
| 16–18 | Đỉnh 2 | 2–3, ưu tiên cấp 3 ×2 | |
| 19 | Tinh anh | 3, ưu tiên c1_m8 Lò Rèn Nguội ×3 | Báo trước trùm bằng không gian: lò rèn, đe, khối sắt nung |
| 20 | **Đỉnh 3**: trùm Ngư Tinh | Sơ đồ riêng | |

Đường cường độ (chiến đấu = khoảng `▁▃▅▇`):

```
phòng  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16 17 18 19 20
mức    ▂  ▃  ▃  ▄  ·  ▄  ▅  ▅  ▆  █  ·  ▅  ▆  ▆  ·  ▆  ▇  ▇  ▇  █
```

Căng–thả **trong một phòng**: P luôn ở mép dưới, vùng vào phòng an toàn, cửa ở mép trên, nên người chơi luôn *tiến lên*.
Vò có vỏ sò đặt nghiêng về phía cửa để thưởng cho việc tiến lên. Khi sạch phòng, triều rút, bọt tan, nhạc giảm. "Khoảnh khắc thở" (02 §1.2) được nhìn thấy, không chỉ được nghe.

### 3.8. Phòng đặc biệt

| Phòng | Đề xuất cho chương 1 | Ghi chú |
|---|---|---|
| Miếu (5, 15) | **Miếu Bà ven biển**: am đá nhỏ trên ghềnh, sóng vỗ hai bên (viền `~`), cột khói hương | Không quái, không phá được gì (03 §1.4). Không vẽ tượng thần cụ thể |
| Chợ phiên (11) | **Bến chài**: 2 thuyền thúng neo, thúng hàng `C` trên ván | Dùng lại khuôn cầu tàu của c1_m7 nhưng rộng hơn |
| Trùm phụ (10) | Hồ Thuồng Luồng: bãi đá quanh hồ, cọc đáy gãy, lưới rách | Vật thể chỉ trang trí ở vòng ngoài, không thêm luật vào trận trùm |
| Phòng 19 | c1_m8 Lò Rèn Nguội (ưu tiên) | Dạy bằng hình ảnh "sắt nung" trước trùm |
| Trùm (20) | Cửa Biển: biển hàng 1–8 có sóng khắc gỗ lớn, 2 lò rèn `L` đỏ lửa ở góc dưới | Điểm nhấn lớn nhất chương |
| **Biến cố** (mới, tùy chọn) | Phòng 6–9 và 12–18, 1 lần mỗi lượt, xác suất 25%: **Triều cường** (mọi `t` dâng gấp đôi), **Đàn sứa** (đợt toàn quái bay), **Kho thuyền đắm** (+4 vò, rơi gấp đôi) | Hiện dải chữ 1,5 s khi vào. Biến cố không bao giờ giảm độ đọc của đạn (không sương mù, không tối) |

---

## 4. Bộ yếu tố riêng từng chương

### 4.1. Sáu kiểu vật thể dùng chung, mỗi chương một lớp vỏ

Luật không đổi theo chương (cùng một ký tự, cùng một đoạn code), chỉ đổi hình, âm thanh và tham số. Đây là "quy tắc sinh lặp lại": thêm chương mới không cần viết code vật thể mới.

| Kiểu (ký tự) | Chương 1 — Biển Ngư Tinh | Chương 2 — Đầm cáo Hồ Tinh (đêm Long Biên) | Chương 3 — Rừng thiêng Mộc Tinh |
|---|---|---|---|
| Che tạm, vỡ được `o` | Vò sành, thùng cá | Thúng tre, bù nhìn rơm | Gốc cây mục |
| Nổ hai phía `x` | **Vò dầu rái**: nổ lửa | **Đèn dầu đổ**: cỏ lau `^` quanh đó cháy lan 1 ô mỗi 0,5 s (tối đa 3 ô), ô cháy đỏ 3 s | **Nấm phấn**: mây độc bán kính 24 px trong 3 s (màu tím xanh như mây Nấm Độc) |
| Chặn đi, không chặn đạn `\|` | Cọc đáy | Hàng rào tre đan thưa, cọc bẫy | Rễ phụ cây đa buông xuống |
| Làm chậm `n` / `,` | Lưới chài, nước nông | Bùn đầm, ruộng ngập | Dây leo, suối cạn |
| Đổi theo thời gian `t` | **Thủy triều** lên–xuống | **Cống làng**: người chơi bắn vỡ cửa cống `=`, nước nông tràn một vùng định sẵn (quái cạn chậm 40%, người chơi +20% tốc đánh) | **Rễ trồi theo nhịp**: vạch nứt 0,8 s rồi rễ thành tường tạm 3 s |
| Thưởng phụ `z` | Sò tai tượng | **Lồng chim** cáo nhốt: bắn vỡ thả chim, +8 Long Khí | **Tổ ong mật**: bắn rơi, hồi 5% máu |
| Bẫy riêng chương | Nhím biển | **Bẫy kẹp thú** của thợ săn: ai đi bộ dẫm vào bị Trói 0,6 s và mất 6; Cáo Lửa lao trúng bị kẹp 1,5 s | **Chiêng rừng `G`** trên giá: tới gần thì Long Quân đánh (như trống), sóng âm đẩy lùi và choáng 1 s mọi quái trong 48 px, hồi 12 s |

### 4.2. Chương 1 — Biển Ngư Tinh

- **Tích**: Ngư Tinh mình dài, nuốt thuyền. Long Quân nung sắt ném vào miệng rồi chém làm ba khúc (*Tương truyền*, 03 §3.3).
- **Ba yếu tố chữ ký**: thủy triều (biển "thở"), dấu vết Ngư Tinh (thuyền bị cắn, bóng khổng lồ dưới nước), lò rèn và sắt nung (báo trước cách thắng trùm).
- **Điểm nhấn có sẵn**: mỏ neo gỉ, xác thuyền bị cắn, cầu tàu và thuyền thúng, rạn san hô vòng với ngọc trai (gợi Long Cung, quê mẹ Long Quân), hang ngầm có tia nắng, lò rèn nguội.
- **Bảng màu**: cát `#E3C98F`, ngọc `#3FB5A8`, biển `#1F6F8B`, biển sâu `#12395B`, bọt `#CDEFE7`. Nhấn bằng san hô `#D97A63` và đỏ son. Vách tối đồng `#4A3524` viền đen than.
- **Chuyển động nền**: sóng vảy cá, bọt bờ đứt quãng, bóng Ngư Tinh, bóng chim hải âu, cờ vải trên cọc.

### 4.3. Chương 2 — Đầm cáo Hồ Tinh (Long Biên, đêm)

- **Tích**: cáo chín đuôi ở hang đá phía tây Long Biên hóa người bắt dân. Long Quân **dâng nước phá hang**, chỗ đó thành Đầm Xác Cáo, sau là Hồ Tây (*Tương truyền*, 03 §4.3).
- **Ba yếu tố chữ ký**: **nước dâng do người chơi kích hoạt** (cống làng), dạy trước pha 3 Hồ Tinh; **lửa cáo và cỏ lau cháy lan**; **bẫy của dân làng** (bẫy kẹp, lồng chim) kể chuyện làng bị cáo quấy.
- **Điểm nhấn**: cổng làng tre, giếng làng, lò gạch cũ, vết chân cáo chín ngón trên bùn, cửa hang đá vôi có thạch nhũ, mặt đầm phản trăng.
- **Ánh sáng đêm có luật**: nền tối 0,6–0,7 với vũng sáng đèn lồng và trăng. Bóng tối không bao giờ che đạn hay báo trước (luật §3.5). Đốm lửa ma trơi trang trí dùng xanh bạc hà nhạt, **không** dùng xanh chanh.
- **Tránh**: không torii, không mặt nạ cáo Nhật (06 §4). Đình làng chỉ là phông nền, không phá được.

### 4.4. Chương 3 — Rừng thiêng Mộc Tinh

- **Tích**: cây cổ thụ nghìn năm thành tinh, bị tiếng chiêng trống đuổi chạy về tây nam (*Tương truyền*, ⚠ đối chiếu, 03 §5.3).
- **Ba yếu tố chữ ký**: **chiêng rừng** (đánh khi tới gần, dạy trước cơ chế 4 trống đồng của trùm), **rễ sống** (rễ trồi thành tường tạm, đổi hình phòng giữa trận), **độc rừng** (nấm phấn, dây leo).
- **Điểm nhấn**: bóng cây chiên đàn khổng lồ phía sau phòng (phông cảnh), ruộng bậc thang (điểm cao `h` cho Khỉ), cầu khỉ qua suối, thác nhỏ, cột đá khắc hoa văn Đông Sơn.
- **Ánh sáng**: tán rừng 0,8 với tia nắng xuyên lá, đom đóm và phấn hoa trôi chậm.
- **Tôn trọng**: trống đồng và chiêng là vật đặt trên giá, đánh bằng dùi, không bao giờ là ô sàn để giẫm (03 §1.4).

---

## 5. Tám sơ đồ mẫu chương 1

Ký hiệu: `#` vách · `~` nước sâu · `,` nước nông · `t` bãi triều · `|` cọc · `o` vò · `x` vò dầu rái · `z` sò tai tượng · `n` lưới · `^` gai · `s`/`b` điểm hiện đất/bay · `P` chỗ vào · `D` cửa.
Mỗi ảnh có sơ đồ kỹ thuật (vạch đỏ là đường bắn thẳng từ điểm hiện tới P lúc vào phòng; vòng xanh là vùng 48 px không hiện quái) và phác thảo không khí.
Phác thảo **không phải asset**: nó minh họa quy tắc §3.5 để họa sĩ-code làm tile thật.

Tổng quan: ![8 phòng](c1_tong_hop.png)

Đề xuất ghép vào 12 sơ đồ chương 1 (03 §3.1): m1 thay `c1_01` Bãi Cát, m2 thay Thuyền Đắm, m4 thay Lạch Nước, m5 thay Hang Ngầm, m6 thay Rạn San Hô, m7 thay Bến Chài.
m3 Cọc Đáy và m8 Lò Rèn Nguội là phòng mới, thay Đầm Muối và Mê Cung San Hô. Giữ lại và làm lại theo §3: Bãi Nhím Biển (thêm vò), Vũng Triều (thêm đá che, thêm `t`), Cột Đá (sửa khe 1 ô), Hai Hồ.
⚠ `c1_01` đang được kịch bản `co_ban`, `goc_da` và `test_core` dùng theo vị trí đá. Thay bằng m1 thì phải cập nhật các kịch bản đó, hoặc thêm m1 thành sơ đồ mới và giữ `c1_01` cho kiểm thử.

### 5.1. c1_m1 · Bãi Triều — cấp 1, phòng 1 và bể 2–4

![c1_m1](c1_m1_bai_trieu.png)

```
######DDD#######
##...........~~~
#..s........t~~~
#...........t~~~
#....##....tt~~~
#....##....tb~~~
#.s.........t~~~
#...........tt~~
#..o....s....t~~
#............t~~
#.........##.tb~
#..s......##.t~~
#............t~~
#....b.......tt~
#.............t~
#..##.........t~
#..##....s....t~
#.............t~
#.s..........tt~
#...........t~~~
#...........t~~~
#o..........tb~~
#...........t~~~
#...........t~~~
#.......P...t~~~
################
```
- **Hình bóng**: bờ biển cong. Mép phải là biển mở, đạn bay ra biển, Sứa Lửa hiện trên sóng (`b` trên `~`).
- **Cơ chế**: bãi triều dâng mỗi 14 s, dạy "nước nông làm chậm, đổi lại đánh nhanh" mà không phạt người mới, vì vùng chính vẫn khô. 3 vò dạy "bắn vỡ thì rơi vỏ sò".
- **Điểm nhấn**: mỏ neo khổng lồ gỉ (cũng là chỗ nấp); bóng Ngư Tinh lướt ngoài khơi, báo trước trùm ngay từ phòng 1.
- **Không** có `^` và `x` (luật `so_do_phong_1`).

### 5.2. c1_m2 · Thuyền Bị Nuốt — cấp 2, bể 2–4 và 6–9

![c1_m2](c1_m2_thuyen_bi_nuot.png)

```
######DDD#######
#..............#
#..s.......s...#
#..............#
#..##.......b..#
#..###.........#
#...###....x...#
#....###.......#
#.s...###....s.#
#......##......#
#..b...........#
#..........o...#
#.........##...#
#..x......###..#
#.........###..#
#.s.......##...#
#.......o...b..#
#..............#
#.....s....s...#
#..............#
#..o...........#
#..............#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: thân thuyền chéo bị cắn đứt làm hai khúc, vết răng ở khe giữa, cột buồm gãy.
- **Cơ chế**: khe cắn là cửa ải. Đi qua khe thì nhanh tới cửa nhưng bị bắn từ hai nửa phòng; vòng ngoài thì an toàn mà xa.
- **Combo**: 2 vò dầu rái đặt cạnh cụm điểm hiện. Người chơi đứng đúng chỗ thì tự ngắm nổ cả cụm (§3.4).
- **Quái gợi ý**: `uu_tien: {"tom_binh": 3}`.

### 5.3. c1_m3 · Cọc Đáy — cấp 2, bể 6–9 và 12–18

![c1_m3](c1_m3_coc_day.png)

```
######DDD#######
#..............#
#..s...b....s..#
#..............#
#..o........o..#
#..............#
#.s....nn....s.#
#......nn......#
#.....|nn|.....#
#.....|..|.....#
#..b.|....|.b..#
#....|....|....#
#...|......|...#
#.s.|..s...|.s.#
#..|........|..#
#..|........|..#
#......b.......#
#..............#
#.s..........s.#
#..............#
#..............#
#....o....o....#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: hàng cọc đáy hình phễu như nghề đóng đáy thật, miệng phễu quay xuống phía người chơi.
- **Cơ chế**: cọc chặn chân nhưng không chặn đạn. Đứng sau cọc thì an toàn với Cá Kiếm và Ốc nhưng vẫn phải né Tôm. Đây là kiểu chỗ nấp chưa có trong game.
- **Kỹ năng ẩn**: Cá Kiếm húc vào cọc thì choáng 0,8 s. Người chơi tự khám phá cách dụ nó.
- **Lối tắt có giá**: đầu phễu là lưới chài (chậm 40%), đường thẳng nhất tới cửa nhưng chậm.
- **Quái gợi ý**: `uu_tien: {"ca_kiem": 3}`.

### 5.4. c1_m4 · Lạch Triều — cấp 2, bể 2–4, 6–9 và 12–18

![c1_m4](c1_m4_lach_trieu.png)

```
######DDD#######
#..............#
#..s...b....s..#
#..............#
#.....o..o.....#
#.s..........s.#
#..............#
#..##..s...##..#
#..............#
#.tttttttttttt.#
#tttttttttttttt#
#~~...~~~~...~~#
#~~...~~b~...~~#
#~~...~~~~...~~#
#tttttttttttttt#
#.tt.z.tt.z.tt.#
#..............#
#.s....s.....s.#
#..............#
#...o......o...#
#..............#
#..............#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: một lạch nước ngang chia đôi phòng, 2 cầu đá rộng 3 ô.
- **Cơ chế**: "chờ triều". Triều rút thì băng qua nhanh; triều lên thì hai bờ thành bãi lầy (chậm nhưng đánh nhanh).
  Quái bò phải dồn qua 2 cầu, thành điểm nghẽn để bắn. Đạn bay ngang qua lạch.
- **Thưởng**: 2 sò tai tượng ở bờ dưới, cho người dám đứng sát lạch.
- **Quái gợi ý**: `gioi_han: {"ca_kiem": 1}`, Cá Kiếm không hiện trên cầu (như c1_04 hiện tại).

### 5.5. c1_m5 · Hang Ngầm — cấp 2, bể 6–9 và 12–18 (sàn đá hang, tối 0,55)

![c1_m5](c1_m5_hang_ngam.png)

```
######DDD#######
###..........###
##..s.....s...##
#......b.......#
#..s........s..#
#..............#
##............##
###....##....###
####........####
#####..s...#####
#####......#####
####........####
###..........###
##.s.......b..##
#......##......#
#..............#
#.s..........s.#
##............##
###...s....s.###
##............##
#..............#
#..............#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: đồng hồ cát, rộng – eo 6 ô – rộng, vách đá lởm chởm.
- **Cơ chế**: hình dạng phòng tự kể nhịp: sảnh dưới an toàn → eo hẹp căng thẳng → sảnh trên có cửa. Quái đi bộ bị dồn qua eo, nên kỹ năng xuyên và nảy phát huy ở đây.
- **Điểm nhấn**: 3 tia nắng xuyên khe đá rọi đúng eo, biến eo thành "sân khấu" của phòng. Phòng duy nhất chương 1 có nền tối, giúp bể phòng đa dạng về ánh sáng.
- **Quái gợi ý**: `gioi_han: {"ca_kiem": 1}` (như c1_05).

### 5.6. c1_m6 · Vòng San Hô — cấp 2, bể 6–9 và 12–18

![c1_m6](c1_m6_vong_san_ho.png)

```
######DDD#######
#..............#
#..s...b....s..#
#..............#
#.s..........s.#
#..............#
#..###....###..#
#..#........#..#
#..#........#..#
#......~~......#
#.s...~~~~...s.#
#.....~~b~.....#
#......~~......#
#..#........#..#
#..#........#..#
#..###....###..#
#..............#
#.s....b.....s.#
#..............#
#..............#
#..............#
#..............#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: rạn san hô vòng (atoll) có 4 cửa, giữa là đầm có ngọc trai phát sáng.
- **Cơ chế**: chạy vòng quanh đầm để thả diều (kiting) kinh điển. 4 góc rạn che đạn từ ngoài, còn đầm thì trong suốt với đạn: bắn xuyên qua được, bị bắn xuyên qua cũng được.
  4 cửa rạn là 4 lựa chọn thoát.
- **Điểm nhấn**: ngọc trai giữa đầm gợi Long Cung (Long Quân là con Long Nữ).
- **Quái gợi ý**: `uu_tien: {"sua_lua": {"trong_so": 3, "diem": "b"}}`.

### 5.7. c1_m7 · Bến Chài — cấp 3, bể 12–18

![c1_m7](c1_m7_ben_chai.png)

```
~~~~~#DDD#~~~~~~
~~~~~......~~~~~
~~~~~.s..s.~~~~~
~~~~~......~~~~~
~~b~~......~~b~~
~~~~~......~~~~~
~....x.........~
~.s..........s.~
~..............~
~~~~~~....~~~~~~
~~~b~~....~~b~~~
~~~~~~.s..~~~~~~
~~~~~~....~~~~~~
~~~~~~....~~~~~~
~~~~~~....~~~~~~
~..............~
~.s......o...s.~
~..............~
~~~~......~~~~~~
~~~~o....o~~~~~~
~~~...........~~
~~~..o........~~
~~~...........~~
~~~...........~~
~~~.....P.....~~
################
```
- **Hình bóng**: cầu tàu hình chữ thập kép giữa biển; gần nửa phòng là nước. Không phòng nào khác trông như thế này.
- **Cơ chế**: quái bò chỉ đi trên ván cầu nên dồn hàng, dễ xuyên. Sứa Lửa lượn trên sóng bắn vào. Áp lực đến từ hai lớp, đất và bay.
- **Điểm nhấn**: thuyền thúng neo; bóng Ngư Tinh khổng lồ lướt dưới cầu mỗi khoảng 20 s (chỉ là hình), gây rợn trước trùm.
- **Lưu ý thiết kế**: cầu ngang chỉ cao 3 ô nên không đặt vật chặn trên đó (sẽ tạo khe 1 ô, bộ kiểm bắt được). Vật che đặt ở chỗ cầu rộng.
  64% điểm hiện thấy P lúc vào, gần trần 75%, vì vậy phòng xếp cấp 3 và không vào bể 2–4.
- **Quái gợi ý**: `uu_tien: {"sua_lua": {"trong_so": 3, "diem": "b"}}`, `gioi_han: {"cua_da": 1}`.

### 5.8. c1_m8 · Lò Rèn Nguội — cấp 3, bể 16–19, ưu tiên phòng 19 (sàn tro, tối 0,72)

![c1_m8](c1_m8_lo_ren_nguoi.png)

```
######DDD#######
#..............#
#..s...b....s..#
#..............#
#..###....###..#
#..###.^^.###..#
#..x........x..#
#......s.......#
#.s..........s.#
#.....####.....#
#..b..####..b..#
#......^^......#
#..............#
#..o.s....s.o..#
#..............#
#..^..##..##..^#
#.....##..##...#
#.s..........s.#
#..............#
#....x....x....#
#..............#
#..............#
#..............#
#..............#
#.......P......#
################
```
- **Hình bóng**: xưởng rèn bỏ hoang: 2 lò gạch đỏ ở trên, đe lớn ở giữa, than hồng rải rác.
- **Cơ chế**: 4 vò dầu rái cộng than hồng (gai, quái cũng dính) tạo phòng "phản ứng dây chuyền", hợp với phòng tinh anh 19, nơi quái đông và trâu. Đe giữa phòng là chỗ chặn đạn tốt nhất phòng nhưng nằm giữa than hồng: chỗ nấp có giá.
- **Báo trước trùm**: lò, đe, khối sắt đỏ trên đe. Đúng những thứ người chơi sẽ dùng ném vào miệng Ngư Tinh ở phòng 20.
- **Ánh sáng**: vũng sáng ấm quanh lò và than, phần còn lại tối 0,72.

---

## 6. Dữ liệu và code cần thêm (cho luồng lập trình, khi duyệt)

**Ký tự lưới mới** (thêm vào `Grid.CHAR_TILE`; enum loại ô **thêm vào cuối, sau `MARKET`**, vì thứ tự nằm trong băm trạng thái):

| Ký tự | Enum đề xuất | Chặn đi | Chặn đạn | Trạng thái động |
|---|---|---|---|---|
| `o` | `CRATE` | có | có | Máu theo ô (`PackedByteArray`); vỡ thì thành `FLOOR` |
| `x` | `OIL_JAR` | có | có | Máu theo ô, đồng hồ cháy |
| `\|` | `STAKE` | có | không | — |
| `n` | `NET` | không (chậm) | không | Xé thì thành `FLOOR` |
| `t` | `TIDE` | không (chậm khi dâng) | không | Pha triều chung cho phòng |
| `z` | `CLAM` | có | có | Đồng hồ mở/khép, cờ "đã nhả" |

Mọi trạng thái động nằm trong `World` và băm trạng thái (07 §9.2). Lưu đầu phòng (04 §8) đặt lại toàn bộ, nên không cần lưu giữa phòng.
`b` đặt trên `~` vẫn dùng `Grid._water_point` như hiện tại.

**Trường JSON mới** của `assets/data/phong/<id>.json` (đã có trong `mau_phong_c1.json`):
`"cap": 1–3`, `"yeu_to": ["trieu","vo",…]`, `"diem_nhan": [{"loai","x","y","w","h"}]` (view vẽ chồng; không có luật),
`"san": "cat|hang|tro|…"` (bộ tile sàn), `"toi": 0.5–1.0` (độ tối lớp nền), `"trieu": {"chu_ky": 14, "kho": 8, "bao_truoc": 1.0}` (tùy chọn).
`chuong.json` thêm `yeu_to_tu_phong`. Ở `ngan_sach.json` hoặc file mới `vat_the.json`: số liệu §3.4.

**Test bổ sung cho `test_phong.gd`**: chuyển các luật bắt buộc trong `kiem_phong.py` sang GDScript:
viền gồm `#`/`~`/`D`; liên thông khi vật vỡ được còn nguyên; quái to đi được; không ngõ cụt và không khe 1 ô; bãi né 5 × 5; vùng vào phòng; vật nổ cách P ≥ 4 ô.
Hai luật đầu đã có một phần; viền `~` là luật nới ra.

---

## 7. Kiểm tính khả thi

### 7.1. Bộ kiểm làm gì

`kiem_phong.py` đọc lưới và tính:

| Khóa | Bắt buộc | Nội dung |
|---|---|---|
| `kich_thuoc`, `vien`, `cua_P` | ✓ | 16 × 26; viền chỉ gồm `#`, `~`, `D`; cửa 3 ô liền ở hàng 0; đúng một P |
| `lien_thong` | ✓ | BFS từ P tới mọi ô đi được và tới ô dưới cửa (vật vỡ được tính là còn nguyên) |
| `diem_hien` | ✓ | ≥ 8 điểm `s`/`b`, cách P ≥ 48 px, `s` không đặt trên gai |
| `quai_to_di_duoc` | ✓ | Mọi `s` nối với P qua các ô thuộc ít nhất một khối 2 × 2 đi được (Cua Đá hb 8) |
| `goc_chet` | ✓ | Không ô nào chỉ có ≤ 1 ô kề đi được; không ô nào bị chặn cả hai phía trên một trục |
| `bai_ne` | ✓ | ≥ 1 khối 5 × 5 toàn sàn sạch ở hàng < 19 |
| `vung_vao` | ✓ | 5 × 3 quanh P sạch; vật nổ cách P ≥ 4 ô |
| `truong_dong` | ✓ | Quái đi bộ theo trường dòng BFS (đề xuất §7.3), mô phỏng liên tục với va chạm tròn bán kính 8: 0% cặp không tới được |
| `che_chan`, `ban_thang_dau_phong`, `o_cham` | chỉ báo | Như §3.6 |
| `lai_thang_cham`, `lai_thang_ban` | chỉ báo | Mô phỏng AI hiện tại (`move_first_free`: thử hướng tới người chơi, lệch ±45° và ±90°, trượt theo tường) |

Phần mô phỏng AI lấy mẫu mọi điểm `s` × mọi chỗ người chơi cách nhau 3 ô (khoảng 40 chỗ), mỗi cặp đi tối đa 2.100 px.
Đây là ước lượng gần đúng của code Godot (bước 3 px, không có đẩy nhau giữa quái), dùng để so sánh tương đối, không phải con số chính xác.

### 7.2. Kết quả

8 phòng mẫu:

| Sơ đồ | Luật bắt buộc | Che chắn | Thấy P lúc vào | Sàn chậm | AI hiện tại: cận chiến kẹt | AI hiện tại: không bắn được | Trường dòng: kẹt |
|---|---|---|---|---|---|---|---|
| c1_m1 Bãi Triều | 10/10 | 46% | 70% | 9% | 7,2% | 7,2% | **0%** |
| c1_m2 Thuyền Bị Nuốt | 10/10 | 58% | 60% | 0% | 23,6% | 23,6% | **0%** |
| c1_m3 Cọc Đáy | 10/10 | 30% | 62% | 2% | 29,7% | 11,4% | **0%** |
| c1_m4 Lạch Triều | 10/10 | 54% | 40% | 15% | 22,9% | 17,9% | **0%** |
| c1_m5 Hang Ngầm | 10/10 | 61% | 67% | 0% | 15,7% | 15,7% | **0%** |
| c1_m6 Vòng San Hô | 10/10 | 52% | 45% | 0% | 27,9% | 23,4% | **0%** |
| c1_m7 Bến Chài | 10/10 | 39% | 64% | 0% | 26,5% | 10,9% | **0%** |
| c1_m8 Lò Rèn Nguội | 10/10 | 70% | 33% | 0% | 16,3% | 16,3% | **0%** |

8 sơ đồ đang có trong `assets/data/phong/` (mốc so sánh, `python3 kiem_phong.py --hien-tai`):

| Sơ đồ | Luật bắt buộc | Che chắn | Thấy P lúc vào | AI hiện tại: cận chiến kẹt | Trường dòng: kẹt |
|---|---|---|---|---|---|
| c1_01 | 10/10 | 33% | 75% | 4,2% | 0% |
| c1_02 | 10/10 | 40% | 45% | 5,7% | 0% |
| c1_03 | 10/10 | 51% | 43% | **33,9%** | 0% |
| c1_04 | 10/10 | 45% | 64% | 14,3% | 0% |
| c1_05 | **9/10**: 4 hốc ngõ cụt 1 ô | 47% | **100%** | 0% | 0% |
| c1_06 | 10/10 | **17%** | 69% | 2,0% | 0% |
| c1_07 | 10/10 | **0%** | **100%** | 8,9% | 0% |
| c1_08 | **8/10**: khe 1 ô dọc hai mép, không bãi né 5 × 5 | 85% | 23% | 11,8% | 0% |

### 7.3. Phát hiện: AI lái thẳng không đủ cho phòng có hình dạng

Quái đi bộ hiện chỉ dùng `AIKit.move_first_free`, tức là tham lam cục bộ. Sau một vật cản lõm (thân thuyền chéo, vòng san hô, phễu cọc) quái đứng yên mãi.
Hậu quả là phòng tự dễ đi (quái không tới), thời gian phòng dài ra, và bot cân bằng đo sai. Lỗi này **đã có** ở c1_03 hiện tại (34%).

**Đề xuất cho luồng lập trình** (không sửa code trong đợt này):
- `Grid.flow_to(cell, flying)`: BFS 4 hướng từ ô người chơi trên 416 ô, dựng lại khi người chơi đổi ô hoặc mỗi 15 bước (0,25 s), dùng chung cho mọi quái đi bộ trong phòng.
  Chi phí ô: sàn 1, nước nông, lưới và bãi triều đang dâng 2, gai 6. Quái nhắm tâm ô kề có giá trị nhỏ nhất; chỉ đi chéo khi hai ô cạnh đều trống.
  Chi phí dưới 0,05 ms mỗi lần, trong ngân sách < 0,5 ms mỗi bước (07 §8). Tất định, vì chỉ dùng số nguyên trên lưới.
- Quái bắn (`ban_thang`): khi không có đường bắn thì đi theo trường dòng **đa nguồn** tới các ô có đường bắn tới người chơi ở khoảng cách 64–120 px, thay vì chỉ lách sang ngang.
- Quái lao hoặc húc (Cá Kiếm, Ốc Con, Cáo Lửa) giữ đường thẳng như cũ: chính việc chúng không vòng là thứ cho người chơi dụ chúng vào cọc và gai.
- Sau khi có trường dòng, chạy lại `mo_phong.gd` 100 lượt mỗi chương và thêm chỉ số **theo sơ đồ**: sát thương nhận và thời gian phòng trung vị.
  Mỗi sơ đồ phải nằm trong ±30% trung vị của bể (02 §13); sơ đồ lệch thì đổi `cap` hoặc sửa lưới.

### 7.4. Bot

`BotBrain` đi tới cửa bằng `Grid.find_path` (BFS), nên chạy được trên mọi sơ đồ liên thông. Ba điểm cần chú ý khi làm vật thể mới:
1. Bot chấm điểm nguy hiểm phải biết vòng nổ của vò dầu (là `Telegraph` loại vòng, bot đã đọc được) và bãi triều sắp dâng (thêm `Telegraph` loại dải khi bọt báo trước).
2. Phạt sát tường của bot nên tính cả `~` và `|`, nếu không bot sẽ "nấp" sau cọc trong khi cọc không chặn đạn.
3. Cầu tàu hẹp 3 ô (c1_m7) là nơi bot 16 hướng dễ chết nhất. Nếu bot `trung_binh` chết ở đây cao hơn 1,5 lần trung bình thì nới cầu lên 4 ô.

---

## 8. Việc tiếp theo

| # | Việc | Ai |
|---|---|---|
| 1 | Trường dòng BFS cho quái đi bộ (§7.3), chạy lại test và bot | Lập trình |
| 2 | Chủ dự án duyệt hướng: 8 phác thảo, 6 kiểu vật thể, viền `~`, phông cảnh màn dư | Chủ dự án |
| 3 | Thêm 6 loại ô, luật §3.4, tự ngắm vật thể, `diem_nhan`, `san`, `toi` vào data và view | Lập trình |
| 4 | Bộ tile sàn theo `san`, viền theo ngữ cảnh, hình vật thể, điểm nhấn: sinh bằng code theo quy tắc §3.5 | Mỹ thuật (code) |
| 5 | Viết đủ 12 sơ đồ chương 1 theo §5 rồi chạy `kiem_phong.py`; sau đó làm chương 2 và 3 theo §4 | Thiết kế màn |
| 6 | Port luật bắt buộc của `kiem_phong.py` sang `test_phong.gd` | Lập trình |
