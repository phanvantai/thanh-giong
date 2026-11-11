# 10 — Bản mở rộng 1.1 "Bọc trăm trứng": biên bản thiết kế (04/11/2026)

Thành phần: 3 agent đề xuất độc lập, sau đó phản biện chéo một vòng. Gồm game-designer (lối chơi), narrative-director (truyện, đối chiếu LNCQ) và lead-programmer (khả thi kỹ thuật). Trưởng nhóm (phiên chính) chốt.

Đầu vào: chủ dự án yêu cầu "cho 3 agent bàn bạc với nhau code thêm cho tôi bản mở rộng". Lộ trình ở 01 §5 có ba bản: 1.1 Âu Cơ cùng chương 4 "Bọc trăm trứng", 1.2 Tháp Trống Đồng, 2.0 Thánh Gióng và các truyện khác. 1.0.0 đang bán. 1.0.1 (kiếm tiền) làm riêng ở nhánh `kiem-tien-that`; bản này **không đụng `src/monetization/`**.

Bản ghi đầy đủ của hai vòng (3 đề xuất, 3 phản biện) chỉ nằm ở bộ nhớ phiên, không đưa vào repo. Tóm tắt nằm ở §1–2 dưới đây.

## 1. Ba đề xuất (vòng 1)

| | Lối chơi | Truyện | Kỹ thuật |
|---|---|---|---|
| Chọn | 1.1 rút gọn | 1.1, chỉ một chương | Liệt kê chi phí cả ba bản: chương 4 cần 4–6 ngày công, Âu Cơ 5–8, Tháp 3–4 |
| Trùm | Cơ chế "Bọc Trăm Trứng" (đứng trong vòng ấp để nạp phá giáp) | **Giao Long**, có nguồn LNCQ (tích xăm mình), trận đánh chỉ **đẩy lui** | `CHAPTER_COUNT := 3` ở `unlocks.gd:13`; chương đọc theo id nên chương 4 phần lớn là dữ liệu |
| Quái | Hổ Núi, Dê Núi, Diều Hâu, Yêu Đá | Danh sách cấm: rùa, cóc, hạc, chim Lạc, hổ, voi, trứng, con của Âu Cơ | Bộ AI có sẵn dùng lại được khoảng 80% |
| Âu Cơ | Hóa Tiên, nội tại Lông Vũ | Người mẹ, người dẫn dắt; bộ chiêu `sang_tao`; không gợi dục hóa | Code chưa có khái niệm nhân vật; Hóa Rồng gắn chặt trong `long_khi.gd` |
| Rủi ro | — | Chữ 山蠻 trong nguyên văn | APK 131,5/150 MB, chỉ dư khoảng 18 MB; nền phòng khoảng 2,7 MB mỗi sơ đồ |

## 2. Phản biện (vòng 2)

- **Lối chơi** nhận Giao Long và Ngạc Ngư, bỏ Hổ Núi và vòng ấp trứng. Đổi bộ quái sang **quái nước** cho hợp trận ở bến nước. Đề nghị suy nhân vật ra từ chương, nên không cần thêm save v3 hay màn chọn nhân vật. Cảnh báo Thử thách ngày phải giữ `1 + seed % 3`. Đề nghị dùng lại nền c1–c3 để giữ APK.
- **Truyện** phản đối cơ chế ấp trứng vì ba lẽ. Thứ nhất, sai trình tự tích: bọc chỉ nở một lần. Thứ hai, trùm sẽ phải nhắm đánh vào chỗ trăm người con nằm. Thứ ba, lấy cảnh chia con làm thanh nạp. Đề nghị thay bằng mực xăm "Hình Rồng". Sửa chữ dùng: tích nói **châm mực / xăm mình**, không phải "vẽ mình". Lại nhận Hổ Núi kèm điều kiện.
- **Kỹ thuật** xác nhận cả ba việc làm được: `huc` chỉ gây sát thương chạm lúc đang húc, `bay` chạy được với 1 con, và mở Âu Cơ suy từ `chuong_thang` thì không cần tăng `save_version`. Nhánh Hóa Rồng phải giữ nguyên **từng dòng** để băm lượt cũ không đổi. Rủi ro lớn nhất là bot: bot phải biết đi tới chỗ cơ chế trùm, nếu không mọi số cân bằng đều sai.

## 3. Đối chiếu nguồn (trưởng nhóm tải nguyên văn)

Trong phiên này, agent truyện không tải được trang nào. Trưởng nhóm tải bản raw *Lĩnh Nam chích quái › Hồng Bàng thị truyện* trên Wikisource (zh, `嶺南摭怪/鴻龐氏傳`, `action=raw`, 04/11/2026). Ba câu nguyên văn:

- **Chia con (dòng 29):** 「龍君與嫗姬居期年而生一胞……胞中開出百卵，一卵生一男」. Lời chia con và câu 「我是龍種…仙種」 nằm ở đoạn ngay sau; luồng R chép trọn đoạn.
- **Phong Châu (dòng 31):** 「嫗姬與五十男居峰州（今白鶴縣是也），自相推服，尊其雄長者為主，號曰雄王，國號文郎國。」
- **Giao long (dòng 33):** 「時林麓之民漁於水，往往為蛟龍所害，言於王。王曰：『山蠻之種與水族實殊，彼好同惡異，故相侵害。』令人以墨刺畫其身，為龍君之形、水怪之狀，自是民免蛟傷之災。而百粵文身之俗，實始於此。」

Kết luận đối chiếu:

- Câu 「為龍君之形」 **có** trong nguyên văn, nên tên "Hình Rồng" có nguồn.
- Trong tích, giao long **không bị giết**: dân xăm mình rồi thì hết bị hại. Vì vậy trận trùm kết bằng cảnh Giao Long lặn đi.
- Chữ 山蠻 **không bao giờ** đưa vào chữ trong game.

## 4. Quyết định chốt

| # | Vấn đề | Chốt | Lý do |
|---|---|---|---|
| 1 | Phạm vi | **1.1 "Bọc trăm trứng"** gồm chương 4 **Phong Châu** (20 phòng, nhịp cũ) và **Âu Cơ chơi được**. Tháp Trống Đồng vẫn để 1.2. | Lời kết 1.0 đã hứa "Còn tiếp: Bọc trăm trứng". Cả ba agent cùng chọn hướng này. |
| 2 | Nhân vật | **Suy từ chương**: chương 4 luôn chơi Âu Cơ, chương 1–3 luôn chơi Long Quân. Không có màn chọn nhân vật, không có `save_version` mới. Lượt lưu thiếu khóa `nhan_vat` thì mặc định Long Quân. | Rẻ nhất. Không thêm màn UI cần chụp trên Pixel 3. Lưu 1.0 nạp nguyên. |
| 3 | Mở khóa | Chương 4 mở khi đã thắng chương 3 ở độ Thường. Ác Mộng chương 4 mở khi đã thắng chương 4. `CHAPTER_COUNT` = 4. **Thử thách ngày vẫn chọn chương theo `1 + seed % 3`.** | Thử thách của mỗi ngày phải giống hệt bản 1.0. |
| 4 | "Gọi Bố ơi" | **Cắt** khỏi 1.1. Để dành cho bản sau. | Nguồn có (逋乎何在), nhưng thêm nút thì phá luật một tay. Làm tự kích thì tốn thêm một nhánh nữa trong `long_khi.gd`. |
| 5 | Trùm phụ (phòng 10) | **Ngạc Ngư** `ngac_ngu`, `sang_tao`, khuôn chuỗi đốt của `thuong_luong.gd`. Máu ≈ 2.000, Ác Mộng 3.200. Đòn: (A) **Đớp bờ**, vạch 0,6 s, 26; (B) **Quẫy đuôi**, dải 24 px báo 0,6 s, 20; (C) **Phun nước**, quạt 7 viên 100 px/s, 14. Ác Mộng thêm (D) đớp hai lần. | Không lấy Hổ Núi: hổ được thờ ở nhiều nơi, và trận ở bến nước thì nên là thủy quái. |
| 6 | Trùm (phòng 20) | **Giao Long** `giao_long`. Con vật gắn nhãn `tuong_truyen`, trận đánh gắn `sang_tao`. Gồm đầu và 9 đốt, bơi trong khe nước ở nửa trên phòng. Máu ≈ 4.700, Ác Mộng 7.520. Chi tiết ở §5. | Có nguồn. Cơ chế xăm mình bám đúng tích. |
| 7 | Cơ chế trùm | **Chum mực → Hình Rồng** (§5). Chum `chum_muc` là vật của trùm, do script trùm quản (tiền lệ: trống của `moc_tinh.gd`). **Không** sửa `props.gd`. | Thay cơ chế ấp trứng như phản biện truyện đề nghị. Đi chạm một lần dễ dạy bot hơn đứng giữ trong vòng. |
| 8 | Quái chương 4 | 5 quái nước, tất cả `sang_tao`, chỉ dùng AI có sẵn (bảng §6). | Hợp bến nước Phong Châu. Không đụng danh sách cấm. |
| 9 | Âu Cơ | Số liệu ở §7. Dùng chung vũ khí, kỹ năng và Mặt Trống. Không có trang phục riêng. Tuyệt chiêu **Áo Lông Tiên** thay Hóa Rồng; nàng **đi bộ, không bay**. Hình cánh phải là **áo lông chim xòe ra**, không phải cánh bướm hay cánh chuồn kiểu tiên phương Tây. | Bỏ luật chọn chỗ đáp và nhánh vẽ chuỗi rồng. Bộ hình dùng chung xương 24 khung của `kg_nhan_vat.py`. |
| 10 | Truyện | Tranh `t9_chia_con`, `t10_phong_chau`, `t12_xam_minh` gắn `tuong_truyen`; `t11_ben_yen` và `ket_2` gắn `sang_tao`. Chuỗi phát: `truoc_chuong_4` = t9 → t10; `thang_chuong_4` = t11 → t12 → `ket_2`. Thẻ `ket` của 1.0 giữ nguyên. Chữ của tranh ở §8. | Lời hứa của 1.0 nay thành thật. `ket_2` không hứa bản 2.0. |
| 11 | Thư Tịch | Thêm 6 trang. Bốn trang nhóm `van_hoa`, nhãn `tuong_truyen`: `van_hoa_au_co`, `van_hoa_chia_con`, `van_hoa_van_lang`, `van_hoa_xam_minh`. Hai trang trùm: `trum_giao_long` (`tuong_truyen`, ghi rõ trận đánh là của game) và `trum_phu_ngac_ngu` (`sang_tao`). Quái thường theo cách chương 1–3 đang làm, xem `thu_tich.json`. | Trang Âu Cơ phải nói rõ hai điều: trong tích nàng không đánh nhau; Áo Lông Tiên và Lông Vũ là của game. |
| 12 | Từ cấm (test) | Thêm 山蠻, "man di", "mọi rợ", "người man". **Không** cấm "man" hay "mọi" đứng một mình, vì "mọi" là từ thường (mọi nơi) và "man" là chữ tiếng Anh. | Chặn từ miệt thị mà không chặn nhầm chữ thường. |
| 13 | Luật hình | Bọc trứng và các con **không bao giờ** là quái hay mục tiêu của đòn đánh. Hùng Vương chỉ hiện bằng bóng. Không con nào chết trên màn. | Luật an toàn văn hóa. |
| 14 | APK | 10 sơ đồ chiến đấu `c4_01`–`c4_10` **dùng lại bố cục và nền** của sơ đồ c3 (bỏ `c3_06` và `c3_08`), nhuộm màu bảng `c4` lúc chạy (tiền lệ: `ac_mong.gd`). `c4_phu` dùng lại nền hồ của `c1_phu`. Chỉ `c4_tru` (Bến Nước) có nền mới, khoảng 2,7 MB. Atlas quái, trùm và Âu Cơ khoảng 7 MB. | Dùng khoảng 10 trong 18 MB còn dư. Phong Châu (Bạch Hạc) là đất trung du, nên dùng lại nền rừng của chương 3 vẫn hợp. |
| 15 | Nhạc | Nếu kịp: một bản mới `nh_c4` sinh bằng `tools/sinh_am`. Nếu không kịp: dùng bản của chương 3. | Không chặn 1.1. |

## 5. Giao Long — chi tiết

- **Chum mực**: trên bờ (nửa dưới phòng) có 3 chum `chum_muc`. Mỗi lúc chỉ 1 chum sáng. Dùng xong một chum thì sau 12 s một chum khác sáng (pha 3 rút còn 8 s).
- **Hình Rồng**: người chơi tới cách chum đang sáng ≤ 18 px thì được Hình Rồng trong 7 s. Trong 7 s đó:
  - Giao Long bỏ đòn A, đòn B thôi nhắm theo người chơi.
  - Nó nổi hẳn lên, **nhận sát thương ×1,5**.
- Ngoài lúc có Hình Rồng, Giao Long lặn và **chỉ nhận ×0,5**.
- Hệ số trung bình ≈ 0,70, tức bằng Mộc Tinh. Đây là số dự tính, bot phải đo lại.

| Pha | Đòn (đòn nào trên 15 sát thương đều báo trước ≥ 0,6 s) |
|---|---|
| 1 (100–66%) | (A) **Rình cắn**: vòng bán kính 20 dưới chân người chơi, báo 0,8 s, 26. (B) 3 loạt quạt 5 viên 120 px/s, nhắm người chơi, mỗi viên 16. (C) **Sóng**: dải 32 px dọc mép nước, báo 0,7 s, 22. |
| 2 (66–33%) | (D) **Trườn lên bờ**: vạch báo 0,8 s, thân quét qua, 28. Đòn B tăng lên 4 loạt. |
| 3 (< 33%) | Mỗi 12 s gọi 2 Rắn Suối, tối đa 3 con cùng lúc. Chum sáng lại sau 8 s. Ác Mộng thêm (E): cắn hai lần liên tiếp. |

Máu về 0 thì Giao Long **lặn sâu bỏ đi**, không có cảnh chết. Sau đó phát chuỗi `thang_chuong_4`.

## 6. Quái chương 4

Máu và sát thương ghi theo phòng 1. Các phòng sau nhân theo chỉ số phòng như chương 1–3.

| id | Tên vi / en | AI có sẵn | Máu | Chạm / Đạn | Tốc | Giá | Hành vi |
|---|---|---|---|---|---|---|---|
| `ran_suoi` | Rắn Suối / Stream Snake | `huc` | 60 | 16, **chỉ khi đang lao** / — | 30 | 2 | Vạch báo 0,6 s, lao 170 px/s, dài 120 px. Đâm tường thì choáng 0,8 s. |
| `dia_trau` | Đỉa Trâu / Buffalo Leech | `tach` | 70 | 12 / — | 22 | 2 | Chết thì đứt làm 2 `dia_con` (máu 14, chạm 6, tốc 45, AI `lao`). |
| `cua_suoi` | Cua Suối / Stream Crab | `khien` | 100 | 12 / 16 | 26 | 3 | Vỏ chịu ×0,6. Mỗi 4 s giơ càng 0,5 s rồi bắn quạt 3 viên ra mỗi bên, 90 px/s. |
| `ca_tre_gai` | Cá Trê Gai / Spiny Catfish | `lao` + `ban_toa` | 65 | 10 / 15 | 20 | 2 | Mỗi 3,5 s xù gai 0,6 s rồi bắn 8 gai tỏa tròn, 85 px/s. |
| `chuon_chuon_ot` | Chuồn Chuồn Ớt / Red Dragonfly | `bay` (vòng quanh) | 16 | 10 / — | 70 | 2 (bầy 3) | Lượn vòng 60 px, nháy báo 0,45 s, rồi lao 130 px/s. Không tính vào trần quái sống. |

Chương 4: hệ số vỏ sò 2,2, trần đạn 60. Máu quái so với chương 3 là số **khởi điểm**; bot sẽ chỉnh.

## 7. Âu Cơ

- Chỉ số: máu 85 (Long Quân 100), tốc chạy 80, hitbox 4 px, đệm "Né!" 8 px.
- Thanh **Tiên Khí** dùng chỗ của Long Khí. Nạp +2/s khi đánh, +4 mỗi lần "Né!", +4 mỗi Tinh Anh hạ được.
- Nội tại **Lông Vũ**: mỗi lần "Né!" bắn 1 lông tự tìm mục tiêu, 60% ATK.
- Chạm đúp kích **Áo Lông Tiên**, kéo dài 3,0 s:
  - Đi bộ 100 px/s, bất tử.
  - Mỗi 0,3 s tự bắn 2 lông, mỗi lông 100% ATK, chọn mục tiêu khác nhau nếu có.
  - Kết bằng **Cánh Hạ**: bán kính 72 (phòng trùm 120), 300% ATK, đẩy lùi 24, xóa đạn. Sau đó bất tử thêm 1 s.
- Kỹ năng đọc trạng thái "Hóa Rồng" (vd `tr_hoi_rong`, `tk_vay_rong`) phải đọc qua **một cờ chung** "đang tuyệt chiêu", để áp được cho Áo Lông Tiên.
- **Nhánh Hóa Rồng của Long Quân giữ nguyên từng dòng.** Trường mới chỉ vào `hash_parts` khi nhân vật là Âu Cơ.

## 8. Chữ tranh mới

| id | Tiêu đề | vi | en |
|---|---|---|---|
| `t9_chia_con` | Chia con / The Parting | Long Quân nói: "Ta nòi rồng, nàng giống tiên, khó ở cùng nhau lâu." Năm mươi con theo cha xuống biển, năm mươi con theo mẹ lên núi. | Long Quân said: "I am of dragon kind, you of fairy kind; we cannot stay together long." Fifty sons went with him to the sea, fifty with her to the mountains. |
| `t10_phong_chau` | Phong Châu | Âu Cơ cùng các con về Phong Châu. Con trưởng làm vua, hiệu Hùng Vương, đặt tên nước là Văn Lang. Dân chân núi xuống nước bắt cá, hay bị giao long hại. | Âu Cơ took her sons to Phong Châu. The eldest became king, Hùng Vương, and named the land Văn Lang. But flood dragons often harmed those who fished. |
| `t11_ben_yen` | Bến yên / Safe Waters | Bến nước đã yên. Giao long khiếp hình rồng, lặn sâu bỏ đi. Dân lại xuống nước bắt cá. | The waters were safe again. Fearing the dragon's image, the flood dragon sank into the deep. The people fished once more. |
| `t12_xam_minh` | Xăm mình / Ink Marks | Hùng Vương bảo dân lấy mực châm lên mình hình Long Quân và hình thủy quái. Từ đó giao long không hại người nữa. | Hùng Vương had the people prick ink into their skin in the Dragon Lord's form and the shapes of water beasts. After that, the flood dragons harmed no one. |
| `ket_2` | — | Truyện họ Hồng Bàng xin tạm dừng ở đây. | Here the tale of the Hồng Bàng clan pauses. |

Chữ phải vừa khung tranh 4 dòng, đo bằng font thật (test `test_truyen`). Câu nào dài quá thì rút gọn, giữ nguyên ý và nguồn.

## 9. Chia việc code

Ba agent làm song song trên ba worktree riêng. Trưởng nhóm hợp nhất.

| Agent | Sở hữu | Test |
|---|---|---|
| **A — Chương 4** | `chuong.json` (thêm hàng 4); `assets/data/phong/c4_*`; `trum/` mới; `src/core/boss/ngac_ngu.gd`, `giao_long.gd`; `quai.json`, `ngan_sach.json`, `vat_the.json` (chỉ thêm); nhánh nhỏ trong `src/core/ai/huc.gd` và `bay.gd`; `tools/kiem_du_lieu.gd`; bảng màu c4; hình quái và trùm c4 (`tools/sinh_hinh/kg_*_c4.py`); nền `c4_tru` | `tests/test_chuong_4.gd`, `tests/test_trum_c4.gd` |
| **B — Âu Cơ** | Bảng `nhan_vat` trong `nguoi_choi.json`; `player.gd`; `long_khi.gd` (rẽ nhánh `kieu`); `skill_effects.gd` (cờ chung); `bullet_manager.gd` (lông); `run_state.gd` (`nhan_vat`); `world.gd`; `src/view/*`; hình Âu Cơ (`kg_nhan_vat.py`) | `tests/test_au_co.gd` |
| **C — Tích hợp** | `src/main.gd`; `src/ui/*`; `src/meta/*` (`unlocks.gd`, `thu_thach.gd`); `truyen.json`, `thu_tich.json`, `thanh_tuu.json`; `localization/`; `src/bot/*`; `tools/mo_phong.gd`; `docs/nghien-cuu/doi-chieu-lncq.md` §10 | `test_truyen`, `test_thanh_tuu`, các test chọn chương, test mở khóa |

Hợp đồng chung:

- `RunState.nhan_vat`: `"lac_long_quan"` hoặc `"au_co"`. B định nghĩa trường này. Lượt chương 4 đặt `"au_co"`.
- Id quái và trùm do A đặt. C dịch tên. Khóa chuỗi chia theo tiền tố: `ch4.*` / `quai.*` / `trum.*` (A), `au_co.*` (B), truyện và giao diện (C).
- Không ai sửa `props.gd`, `room_runner.gd` và `src/monetization/`.

Thứ tự công việc: A, B, C làm song song → hợp nhất → bot học Chum mực và Áo Lông Tiên → cân bằng bằng `mo_phong` → chạy toàn bộ test. Hình trên máy và dung lượng AAB: **NOT ASSESSED** cho tới khi có Pixel 3.

## 10. Tiêu chí xong 1.1

1. `tests/run_tests.gd` báo 0 lỗi. Các bản ghi `tests/phat_lai/*` (c1–c3) phát lại khớp băm, không phải ghi lại.
2. Thử thách ngày ở các ngày đã có cho ra cùng chương và cùng seed như bản 1.0.
3. Bot `trung_binh` với hồ sơ đã thắng chương 3 thắng chương 4 ở mức 25–35%. Phòng chết trung vị nằm trong khoảng 11–14.
4. Trận Ngạc Ngư dài 45–75 s, trận Giao Long dài 90–150 s. Mỗi trận Giao Long dùng Hình Rồng trung vị ≥ 3 lần.
5. Bot `hoan_hao` chết 0 lần ở chương 4.
6. Không thiếu khóa dịch nào (vi và en). Không có từ cấm (§4 #12). Mọi mục mới đều có nhãn `tuong_truyen` hoặc `sang_tao`; không mục nào còn để `chua_doi_chieu`.
7. Hình trên Pixel 3 và AAB ≤ 150 MB: **NOT ASSESSED** trong phiên này. Phải làm trước khi nộp store.

## 11. Công tắc tính năng beta (04/11/2026, chủ dự án yêu cầu)

Chủ dự án muốn gộp 1.1 vào `main` mà chưa mở cho người chơi. Toàn bộ bản mở rộng nằm sau công tắc **tính năng beta**, **mặc định tắt**.

- **Code:** `src/meta/tinh_nang_beta.gd` (`TinhNangBeta.bat()`). Mục dữ liệu mới mang khóa `"beta": "1.1"`: chương 4 trong `chuong.json`, 11 trang `thu_tich.json`, tt26–tt28 `thanh_tuu.json`, t9–t12 `truyen.json`. Bốn nơi nạp lọc theo công tắc: `Unlocks.built_chapters()` / `chapter_count()`, `ThuTich.pages()`, `ThanhTuu.defs()`, `TranhTruyen.pictures()`.
- **Tắt** (mặc định): như 1.0 — 3 thẻ chương, 30 trang Thư Tịch, 25 thành tựu, 8 tranh. Thử thách ngày vốn đã không có chương 4 (§4 #3).
- **Thứ tự quyết định:** ép của test/tool → cờ lệnh `--beta` / `--beta=0` (`--chuong=4` tự bật) → hồ sơ `cai_dat.beta` → `project.godot` `llq/tinh_nang_beta` (false).
- **Bật trong game:** Cài đặt → Giới thiệu → chạm 7 lần liên tiếp vào dòng "Phiên bản" (cách nhau ≤ 1,5 s). Chạm 7 lần nữa để tắt.
- **Lượt chương 4 đang dở** khi tắt công tắc vẫn nạp và chơi tiếp được (dữ liệu chương không bị xóa, chỉ bị ẩn khỏi Chọn chương).
- **Test:** `tests/run_tests.gd` ép bật trước mỗi test. `tests/test_tinh_nang_beta.gd` kiểm lúc tắt (như 1.0), lúc bật, cờ lệnh, hồ sơ, 7 lần chạm.
- **Mở cho mọi người chơi (phát hành 1.1):** đặt `tinh_nang_beta=true` trong `project.godot`, hoặc xóa khóa `"beta"` khỏi dữ liệu.
- **Đã phát hành ở bản 1.1.0 (11/11/2026, story 009):** `project.godot` `llq/tinh_nang_beta="1.1"`. Bản ghi ở đó là **bản đã phát hành**: luôn bật, thắng hồ sơ `cai_dat.beta` (hồ sơ không tắt được), không có công tắc ở nhóm beta ẩn (`TinhNangBeta.da_phat_hanh()`, `ban_menu()`). "1.2" vẫn sau công tắc. Thẻ chương IV có hình riêng từ 1.1.0 (`ui/man/chon_chuong_them.png`, Giao Long trên bến sông), không còn dùng lại thẻ rừng chương 3 nhuộm chàm. Thứ tự quyết định giờ: ép của test/tool → cờ lệnh → project.godot (chỉ bật) → hồ sơ → tắt.
