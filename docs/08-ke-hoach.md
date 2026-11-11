# 08 — Kế hoạch sản xuất và phát hành

## 1. Các mốc

Mỗi mốc có **tiêu chí xong đo được**; chưa đạt thì chưa sang mốc sau. Ước lượng tính bằng **phiên** (một lượt giao việc lớn cho một nhóm agent,
có commit) — chỉ là ước lượng thô. Repo riêng `phanvantai/lac-long-quan` (tách từ `asset-gamemaker/games/lac-long-quan` ngày 20/10/2026, giữ lịch sử).

| Mốc | Nội dung | Tiêu chí xong | Ước lượng |
|---|---|---|---|
| **M0a – Tài liệu** | Bộ tài liệu 01–09 | Chốt bởi trưởng thiết kế | **Xong** (18/10/2026) |
| **M0b – Nền tảng** | Project Godot + `project.godot` (07 §4), `BUILD.md`, `TESTING.md`, `run_tests.gd`; `World.step` tất định, `Grid`, người chơi đi/dừng, `JoystickLogic` + chạm đúp, `InputSource` (chạm, bàn phím, kịch bản), `RunDecision` + `World.apply_decision` (07 §7); `BulletManager` + vẽ MultiMesh; `Damage`; RNG tách luồng; 1 quái (Tôm Binh), 1 sơ đồ (`c1_01`); bot `trung_binh` né cơ bản; `mo_phong.gd`, `phat_lai.gd` (định dạng phát lại có `decisions`, 07 §7); khung lưu đầu phòng; phông Be Vietnam Pro + phông số; sinh hình nền tảng (bảng màu, hoa văn, Long Quân, Tôm Binh, tile chương 1) + **mẫu tranh t2**; `kiem_mau.py` | (1) `run_tests.gd` 0 lỗi; (2) phát lại 3 lần cùng băm (bản ghi có chọn thẻ qua `RunDecision`); (3) headless 10 phút mô phỏng chạy < 20 s; (4) `co_ban.txt`, `cham_dup.txt` đạt; (5) cảnh 256 đạn + 12 quái trên Mac p99 khung < 16,7 ms; (6) ảnh chụp chữ "Thủy, Hỏa, Ngư Tinh, Lạc Long Quân" đúng dấu ở 8 và 10 px; (7) agent mỹ thuật chấm tờ tổng hợp + tranh t2, **chốt lối tranh** (khắc gỗ hay bóng đen) | 3–4 |
| **M1 – Lát cắt dọc** | Chương 1 phòng 1–10: 5 quái + Ốc Con, ≥ 6 sơ đồ `c1_*`, **Thuồng Luồng**, 15 kỹ năng (Kim, Thủy, Hỏa) + rút thẻ + đổi thẻ, Miếu phòng 5 (2 Thần khí), Long Khí + **Hóa Rồng**, hệ `Chain`, toàn bộ cảm giác đánh (02 §12), HUD, màn chọn thẻ, Tinh Anh (shader), Lao Đồng, nhạc `nh_c1` + `nh_trum`, 20 hiệu ứng âm thanh | (1) agent chơi thử (không phải agent lập trình) chấm theo phiếu 07 §9.7: **"đã tay" ≥ 7/10** và "đọc được" ≥ 7/10; (2) 100 lượt bot không có `SCRIPT ERROR`; (3) bot `trung_binh` hồ sơ trống qua phòng 10 trong 45–65% lượt; (4) bot `hoan_hao` không chết ở Thuồng Luồng 20 seed; (5) **chủ dự án chơi trên Mac và đồng ý làm tiếp**. Chưa đạt (1) hoặc (5) thì sửa cảm giác, **không** thêm nội dung | 5–7 |
| **M2 – Chương 1 trọn + meta** | Phòng 11–20, Chợ, phòng tinh anh 19, **Ngư Tinh** (cả đòn Ác Mộng), đủ 12 sơ đồ `c1_*` + `c1_phu`, `c1_tru`; đủ 30 kỹ năng + 5 Song Kỹ + 5 Thần khí; Làng, chọn chương, **Mặt Trống 28 ô**, Lò Đúc (Lao, Nỏ), kết quả, hồi sinh (Stub), hồ sơ + lưu đầy đủ, hướng dẫn phòng 0 + mở dần, tranh t1–t2, Thư Tịch (khung + trang chương 1), `nh_lang`, `st_thang`, `st_thua` | (1) 500 lượt bot `trung_binh` chương 1 hồ sơ trống: **thắng 25–35%**, phòng chết trung vị 11–14; (2) kịch bản `huong_dan`, `luu_giua_luot`, `chet_tat_app`, `mieu_cho`, `trum_ngu_tinh`, `mat_trong`, `cua_hang_stub` đạt; (3) `hoan_hao` không chết ở Ngư Tinh 20 seed; (4) `kiem_doc_duoc.py` đạt trên 10 ảnh trận trùm; (5) chủ dự án chơi từ lần mở đầu tới thắng chương 1; (6) **t1–t2 đã đối chiếu** (luồng R ký, nhãn hết `chua_doi_chieu`); (7) phát lại trọn một lượt chương 1 cùng băm | 6–8 |
| **M3 – Chương 2** | 5 quái, 12 sơ đồ + 2 phòng đặc biệt, **Cáo Ba Đuôi**, **Hồ Tinh** (9 đốt, hóa người, nước dâng), Rìu Xéo, Ác Mộng chương 1–2 + shader, `nh_c2`, tranh t3–t4, Thư Tịch chương 2 | (1) bot `trung_binh` hồ sơ `vong1_day`: chương 1 thắng 75–90% (28/10: từ 55–70%, 02 §13), chương 2 25–35%; (2) `hoan_hao` không chết ở 2 trùm mới, **và ở trùm phụ + trùm Ác Mộng chương 1–2** (20 seed mỗi trùm); (3) kịch bản `trum_ho_tinh` đạt; `kiem_doc_duoc.py` đạt ảnh Hồ Tinh pha 2 ở Thường và Ác Mộng; (4) agent chơi thử chương 2 theo phiếu 07 §9.7: đã tay, đọc được, công bằng đều ≥ 7/10, 0 lỗi chặn; (5) agent mỹ thuật duyệt `tong_hop_trum.png`, `tong_hop_quai.png` theo danh sách cấm 06 §4, 0 vi phạm | 4–6 |
| **M4 – Chương 3 + nội dung còn lại** | 5 quái, 12 sơ đồ + 2 phòng đặc biệt, **Rết Tinh**, **Mộc Tinh** (4 trống), Long Châu, tranh t5–t8, `nh_c3`, `nh_ket`; thử thách ngày, Luyện trùm, 25 thành tựu, 4 trang phục, 30 trang Thư Tịch + trang mở đầu, rương ngày, Cửa hàng (Stub); **đối chiếu LNCQ xong, khóa lời tiếng Việt** (tranh, Thư Tịch, mô tả store 01 §1) | (1) chơi được từ lần mở đầu tới lời kết; (2) **mọi mục tiêu 02 §13 đạt** (500 lượt mỗi cấu hình); (3) mô phỏng chuỗi lượt (`mo_phong.gd --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=khong`, 07 §9.3) cho mốc tiến độ 04 §9 lệch ≤ 30%, và bản `--quang-cao=moi_luot` nhanh hơn không quá 35%; (4) 1.000 lượt bot 0 lỗi; (5) agent chơi thử trọn game theo phiếu 07 §9.7: ba mục đều ≥ 7/10, 0 lỗi chặn; chủ dự án chơi tới thắng chương 3; (6) `kiem_du_lieu.gd --release` đạt (0 mục `chua_doi_chieu`) | 6–8 |
| **M5 – Hoàn thiện** | Tiếng Anh đủ; chụp mọi màn hình cả 2 ngôn ngữ; Cài đặt đủ; trộn âm; tinh chỉnh từ phản hồi chủ dự án; biểu tượng app, ảnh store, feature graphic; mô tả store vi/en; chính sách quyền riêng tư; bản Android debug APK + AAB; kiểm tra trùng tên trên store (tìm web) | (1) 0 khóa dịch thiếu; (2) ảnh chụp không cắt chữ: agent duyệt đủ 32 màn ở 05 §10 × 2 ngôn ngữ × 2 khung, 0 lỗi; (3) `do_hieu_nang.gd` đạt 07 §10 trên Mac; (4) APK chạy 30 phút trên điện thoại thật không lỗi (Pixel 3 khi rảnh hoặc máy chủ dự án); (5) chủ dự án duyệt bản "ứng viên 1.0" | 3–4 |
| **M6 – Plugin và phát hành** | Plugin AdMob + UMP, Play Billing, StoreKit 2; build iOS (Xcode) + template simulator arm64; mua thử sandbox, khôi phục giao dịch; track thử nghiệm nội bộ Google Play, TestFlight; nộp duyệt | (1) quảng cáo thử (ad unit test) trả thưởng trên Android và iOS; (2) mua sandbox + khôi phục chạy trên cả hai; (3) game có mặt trên Google Play và App Store. **Nếu plugin trục trặc**: phát hành 1.0 với Stub (không quảng cáo, Cửa hàng "Sắp có"), gắn plugin ở 1.0.1 | 3–5 |
| **1.1 – Bọc trăm trứng** (04/11/2026) | Chương 4 **Phong Châu** (20 phòng, 10 sơ đồ dùng lại nền c3 nhuộm `c4`, nền mới `c4_tru`), 5 quái nước, **Ngạc Ngư**, **Giao Long** + chum mực → Hình Rồng, **Âu Cơ** chơi được (suy từ chương: Tiên Khí, Lông Vũ, Áo Lông Tiên), tranh t9–t12 + `ket_2`, Thư Tịch 41 trang, thành tựu tt26–tt28, `nh_c4`; biên bản `docs/10` | docs/10 §10: (1) `run_tests.gd` 0 lỗi, phát lại c1–c3 khớp băm; (2) Thử thách ngày như 1.0; (3) `trung_binh` + `giua_game` thắng chương 4 25–35%, phòng chết trung vị 11–14 (đo 32,0% / 12); (4) Ngạc Ngư 45–75 s, Giao Long 90–150 s, Hình Rồng trung vị ≥ 3 (61,6 s / 114,6 s / 9); (5) `hoan_hao` 0 chết; (6) 0 khóa dịch thiếu, 0 từ cấm, 0 `chua_doi_chieu`; thêm: Ác Mộng chương 4 `day_du` 30–45% như chương 3 (`bao-cao/2026-11-04-can-bang-c4-1.1.md`); (7) **chủ dự án chơi trên Pixel 3** theo `bao-cao/choi-thu/2026-11-04-checklist-choi-thu-1.1.md` (ba mục ≥ 7/10, PSS ≤ 400 MB) và AAB ≤ 150 MB — chờ | 1 (3 agent song song + tích hợp + QA) |

Tổng ước lượng: 30–42 phiên.

## 2. Chia việc cho nhiều agent (ít đụng file)

Mỗi luồng **sở hữu** một nhóm file; sửa file của luồng khác phải để lại ghi chú trong `bao-cao/giao-viec.md` cho chủ luồng đó.
Hợp đồng chung (`src/core/events.gd`, lược đồ `data/`) do luồng A giữ; đổi lược đồ thì cập nhật 07 §5.

| Luồng | Sở hữu | Mốc chính |
|---|---|---|
| **A – Lõi mô phỏng** | `src/core/` (trừ `ai/`, `boss/`, `skill_effects.gd`), `src/input/`, `src/run/` (`run_controller.gd`, `run_recorder.gd`), `project.godot`, `tests/run_tests.gd`, `tests/test_core*.gd`, `tests/phat_lai/`, `tools/phat_lai.gd`, `kiem_du_lieu.gd`, `do_hieu_nang.gd` | M0b, M1 |
| **B – Quái và trùm** | `src/core/ai/`, `src/core/boss/`, `assets/data/quai.json`, `assets/data/trum/` | M1–M4 |
| **C – Kỹ năng và cân bằng** | `src/core/skill_effects.gd`, `assets/data/ky_nang.json`, `song_ky.json`, `than_khi.json`, `vu_khi.json`, `ngan_sach.json`, `nguoi_choi.json`, `thu_thach.json`, `tests/ho_so/` (hồ sơ mẫu cho bot; lược đồ theo 04 §8, phối hợp F), `src/bot/`, `tools/mo_phong.gd`, `tools/mo_phong_song_song.sh`, `tools/tong_hop_mo_phong.py` | M1–M4 |
| **D – Hình** | `tools/sinh_hinh/`, `tools/sinh_phong_so.py`, `tools/kiem_mau.py`, `assets/` (trừ âm), `assets/shaders/` | M0b–M5 |
| **E – Âm thanh** | `tools/sinh_am/`, `assets/am/`, `src/audio.gd` | M1–M5 |
| **F – Giao diện và meta** | `src/ui/`, `src/meta/`, `src/view/`, `src/main.gd`, `scenes/`, `localization/`, `assets/data/mat_trong.json`, `kinh_te.json`, `thanh_tuu.json`, `thu_tich.json`, `trang_phuc.json`, `meo.json` | M1–M5 |
| **G – Phòng** | `assets/data/phong/`, `assets/data/chuong.json`, `tests/test_phong.gd` | M1–M4 |
| **R – Nghiên cứu truyền thuyết** | `docs/nghien-cuu/`, `assets/data/truyen.json`, chữ trong `thu_tich.json` (phối hợp F) | M0b–M4 |
| **M – Kiếm tiền và xuất bản** | `src/monetization/`, `features.cfg`, `export_presets.cfg`, `docs/BUILD.md`, `addons/` | M2 (Stub), M5–M6 |
| **Q – Kiểm thử và chơi thử** | `tests/kich_ban/`, `docs/TESTING.md`, `tools/kiem_doc_duoc.py`, `bao-cao/` — **chỉ đọc** code, không sửa | Mọi mốc |

Quy trình mỗi mốc: (1) trưởng nhóm chia việc theo bảng; (2) các luồng làm song song, mỗi luồng tự chạy `run_tests.gd`; (3) một agent khác **review chéo**
(đúng tài liệu? test có đủ?); (4) luồng Q chạy kịch bản + bot + ảnh chụp, viết báo cáo; (5) sửa; (6) đối chiếu tiêu chí xong; (7) commit, cập nhật
"Trạng thái" trong README.

## 3. Đối chiếu truyền thuyết (luồng R)

Lịch: **t1–t2 trước M2**; t3–t8, 30 trang Thư Tịch + trang mở đầu, mô tả store (01 §1) **trước khi khóa lời ở M4**. Lập `docs/nghien-cuu/doi-chieu-lncq.md` —
với mỗi dòng ⚠ ở 03 §1.3 và §7: trích nguyên văn (nguồn theo thứ tự ưu tiên 03 §1.3: bản in có trang, hoặc bản điện tử có URL + người dịch), kết luận
"đúng / sửa thành ... / đổi nhãn sang Sáng tạo". Không tìm được nguồn thì đổi sang `sang_tao`, không chặn mốc. Viết 30 trang Thư Tịch (2–4 câu mỗi trang,
có nhãn). Nhờ một agent thứ hai rà lại.

## 4. Checklist phát hành store

**Chung**
- [ ] Tên: "Lạc Long Quân: Trừ Yêu" (vi), tiếng Anh cùng tên (chủ dự án 30/10/2026); đã tìm trùng tên trên cả hai store.
- [ ] Mô tả ngắn (≤ 80 ký tự) và dài, vi + en; **không** nhắc tên game khác; đã qua đối chiếu luồng R (khóa lời M4); không chứa "South China Sea".
- [ ] Store listing không nhắm trẻ em: không chữ "cho bé / thiếu nhi", ảnh chụp không có hình trẻ con, không dùng nhân vật kiểu hoạt hình thiếu nhi trong feature graphic.
- [ ] Biểu tượng 512 × 512 (Play) và 1024 × 1024 (App Store), biểu tượng thích ứng Android.
- [ ] Ảnh chụp: tối thiểu 4 (thứ tự: Ngư Tinh + Hóa Rồng; Mặt Trống Đồng; Hồ Tinh hóa người; chọn kỹ năng Ngũ hành; tranh Đầm Xác Cáo); vi và en.
- [ ] Feature graphic 1024 × 500 (Play).
- [ ] Chính sách quyền riêng tư (URL công khai), email hỗ trợ.
- [ ] Phân loại nội dung: IARC (Play) và bảng câu hỏi tuổi (App Store) → ≈ 12+, bạo lực giả tưởng; có quảng cáo; có mua trong app.
- [ ] Không xin ATT; quảng cáo không cá nhân hóa.

**Google Play**
- [ ] `package/unique_name` thật, keystore phát hành (cất ngoài repo, có bản sao lưu), Play App Signing.
- [ ] AAB, target API đúng yêu cầu hiện hành, 64-bit.
- [ ] Data Safety khai đúng (không SDK: không thu thập; có AdMob: theo khai báo của Google).
- [ ] Đối tượng mục tiêu khai **13+** vì người chơi chính là 14–35 tuổi (01 §3) — khai đúng sự thật, không phải để né chính sách; khai "Có quảng cáo".
  Nếu Google đánh giá app "hấp dẫn trẻ em" (truyện có trong sách Ngữ văn 6) và yêu cầu: chuyển sang **đối tượng hỗn hợp**, chỉ dùng SDK quảng cáo
  có chứng nhận Families (AdMob có), thêm màn hỏi tuổi trung lập (năm sinh, không gợi ý đáp án) trước lần đầu tải quảng cáo, và bật `child_directed`
  (07 §11) cho người dưới 13 (quảng cáo không cá nhân hóa, nội dung G). Việc này chỉ là cấu hình + một màn, không đổi lối chơi.
- [ ] AdMob: `max_ad_content_rating = PG`, đã chặn nhóm nhạy cảm trong console (04 §7.1, 07 §11).
- [ ] Sản phẩm trong ứng dụng: `llq_an_thuy_phu` (Ấn Thủy Phủ), `llq_ngoc_120`, `llq_ngoc_650` với giá 04 §7.2.
- [ ] Track thử nghiệm nội bộ → sản xuất.

**App Store**
- [ ] Bundle id, tài khoản Apple Developer, chứng chỉ ký, provisioning.
- [ ] Nhãn quyền riêng tư (App Privacy) + privacy manifest.
- [ ] Sản phẩm IAP như trên; nút **Khôi phục giao dịch** hoạt động.
- [ ] Ảnh 6,9" (1290 × 2796) và 6,5"; TestFlight → nộp duyệt.
- [ ] Guideline 4.1: không chép giao diện/biểu tượng/tên kỹ năng của game khác.

**Việt Nam**
- [ ] Quyết định về NĐ 147/2024 (giấy phép G1) và cờ `iap_tat_o_vn` (§6).

## 5. Rủi ro chính

| Rủi ro | Cách giảm |
|---|---|
| Bị xem là "lại một bản sao" | Hóa Rồng, Ngũ hành tương sinh, trùm theo tích, Mặt Trống, sự tích địa danh; ảnh store đầu là Ngư Tinh |
| Cảm giác đánh nhạt | Cổng "đã tay" ≥ 7/10 ở M1, không làm nội dung trước khi đạt |
| Hình sinh bằng code nghèo (trùm, tranh) | Trùm ghép mảnh; tranh duyệt ở M0b, có phương án bóng đen |
| Đạn khó đọc | Màu dành riêng có test, trần số đạn, kiểm 50% |
| Cân bằng 40 kỹ năng | Dữ liệu hóa, bot 500 lượt, báo cáo theo kỹ năng |
| Plugin quảng cáo/billing lỗi với Godot 4.7.2 | Lớp trừu tượng; phát hành được với Stub; M6 tách riêng |
| Sai truyền thuyết | Nhãn nguồn, luồng R đối chiếu LNCQ, không khóa lời trước M4 |
| Hiệu năng máy yếu | Mô phỏng không Node, MultiMesh, trần hạt; đo trên máy thật ở M5 |
| Thiếu máy thật để thử (Pixel 3 bận) | Mọi kiểm thử chạy được trên Mac; máy thật chỉ bắt buộc ở M5–M6 |

## 6. Câu hỏi mở (chỉ chủ dự án trả lời được)

Mọi câu hỏi thiết kế đã chốt (09). Còn lại chỉ những việc thuộc tài khoản, pháp lý, tiền:

| # | Câu hỏi | Mặc định nếu chưa trả lời | Cần trước |
|---|---|---|---|
| 1 | Mã ứng dụng (`package` Android / bundle id iOS) và tên nhà phát triển hiển thị | `com.example.laclongquan`, tên cá nhân | M5 |
| 2 | Tài khoản Apple Developer ($99/năm) đã có chưa | Chờ; Android đi trước | M6 |
| 3 | Tài khoản AdMob, App ID và mã đơn vị quảng cáo thưởng (Android, iOS); chặn nhóm quảng cáo nhạy cảm trong console (04 §7.1); bật quảng cáo ngay 1.0 hay phát hành với Stub trước | Phát hành với Stub nếu chưa có | M6 |
| 4 | Đăng ký sản phẩm IAP trên Play Console / App Store Connect, hồ sơ thanh toán và thuế | Dùng id ở 04 §7.2 | M6 |
| 5 | NĐ 147/2024: có xin giấy phép G1 không; bật IAP ở Việt Nam không | `iap_tat_o_vn = true` | M6 |
| 6 | Nơi đặt trang chính sách quyền riêng tư (ví dụ GitHub Pages) và email hỗ trợ | Agent soạn nội dung, chủ dự án đăng | M5 |
| 7 | Keystore phát hành Android (tạo, giữ, sao lưu) | Agent hướng dẫn lệnh, chủ dự án giữ file | M5 |
| 8 | Lịch chơi thử của chủ dự án (cuối M1, M2, M4, M5) | Agent báo khi đến cổng | M1 |

**Trả lời của chủ dự án (30/10/2026):**
1. Mã ứng dụng: `studio.boolery.laclongquan` (Android package + iOS bundle id), nhà phát triển hiển thị như các app khác của chủ dự án.
2. Apple Developer: có, team `K6GZTHQ9Z5` — làm iOS + TestFlight song song Android.
3. Kiếm tiền 1.0: **phát hành với Stub** (không quảng cáo, Cửa hàng "sắp có"); AdMob + IAP thật ở 1.0.1.
6. Trang chính sách quyền riêng tư: trang giới thiệu riêng theo mẫu các app khác của chủ dự án (thư mục landing `index` / `privacy` / `support`, GitHub Pages, tên miền con `*.taiphanvan.dev`, email hỗ trợ `hello@taiphanvan.dev`).
4, 5, 7: chưa cần cho 1.0 Stub (IAP, NĐ 147); keystore: agent soạn lệnh, chủ dự án giữ file.
