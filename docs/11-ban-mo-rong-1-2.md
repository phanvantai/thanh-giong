# 11 — Bản mở rộng 1.2 "Ngựa sắt": biên bản thiết kế (04/11/2026)

Chủ dự án chọn **chương 5 Thánh Gióng**, có **công tắc beta riêng** (`"beta": "1.2"`, xem docs/10 §11). Ba agent đề xuất độc lập rồi phản biện chéo một vòng, như lần 1.1: game-designer, narrative-director, lead-programmer. Trưởng nhóm chốt.

## 1. Đối chiếu nguồn (trưởng nhóm tải ngày 04/11/2026)

### N1 — LNCQ *Đổng Thiên Vương truyện*

Nguồn: Wikisource zh `嶺南摭怪/董天王傳`, bản raw.

- **Long Quân báo trước.** Hùng Vương lập đàn cầu Long Quân. Một ông lão hiện ra, báo ba năm nữa giặc tới và dặn tìm người tài: 「三年之後，北賊將來……若得其人，賊可平矣」. Nói xong ông bay lên, 「乃知其龍君也」. Đây là chỗ nối có nguồn với các chương trước.
- **Cậu bé ba tuổi.** Ở làng Đổng, huyện Tiên Du, có cậu bé ba tuổi chưa biết nói. Nghe tin sứ giả tới, cậu cất tiếng 「母呼使者來！」.
- **Đồ sắt.** Vua cho đúc ngựa, gươm và nón bằng sắt: 「煉成鐵馬、劍、笠」. **LNCQ không có roi sắt, không có tre ngà.**
- **Lớn bổng.** 「兒身驟大」. Xóm giềng góp cơm rượu nuôi cậu. Áo không đủ che thì lấy hoa lau che thân.
- **Ra trận.** Giặc kéo tới chân núi Trâu Sơn, Vũ Ninh: 「武寧鄒山」. Cậu duỗi chân đứng dậy, hắt hơi liền mười mấy tiếng, tuốt gươm hô 「我是天將！」.
- **Kết trận.** 「賊眾奔走，餘黨皆羅拜……皆來降服」: giặc tan chạy, kẻ còn lại quỳ lạy xin hàng.
- **Về trời.** Ở núi Sóc, Gióng cởi áo, cưỡi ngựa lên trời: 「朔山，乃脫衣騎馬升天」, ngày mồng 9 tháng 4. Vua tôn là 扶董天王 (Phù Đổng Thiên Vương). Lý Thái Tổ phong 沖天神王 (Xung Thiên Thần Vương).

Những câu **không đưa vào game**:

- 「缺朝覲之禮」: Hùng Vương thiếu lễ triều kiến. Câu này đặt Văn Lang vào thế chư hầu.
- 「殷王死陣前」: vua Ân chết trước trận. Không đưa cả cảnh lẫn chữ.
- Hai chữ 北兵 / 北賊.

### N7 — bản kể phổ biến

Nguồn: Nguyễn Đổng Chi, *Kho tàng truyện cổ tích Việt Nam*. Trưởng nhóm đọc qua bản chép trong vi.wikipedia "Thánh Gióng" (mục "Ghi chép của Nguyễn Đổng Chi").

Các chi tiết lấy từ bản này:

- Bà mẹ ướm vết chân, có mang.
- Mẹ thổi cơm, Gióng ăn nồi nào hết nồi ấy.
- Gióng vươn vai, hô 「Ta là tướng nhà Trời!」.
- Ngựa sắt phun lửa.
- Gióng nhổ tre quật giặc. Tre bị lửa cháy thành **tre đằng ngà**.
- Làng Cháy; ao tròn là vết chân ngựa.

Bản này **không** có roi sắt gãy.

## 2. Quyết định chốt

| # | Vấn đề | Chốt | Lý do |
|---|---|---|---|
| 1 | Tên | Chương 5 **Vũ Ninh** (vi = en, như Long Biên). Bản mở rộng **Ngựa sắt** / *The Iron Horse*. Công tắc `beta: "1.2"` | 武寧鄒山 có trong N1 |
| 2 | Ai chơi | **Thánh Gióng** chơi được (`thanh_giong`, nhãn `tuong_truyen`). Mọi chiêu của Gióng gắn `sang_tao`. Không cho Long Quân chơi chương 5 | Trong N1, Long Quân không đánh giặc Ân |
| 3 | Lõi Gióng | **Vỏ mới, lõi rồng.** Tuyệt chiêu **Ngựa Sắt** dùng **đúng** cơ chế Hóa Rồng: `kieu` rồng, cùng số, cùng băm. View vẽ ngựa sắt và vệt lửa thay chuỗi rồng. `is_au_co()` trả false, nên không phải đổi ~15 chỗ đang gọi nó | Chi phí giảm từ 5–8 ngày còn 1–2 ngày. Ngựa phun lửa theo N7 |
| 4 | Số của Gióng | Máu 80, tốc 84, hitbox 4, đệm "Né!" 6. Nội tại **Lớn Bổng**: mỗi phòng chiến đấu xong được +2 máu tối đa và hồi 2, trần +30 (96 ở phòng 10, 110 ở phòng 20). Lớn Bổng vào `hash_parts` **chỉ khi chơi Gióng** | 「兒身驟大」 (N1) |
| 5 | Thua | Gióng **mờ dần thành mực**, màn kết quả ghi "Trận chưa thành". Không có cảnh ngã hay chết | Gióng là Thánh |
| 6 | Kẻ thù | **Không đánh người trên màn.** Quân Ân chỉ hiện trong tranh, vẽ bằng bóng không mặt; trong tranh giặc tan chạy và quỳ hàng như N1. Kẻ thù trên màn là **yêu vật sinh từ khói lửa binh đao**, tất cả `sang_tao`, tên không có chữ "Ân" (§3) | Game tên *Trừ Yêu*. N1 kết bằng hàng phục, không đổ máu |
| 7 | Trùm phụ (phòng 10) | **Châu Chấu Chúa** `chau_chau_chua` theo khuôn `cao_ba_duoi.gd`. Máu 2.000, Ác Mộng 3.200. Đòn: vồ 26 (báo 0,8 s); gọi bầy Châu Chấu Lửa; quạt 7 viên, mỗi viên 14 | Dùng lại AI đã có |
| 8 | Trùm (phòng 20) | **Yêu Khói Binh** `yeu_khoi_binh`, dùng bố cục `c3_tru` (4 ô `T` thành **4 bụi tre**) và logic Chum mực của Giao Long (`bot_goal`). Máu khởi điểm 6.000, Ác Mộng 9.600; bot sẽ chỉnh. Hết máu thì trùm tan thành khói | Tre ngà lấy từ N7. Cơ chế là `sang_tao` |
| 9 | Cơ chế trùm | Pha 1 "Gươm sắt" (劍, N1): không có giáp. Từ pha 2 khói dày, trùm chỉ nhận ×0,5. Tới bụi tre đang sáng (≤ 18 px) là **nhổ tre**, được **Tre Ngà** 7 s, trong lúc đó trùm nhận ×1,5. Mỗi lúc chỉ 1 bụi sáng; bụi kế sáng sau 12 s (pha 3: 8 s). Bụi tre là ô chặn đi, không bao giờ bị phá. Pha 3 có câu "Ta là Thiên Tướng!" (我是天將, N1). Sự kiện mới: `TRE_NGA_TAKEN` | Bám tích, bot đã biết đi tới mục tiêu |
| 10 | Mở khóa | Chương 5 mở khi thắng **chương có nội dung liền trước** (chương 4 nếu 1.1 bật, chương 3 nếu tắt) **hoặc** khi đã thắng chương 5. Ác Mộng chương 5 mở khi thắng chương 5. Thử thách ngày vẫn dùng `1 + seed % 3`. Thẻ vẫn ghi "V" kể cả khi 1.1 tắt | Hai bản bật/tắt độc lập |
| 11 | Sơ đồ / APK | 10 sơ đồ `c5_01`–`c5_10` dùng lại bố cục và nền **c1** (ban ngày), nhuộm ấm. Không dùng nền c2 vì shader chỉ làm tối, không làm sáng được. `c5_phu` mượn một nền có sẵn. **`c5_tru` vẽ nền mới** (khoảng +2,5 MB), vì nền `c3_tru` có vẽ sẵn rễ Mộc Tinh. Tổng mục tiêu ≤ +8 MB pck | AAB còn dư khoảng 10 MB |
| 12 | Truyện | Tranh `t13_ong_lao`, `t14_cau_be`, `t15_thien_tuong`, `t16_nui_soc` (`tuong_truyen`) và thẻ `ket_3` (`sang_tao`). Chuỗi `truoc_chuong_5` = t13 → t14; chuỗi `thang_chuong_5` = t15 → t16 → `ket_3`. Tranh không nhắc vũ khí | Chữ tranh ở §4 |
| 13 | Thư Tịch | **5 trang văn hóa** (`tuong_truyen`): `van_hoa_thanh_giong`, `van_hoa_ngua_sat`, `van_hoa_tre_nga`, `van_hoa_giac_an`, `van_hoa_den_giong`. Trang tre ngà ghi rõ: LNCQ chép gươm; tre ngà là của bản kể phổ biến. Trang giặc Ân chốt: "đây là truyền thuyết, không phải sử chép". **7 trang `sang_tao`**: `trum_yeu_khoi_binh`, `trum_phu_chau_chau_chua` và 5 trang `quai_*` | — |
| 14 | Thành tựu | tt29 thắng chương 5; tt30 thắng chương 5 Ác Mộng; tt31 nhổ Tre Ngà 3 lần trong một lượt | Như tt26–tt28 |
| 15 | Từ cấm | **Quét toàn bộ chữ, khớp cả từ:** "người Tàu", "giặc Tàu", "bọn Tàu", "quân Tàu", "Ba Tàu", "Khựa", "Chệt", "Chink", "Gióng chết", "Gióng tử trận", "Gióng ngã xuống", "Gióng dies", "Gióng died", 北賊, 北兵. **Chỉ quét chữ của chương 5** (mục mang `beta: "1.2"`): "Tàu" đứng một mình, "Trung Quốc", "Trung Hoa", "China", "Chinese", "Shang", "Yin", "phương Bắc", "North", "northern", "tàn sát", "chết như rạ" | "Trung Hoa" và "Chinese" đang có chính đáng ở trang ốc tiền và trang mở đầu |
| 16 | Luật hình | Hùng Vương và sứ giả chỉ là bóng. Dân làng không gặp nguy. Đền Gióng và núi Sóc không bao giờ là phòng đánh. Cảnh bay về trời phải sáng, không được giống cảnh chết. Ngựa sắt không bao giờ bị thương. Ngựa, tre, người, mẹ Gióng không bao giờ là địch | — |
| 17 | Nhạc | Một bản `nh_c5` sinh bằng `tools/sinh_am`. Chưa có thì tạm dùng `nh_c1` | Không chặn bản |

## 3. Quái chương 5

Tất cả gắn nhãn `sang_tao`, chỉ dùng AI có sẵn. Số là khởi điểm, bot sẽ chỉnh; tính ở phòng 1. Hệ số vỏ sò `he_so_so` 2,4.

| id | Tên vi / en | AI | Máu | Chạm / Đạn | Hành vi |
|---|---|---|---|---|---|
| `loc_lua` | Lốc Lửa / Fire Whirl | `huc` | 80 | 22, chỉ khi lao / — | Vạch báo 0,6 s rồi lao. Có `chi_cham_khi_huc` |
| `bu_nhin_rom` | Bù Nhìn Rơm / Straw Effigy | `tach` | 84 | 12 / — | Chết thì bung ra 2 `rom_chay` (Rơm Cháy / Burning Straw: máu 15, chạm 6, AI `lao`) |
| `chau_chau_lua` | Châu Chấu Lửa / Fire Locust | `bay`, vòng quanh | 19 | 12 / — | Bầy 3, nháy báo 0,45 s rồi lao. Không tính vào trần quái |
| `qua_khoi` | Quạ Khói / Smoke Crow | `bay` + `ban_toa` | 45 | 10 / 14 | Đậu lại rồi bắn tỏa |
| `moi_dat` | Mối Đất / Earth Termite | AI chui đất có sẵn (như Rễ Quỷ chương 3) | 70 | — / 25 khi trồi | Vòng đỏ dưới chân báo ≥ 0,6 s rồi trồi lên |

## 4. Chữ tranh

| id | vi | en | Nguồn |
|---|---|---|---|
| `t13_ong_lao` | Vua Hùng lập đàn cầu Long Quân. Một ông lão hiện ra báo: ba năm nữa giặc tới, hãy tìm người tài. Nói xong bay lên trời — ấy là Long Quân. | King Hùng prayed to the Dragon Lord. An old man appeared: in three years raiders would come; find someone gifted. Then he rose into the sky — it was Long Quân. | N1 |
| `t14_cau_be` | Ở làng Đổng có cậu bé lên ba chưa biết nói. Nghe sứ giả tới, cậu bỗng cất tiếng: "Mẹ gọi sứ giả vào!" Vua đúc ngựa sắt, nón sắt; xóm giềng góp cơm nuôi cậu lớn bổng. | In Đổng village a three-year-old had never spoken. Hearing of the envoy, he cried: "Mother, call the envoy in!" The king cast an iron horse and an iron hat; the neighbours fed the boy until he grew tall at once. | N1 (+ N7: góp cơm) |
| `t15_thien_tuong` | Giặc kéo tới chân núi Trâu Sơn. Cậu vươn mình đứng dậy, hô: "Ta là Thiên Tướng!", cưỡi ngựa sắt xông lên. Giặc tan chạy, kẻ còn lại quỳ xin hàng. | Raiders reached Mount Trâu Sơn. The boy rose to his full height — "I am a heavenly general!" — and charged on the iron horse. The raiders fled; the rest knelt and surrendered. | N1 |
| `t16_nui_soc` | Tới núi Sóc, Gióng cởi áo, cưỡi ngựa bay về trời. Vua nhớ công, tôn là Phù Đổng Thiên Vương, lập đền thờ ở quê nhà. | At Mount Sóc, Gióng took off his tunic and rode his horse up into the sky. The king honoured him as Phù Đổng Thiên Vương and built a shrine in his home village. | N1 |
| `ket_3` | Truyện Thánh Gióng xin dừng ở đây. | Here the tale of Saint Gióng pauses. | `sang_tao` |

Chữ phải vừa khung tranh 4 dòng (test `test_truyen`). Câu nào dài quá thì rút gọn nhưng giữ nguồn.

## 5. Chia việc code

Như 1.1: mỗi agent một worktree. Hai bài học từ 1.1:

- Commit `wip:` mỗi khi test lọc chạy xanh, mỗi commit không quá khoảng 6 file.
- Đầu file test ghi dòng "Trạng thái" để agent sau biết đang dở chỗ nào.

| Agent | Sở hữu | Test |
|---|---|---|
| **A — Chương 5** | Hàng 5 trong `chuong.json` (`beta: "1.2"`); `phong/c5_*`; nền `c5_tru`; `quai.json`, `ngan_sach.json`, `vat_the.json` (chỉ thêm); `trum/chau_chau_chua.json`, `trum/yeu_khoi_binh.json`; `src/core/boss/chau_chau_chua.gd`, `yeu_khoi_binh.gd`; `Events.TRE_NGA_TAKEN`; `meo.json`; hình quái/trùm c5 (vẽ thật, `kg_quai_c5.py`, `kg_trum_c5.py`); khóa dịch `quai.*`, `trum.*`, `don.*`, `ch5.*`; `tools/kiem_du_lieu.gd` (từ cấm §2 #15) | `test_chuong_5`, `test_trum_c5` |
| **B — Thánh Gióng** | `nhan_vat.theo_chuong {"5": "thanh_giong"}` + bảng chỉ số trong `nguoi_choi.json`; `run_state.gd` (nhận `thanh_giong`); `player.gd` (Lớn Bổng); `world.gd`; `src/view/*`: hình Gióng, ngựa sắt khi tuyệt chiêu, mờ thành mực khi thua, bụi tre và Tre Ngà, `props_chapter` đọc `vat_the.json`; `kg_nhan_vat.py` (`--thanh-giong`); khóa dịch `thanh_giong.*` | `test_thanh_giong` (băm Long Quân và Âu Cơ không đổi) |
| **C — Tích hợp** | `src/ui/*`: `CARD_REUSE[5]`, `subtitle_key`, chữ "Trận chưa thành", tên tuyệt chiêu NGỰA SẮT; `src/meta/*`: ENDINGS `thang_chuong_5 → ket_3`, mở chương 5 khi đã thắng chương 5; `truyen.json` + hình tranh t13–t16; `thu_tich.json` (12 trang); `thanh_tuu.json` (tt29–tt31); `localization`; `docs/nghien-cuu/doi-chieu-lncq.md` §11; `src/bot/*` + `tools/mo_phong.gd --nhan-vat=` | `test_mo_khoa_c5`, test truyện, Thư Tịch, thành tựu, ngôn ngữ |

Mọi mục dữ liệu mới đều mang `"beta": "1.2"`. Không ai sửa `props.gd`, `room_runner.gd`, `src/monetization/`.

Thứ tự công việc: A, B, C song song → hợp nhất → chạy `phat_lai` (băm c1–c4 không đổi) → bot học bụi tre → cân bằng → chạy toàn bộ test.

## 6. Tiêu chí xong

1. `run_tests` báo 0 lỗi; `phat_lai` khớp hết. Tắt 1.2 thì game giống hệt khi chưa có 1.2. Tắt cả 1.1 lẫn 1.2 thì giống 1.0.
2. Bot `trung_binh` + `giua_game`: thắng chương 5 trong khoảng 25–35%; phòng chết trung vị 11–14; trùm phụ 45–75 s; trùm 90–150 s; Tre Ngà trung vị ≥ 3 lần/trận. Bot `hoan_hao` chết 0 lần. Ác Mộng với `day_du`: thắng 30–45%.
3. Không thiếu khóa dịch nào; không có từ cấm (§2 #15); không mục nào để `chua_doi_chieu`.
4. Hình trên Pixel 3 và AAB ≤ 150 MB: **NOT ASSESSED** cho tới khi chủ dự án chơi thử.
