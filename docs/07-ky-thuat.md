# 07 — Kỹ thuật (Godot 4)

## 1. Phiên bản và công cụ

- **Godot 4.7.2-stable** (bản thường, không .NET), ghim cứng; file chạy trên máy này: `/Applications/Godot.app/Contents/MacOS/Godot`
  (dưới đây gọi là `GODOT`). Export template Android + iOS 4.7.2 đã cài ở `~/Library/Application Support/Godot/export_templates/4.7.2.stable`.
- **GDScript có khai báo kiểu**; bật cảnh báo `untyped_declaration` = Error. Renderer **Compatibility** (`gl_compatibility`) cho mọi nền tảng.
- Python 3 + Pillow 12 + numpy 2 + scipy (đã có) cho sinh hình/âm; `oggenc` (đã có) mã hóa nhạc.
- Bộ chạy test tự viết, không thư viện ngoài (như `games/quang-trung/tests/run_tests.gd`).
- Quy ước tên: **lớp, hàm, biến bằng tiếng Anh** (`World`, `BulletManager`, `InputSource`); **id dữ liệu, tên file nội dung, khóa dịch bằng tiếng Việt
  không dấu** (`kim_da_tia`, `c1_tom_binh.png`); chú thích bằng tiếng Việt.

## 2. Cấu trúc thư mục

```
lac-long-quan/                         # gốc repo = project Godot (bố cục Claude Code Game Studios)
├─ project.godot, export_presets.cfg, project.yaml, CLAUDE.md
├─ README.md, docs/                    # tài liệu (docs/BUILD.md, docs/TESTING.md, docs/API.md)
├─ bao-cao/                            # báo cáo mô phỏng, kiểm thử, chơi thử (YYYY-MM-DD-<việc>.md / .json)
├─ design/, production/                # tài liệu của Claude Code Game Studios
├─ src/
│  ├─ core/                            # MÔ PHỎNG THUẦN: không Node, không đọc thời gian thật
│  │  ├─ world.gd, rng_streams.gd, grid.gd, events.gd, run_state.gd, room_runner.gd, spawner.gd, input_frame.gd, run_decision.gd
│  │  ├─ player.gd, enemy.gd, bullet_manager.gd, chain.gd, damage.gd, status.gd, long_khi.gd
│  │  ├─ skills.gd, skill_effects.gd, relics.gd
│  │  ├─ ai/                           # lao.gd, huc.gd, ban_thang.gd, ban_toa.gd, nem_vong.gd, tach.gd, bay.gd, don_tho.gd, khien.gd
│  │  └─ boss/                         # boss_base.gd, thuong_luong.gd, ngu_tinh.gd, cao_ba_duoi.gd, ho_tinh.gd, ret_tinh.gd, moc_tinh.gd
│  ├─ run/                             # run_controller.gd (đồng hồ 60 Hz, khựng hình, tạm dừng), run_recorder.gd (ghi/phát lại)
│  ├─ input/                           # input_source.gd, joystick_logic.gd, touch_input.gd, keyboard_input.gd, script_input.gd, bot_input.gd
│  ├─ bot/                             # bot_brain.gd, bot_profiles.gd
│  ├─ meta/                            # data_db.gd, profile.gd, save_io.gd, economy.gd, unlocks.gd, achievements.gd, daily.gd
│  ├─ monetization/                    # monetization.gd, ads_provider.gd, store_provider.gd, stub_ads.gd, stub_store.gd, analytics.gd
│  ├─ view/                            # world_view.gd, enemy_view.gd, bullet_view.gd, chain_view.gd, telegraph_view.gd, fx.gd, juice.gd
│  ├─ ui/                              # hud.gd, card_pick.gd, pause.gd, revive.gd, result.gd, village.gd, chapter_select.gd, drum_tree.gd,
│  │                                   #   forge.gd, codex.gd, achievements_ui.gd, outfits.gd, shop.gd, daily_ui.gd, settings.gd, story.gd, shrine.gd, market.gd
│  ├─ audio.gd                         # autoload AmThanh
│  └─ main.gd                          # điều hướng màn hình + cờ dòng lệnh
├─ scenes/                             # main.tscn, run.tscn, village.tscn, ... (mỏng; logic ở src/)
├─ assets/                             # SINH RA bởi tools/ (commit vào repo để build không cần Python)
│  ├─ data/                            # mọi nội dung và số liệu (§5)
│  └─ shaders/                         # chop_trang, tinh_anh, ac_mong, bang_mau_trang_phuc
├─ localization/chuoi.csv
├─ tests/                              # run_tests.gd, test_*.gd, kich_ban/, ho_so/ (hồ sơ mẫu), phat_lai/ (lượt ghi sẵn)
└─ tools/                              # Godot: mo_phong.gd, phat_lai.gd, do_hieu_nang.gd, do_quai_ket.gd, pixel3.sh
   ├─ sinh_hinh/                       # Python sinh hình (.gdignore)
   ├─ sinh_am/                         # Python sinh âm (.gdignore)
   ├─ sinh_phong_so.py, kiem_mau.py, sinh_duong_boi.py, mo_phong_song_song.sh, tong_hop_mo_phong.py
   └─ out/                             # tờ tổng hợp (gitignore)
```

## 3. Kiến trúc

### 3.1. Mô phỏng tách khỏi hiển thị

- `src/core/` chứa **toàn bộ luật** dưới dạng `RefCounted`: `World` giữ người chơi, quái, đạn, vật thể, lưới ô, RNG, đồng hồ bước.
  `World.step(input: InputFrame)` tiến **đúng 1 bước = 1/60 s**. Không dùng `delta`, `Time`, `randf()` toàn cục hay engine vật lý trong `core/`.
- Mỗi bước trả danh sách **sự kiện** (`EnemyHit`, `EnemyKilled`, `PlayerHit`, `NearMiss`, `BulletSpawned`, `TelegraphStarted`, `PhaseChanged`, `RoomCleared`,
  `PickupCollected`...). Lớp `view/` và `ui/` chỉ đọc trạng thái + nghe sự kiện để vẽ, phát âm, rung.
- **Quyết định của người chơi** đi qua UI (chọn thẻ, đổi thẻ, Miếu, Chợ, hồi sinh) **không** nằm trong `InputFrame` mà là `RunDecision`
  (§7), đưa vào mô phỏng bằng `World.apply_decision(d: RunDecision)` ở **đúng bước** mô phỏng đang chờ quyết định (World ở trạng thái
  `awaiting_decision` thì `step()` không tiến đồng hồ). UI, bot và kịch bản đều tạo `RunDecision`; UI không bao giờ sửa trạng thái World trực tiếp.
- **Tất định**: cùng **tiêu đề lượt** (seed + cài đặt ảnh hưởng luật, §7) + cùng chuỗi `InputFrame` + cùng chuỗi `RunDecision` → cùng kết quả bit-đúng.
  Nhờ vậy: chạy headless nhanh (không vẽ), phát lại trọn một lượt, test hồi quy.
- **Khựng hình, chậm thời gian, tạm dừng** làm ở lớp điều khiển (`src/run/run_controller.gd`): đơn giản là không gọi / gọi ít `step()` trong vài khung hình thật.
  Mô phỏng không biết tới chúng → headless bỏ qua hoàn toàn.
- **RNG tách luồng** (`RngStreams`, mỗi luồng một `RandomNumberGenerator` seed từ seed lượt + hằng số): `map` (chọn sơ đồ), `spawn` (điểm hiện, Tinh Anh),
  `cards` (rút thẻ, Miếu, Chợ), `combat` (chí mạng, né, Rễ Trói), `ai` (lựa chọn của quái/trùm), `fx` (chỉ cho hiển thị, không ảnh hưởng luật).
  Chọn thẻ khác không làm đổi quái phòng sau.

### 3.2. Autoload

Chỉ hai: `AmThanh` (`src/audio.gd`, bus `Nhac` / `HieuUng` / `GiaoDien`) và `Monetization` (§11). Dữ liệu (`DataDB`), hồ sơ (`Profile`),
lưu (`SaveIO`) là **lớp tĩnh nạp lười** để test headless (`-s`) dùng được không cần cây cảnh (cách làm của quang-trung).

### 3.3. Luồng màn hình

`main.gd` là bộ điều hướng: một `Control` gốc thay cảnh con (`village.tscn`, `chapter_select.tscn`, `run.tscn`, ...) và xếp lớp phủ (tạm dừng, chọn thẻ).
`run.tscn` = `RunController` (`src/run/run_controller.gd`: giữ `World`, gọi `step` theo đồng hồ cố định 60 Hz tích lũy, chuyển `RunDecision`
từ lớp phủ vào World, đưa cả hai luồng vào `RunRecorder`) + `WorldView` + `HUD` + lớp phủ.

## 4. Thiết lập project

| Mục `project.godot` | Giá trị |
|---|---|
| `display/window/size/viewport_width/height` | 270 / 480 |
| `display/window/size/window_width_override/height_override` | 540 / 960 (khi chạy trên Mac) |
| `display/window/stretch/mode` / `aspect` / `scale_mode` | `canvas_items` / `expand` / **`fractional`** (Khắc gỗ & Mực HD, 06 §0.3; trước là `integer` của pixel art) |
| `display/window/handheld/orientation` | `portrait` |
| `rendering/renderer/rendering_method` (+ `.mobile`) | `gl_compatibility` |
| `rendering/textures/canvas_textures/default_texture_filter` | **`Linear Mipmap`** (3) — texture vẽ ở ×4 (ô logic 16 = 64 px texture); ảnh nhập phải bật `mipmaps/generate` (luồng D) |
| `rendering/2d/snap/snap_2d_transforms_to_pixel`, `snap_2d_vertices_to_pixel` | **`false`** (HD: vị trí lẻ, không bám pixel logic) |
| `physics/common/physics_ticks_per_second` | 60 (không dùng vật lý, chỉ để thống nhất) |
| `application/run/max_fps` | **0** (theo vsync); `display/window/vsync` bật. Mô phỏng vẫn 60 bước/s, hiển thị nội suy giữa hai bước (§8) để mượt trên màn 90/120 Hz |
| `input_devices/pointing/emulate_touch_from_mouse` | `true` (chạm bằng chuột khi thử trên Mac) |
| Boot splash | `assets/ui/khoi_dong.png`, nền `#1E1A16`, tắt logo Godot |
| Internationalization | `localization/chuoi.csv` (vi, en) |

## 5. Dữ liệu (`assets/data/`)

Mọi số liệu ở 02–04 nằm ở đây; code không chứa số cân bằng. `tools/kiem_du_lieu.gd` (và test) kiểm: id trùng, tham chiếu không tồn tại, khóa dịch thiếu,
giá trị ngoài khoảng, sơ đồ phòng sai (§6). JSON của Godot đọc mọi số thành `float` → khi cần `int` thì ép `int()` ở `DataDB`; **không** lưu seed bằng JSON.

| File | Nội dung (trường chính) |
|---|---|
| `ky_nang.json` | 30 kỹ năng: `id, hanh, bac (thuong/quy/than), chong_toi_da, trong_so (≤ 0 = không ra), trong_so_bot, mo_khoa (null hoặc id trùm), tham_so {...}`; khóa gốc `ti_le_bac {thuong, quy, than}` (02 §7.1) |
| `song_ky.json` | 5 Song Kỹ: `id, cap [hanh_a, hanh_b], trong_so?, tham_so` |
| `than_khi.json` | 5 Thần khí: `id, trong_so?, tham_so` |
| `vu_khi.json` | `he_so_moi_cap` (0,08) + `vu_khi: [...]` 4 vũ khí: `id, he_so_st, he_so_toc, dan {loai, toc, xuyen, ban_kinh, hinh}, cap3 {...}, cap5 {...}, mo_khoa, gia_nang [600,1200,2200,3500]` |
| `nguoi_choi.json` | Chỉ số gốc 02 §4.1 (`mau_toi_da, cong, toc_danh, toc_chay, chi_mang, st_chi_mang, hb_dan, hb_tuong, bat_tu_sau_trung, tran_giam_st, tang_toc, dung, dung_yen_de_danh, ra_tay, dem_ne, ne_noi_nghi, vu_khi_mac_dinh`), `long_khi {...}` 02 §3 (M2 thêm chỗ đáp: `dap_cach_quai` 40, `dap_cach_dau_trum` 96, `dap_o_thoang` 16, `bat_tu_sau_dap` 0,5), `can_dieu_khien {...}` 02 §2.1/§2.3, `hoi_sinh {mau, bat_tu, so_lan_tra_phi}` 02 §10, `doi_the {mien_phi_goc, toi_da}` 02 §7.1, `the_hoi_mau` 02 §14, `day_lui` 02 §12, `mieu {hoi_mau, ban_kinh}`, `trum_phu_hoi_mau` 02 §1.1 (khóa đầy đủ + mặc định: `docs/API.md` §14) |
| `quai.json` | `quai: [...]` 17 quái (15 + 2 quái phụ): `id, chuong, hinh, hb, mau, cham, dan, toc, gia` (null = quái phụ), `ai` (chuỗi hoặc mảng kiểu), `bay` (bool), `bay_dan` ([min, max] nếu hiện theo bầy), `tham_so_ai {...}` |
| `trum/<id>.json` | Mỗi trùm: `mau, v_tb, nguong_pha [0.66, 0.33], ten_pha? [khóa dịch theo pha], bat_tu_chuyen_pha? (1,5), manh [{id, loai: chinh\|dot\|duoi\|canh, hinh, hb, he_so_nhan (1 / 0.5), cham, khoang?}], don {id: {bao_truoc, st, ...}}, chu_ky_pha [[...], ...], ac_mong_them` |
| `chuong.json` | Mỗi chương: `thu_tu_phong` (20 loại), `so_do_phong_1` (id), `so_do_chien_dau` (12 id, gồm cả `so_do_phong_1`), `so_do_mieu` (`chung_mieu`), `so_do_cho` (`chung_cho`), `so_do_phu`, `so_do_trum`, `so_do_huong_dan` (tùy chọn, mặc định `c0_huong_dan` — phòng 0), `trum_phu`, `trum`, `quai`, `cap_toi_da_theo_phong` (tùy chọn, 20 số: rút sơ đồ chiến đấu có `cap` ≤ số đó, 0 = không lọc — lõi đọc từ M2), `tranh_khuon_lien_ke` (tùy chọn, bool: không rút sơ đồ cùng `khuon` với phòng chiến đấu liền trước — lõi đọc từ M2; mỗi lọc mà lọc hết thì bỏ lọc), `so_do_tu_phong` (tùy chọn, {id sơ đồ: phòng sớm nhất được rút}, vắng = 1, lọc cùng chỗ `yeu_to_tu_phong` — lõi đọc từ M2), `trong_so_so_do` (tùy chọn, mảng luật `{phong: [đầu, cuối], cap?, so_do?, nhan}`: nhân trọng số rút sơ đồ, các luật khớp nhân dồn; vắng / bằng nhau = rút đều — lõi đọc từ M2), `dot2_nua_doi_dien` (tùy chọn, bool: đợt 2+ hiện ở nửa phòng đối diện đợt 1 so với người chơi, lọc hết thì bỏ lọc — lõi đọc từ M2), `quai_tu_phong` ({id: phòng đầu tiên được rút}, vắng = 1), `yeu_to_tu_phong` (tùy chọn, {ký tự vật thể: phòng đầu tiên}, vd. `{"o":1,"t":1,"x":2,"\|":3,"n":3,"z":3,"^":6}` — sơ đồ có ký tự chưa mở thì chưa được rút, THIET_KE_MAN §3.7), `nhac`, `he_so_so`, `tran_dan`, `bang_mau`, `so_dot` (20 số: số đợt mỗi phòng), `gai_st`, `gai_chu_ky` |
| `meo.json` | Mẹo màn Kết quả theo nguyên nhân chết (05 §4.8): `{nguyen_nhan: [khóa dịch, ...]}` |
| `phong/<id>.json` | Sơ đồ phòng (§6). `c0_huong_dan` có thể thêm `huong_dan {di_px 64, tom_binh {so 3, mau 10, dan 4}, ca_kiem {mau 20, cham 4, bao_truoc 1.0}, oc_con {so 4}, ne_toi_da 3, dung_vach 0.3, the [3 id]}` (tùy chọn, thiếu = số 05 §7.1 — `Tutorial.DEFAULTS`) |
| `vat_the.json` | Vật tương tác + trường dòng (THIET_KE_MAN §3.4, §7.3; tùy chọn, thiếu khóa = số tài liệu): `vo {mau 3, ti_le_vo_so 0.5, vo_so 1, long_khi 3}`, `vo_dau {mau 2, chay_giay 0.6, ban_kinh 28, lan_ban_kinh 28, st_nguoi_choi 14, st_quai 60}`, `luoi {cham 0.4}`, `nuoc_nong {nguoi_choi_cham 0.25, toc_danh 0.2, quai_cham 0}` (chương 1: quái biển không chậm), `trieu {chu_ky 14, kho 8, bao_truoc 1.0}`, `so_tai_tuong {khep 5, he 0.3, mo 2, long_khi 8}`, `gai {st_quai 8, bat_quai 1}` (`bat_quai` 0 = tắt gai với quái), `tu_ngam {vo_dau_so_quai 1, vo_dau_cach_nguoi_choi 40, vo_dau_giu_them 16, vat_the_tam 120}`, `truong_dong {chi_phi_cham 2, chi_phi_gai 6}` |
| `ngan_sach.json` | `ngan_sach {goc, moi_phong}` = B(r), `chia_dot`, `chia_dot_tinh_anh`, `dot2_khi_con_toi_da`, `dot2_sau_giay`, `trong_so_quai_mac_dinh`, `uu_tien_he_so_mac_dinh`, `he_so_mau_moi_phong`, `he_so_st_moi_phong`, `tinh_anh {mau, st, toc, them_vien_quat, them_vien_toa, ti_le {thuong, ac_mong: [[phòng_từ, phòng_đến, tỉ_lệ]]}}`, `do_kho {thuong, ac_mong, luot_dau}` (mỗi độ khó `mau, st, toc_dan, vo_so`), `tran_toc_dan`, `hien_quai {thoi_gian, cach_nguoi_choi_toi_thieu}`, `the_sau_khi_hut` (giây sau khi hút vỏ sò xong tới khi lật thẻ, 0,4 — 02 §1.2; thay khóa cũ `the_sau_khi_sach`), `toi_da_quai_song`, `so_phong`, `trang_thai {tran_cham, tran_cham_trum, troi_trum_toi_da, troi_noi_nghi, chay_chu_ky, doc_chu_ky}` 02 §4.4, `trum {bat_tu_chuyen_pha, thang_sau_giay}` |
| `kinh_te.json` | Thu nhập 04 §2 (`vo_so_trong_luot {quai, quai_gia_cao, nguong_gia_cao, tinh_anh_them, sach_phong, trum_phu, trum, ban_kinh_nhat, hut_giay}`), **Chợ** (lõi đọc từ M2, thiếu = số 02 §1.3: `cho {ban_kinh 48, ky_nang_quy {gia 60, so_the 2}, hoi_mau {gia 40, ti_le 0.3}, doi_the {gia 30, so_luot 1}}` — giá gốc chương 1 Thường; lõi nhân `he_so_so` × `do_kho.vo_so` × (1 − Bạn Chài)), giá ngọc (hồi sinh, đổi thẻ), rương ngày theo thứ, trần quảng cáo |
| `mat_trong.json` | 28 ô: `mat_trong: [{id, vong, cap_toi_da, gia [..], tham_so}]` + điều kiện mở vòng. Lõi (`MetaEffects`, M2) đọc `tham_so`: **số** = cộng mỗi cấp (× cấp), **mảng** = giá trị ở cấp đó; thiếu file / khóa = số 04 §3 (`MetaEffects.DEFAULTS`, khóa: `mt_mau.mau`, `mt_cong.cong`, `mt_toc_danh.toc_danh`, `mt_toc_chay.toc_chay`, `mt_giap.giam`, `mt_hoi_phong.hoi`, `mt_nhat_so.vo_so`, `mt_chi_mang.chi_mang`, `mt_doi_the.doi_the`, `mt_khoi_dau.{bac, so_the}`, `mt_long_khi_dau.long_khi`, `mt_phuc_mieu.hoi_them`, `mt_cho_re.giam_gia`, `mt_sat_trum.st_trum`, `mt_rua_che.giam`, `mt_ne_sat.{dem, long_khi}`, `mt_the_than.than`, `mt_bon_the.so_the`, `mt_rong_lau.giay`, `mt_mau_lon.mau_pct`, `mt_cong_lon.cong`, `mt_hoi_trum_phu.hoi_them`, `mt_tinh_anh_so.he_so`, `mt_cho_them.gia`, `mt_long_mach.{mau, bat_tu}`, `mt_ngu_hanh.he_so`, `mt_trong_ho_menh.so_don`, `mt_long_huyet.{nguong, cong, toc_chay}`). Cấp ô lấy từ `ho_so.mat_trong` của tiêu đề lượt (nằm trong bản phát lại) |
| `thanh_tuu.json`, `thu_tich.json` (có `nhan`), `trang_phuc.json`, `truyen.json` (8 tranh), `thu_thach.json` (10 luật) | |

Định dạng `ac_mong_them` (null nếu không có):
```json
{ "chu_ky_pha": [["A","B","D","A","C"]] ,          // null = giữ chu kỳ Thường; có thì thay chu kỳ của từng pha (null ở pha không đổi)
  "don": { "D": { "bao_truoc": 0.6, "st": 12, ... } },   // đòn thêm, cùng lược đồ với "don"
  "gan_vao": { "G": { "don_goc": "B", "pha": [3] } },    // đòn chạy kèm khi đòn gốc chạy, không chiếm chỗ trong chu kỳ
  "bi_dong": { "G": { "pha": [1,2,3] } } }               // hiệu ứng bị động (ví dụ Hồ Tinh G)
```
(Chú thích `//` chỉ để đọc; file thật là JSON chuẩn.)

Ví dụ một dòng `ky_nang.json`:
```json
{ "id": "kim_da_tia", "hanh": "kim", "bac": "thuong", "chong_toi_da": 3, "trong_so": 10, "trong_so_bot": 12,
  "mo_khoa": null, "tham_so": { "them_tia": 1, "he_so_st": 0.85, "khoang_cach": 6 } }
```
Hiệu ứng kỹ năng viết trong `skill_effects.gd`: một bảng `id → đối tượng xử lý` với các móc `on_fire(volley)`, `on_hit(hit)`, `on_kill(enemy)`,
`on_damaged(hit)`, `on_room_clear()`, `tick()`; tham số đọc từ `tham_so`. Mô tả chữ dùng cùng `tham_so` (05 §9).

## 6. Phòng

- Mỗi sơ đồ `assets/data/phong/<id>.json`: `{ "id", "chuong" (0 = dùng chung), "loai": "chien_dau|phu|trum|mieu|cho|huong_dan", "luoi": [26 chuỗi × 16 ký tự],
  "quai_cho_phep": [...] (mặc định cả chương), "gioi_han": {"ca_kiem": 1}, "uu_tien": {"sua_lua": {"trong_so": 3, "diem": "b"}} }`.
  `uu_tien`: nhân trọng số rút loại quái đó (mặc định ×3; trọng số gốc mỗi loại 10) và tùy chọn chỉ định loại điểm hiện (`s`, `b`, `h`).
  `gioi_han` là giới hạn **cả phòng** (mọi đợt cộng lại — `RoomRunner.wave_counts`).
- **Khóa thiết kế màn mới** (THIET_KE_MAN §6, `mau_phong_c1.json`; đều tùy chọn): `"ten"` (tên đọc), `"cap": 1–3` (cấp sơ đồ, nhịp §3.7), `"yeu_to": [...]`
  (ghi chú — lõi tự suy yếu tố từ ký tự lưới), `"trieu": {"chu_ky", "kho", "bao_truoc"}` (ghi đè nhịp triều `vat_the.json` cho riêng sơ đồ này — lõi đọc),
  và **lớp trang trí chỉ để vẽ** (lõi bỏ qua, không vào băm): `"san": "cat|hang|tro|..."` (bộ tile sàn), `"toi": 0.5–1.0` (độ tối lớp nền, chỉ nhân vào nền),
  `"diem_nhan": [{"loai", "x", "y", "w", "h"}]` (điểm nhấn 8–12 ô vẽ chồng lên ô của nó, 06 §0.3), `"trang_tri": {"cau": [[x, y], ...], ...}` (vật trang trí
  theo ô: cầu đá...). Đổi lược đồ: luồng A cập nhật mục này + `docs/API.md`.
- **Cửa lệch**: `D` là 3 ô liền ở hàng 0 **ở bất kỳ cột nào** (không bắt buộc cột 6–8); lõi đọc `grid.door_cells` (đích bot / DemoPilot = ô giữa). **Viền** được là
  `#` hoặc `~` (biển mở; đạn bay ra khỏi khung phòng thì tan — ô ngoài lưới chặn đạn).
- Sơ đồ dùng chung: `c0_huong_dan`, `chung_mieu`, `chung_cho` (03 §3.1).
- Ký hiệu lưới:

  | Ký tự | Nghĩa |
  |---|---|
  | `#` | Tường / cột / đá — chặn đi, chặn đạn |
  | `.` | Sàn |
  | `~` | Nước sâu / vực — chặn đi bộ, không chặn đạn, quái bay qua được |
  | `,` | Nước nông (Hồ Tinh pha 3 tạo ra lúc chạy) |
  | `^` | Gai — đi được, mất máu |
  | `P` | Chỗ đứng đầu phòng của người chơi (sàn) |
  | `D` | Cửa (3 ô liền ở hàng 0) |
  | `s` / `b` / `h` | Điểm hiện quái mặt đất / quái bay (được trên `~`) / điểm cao cho Khỉ |
  | `L` `T` `M` `C` `B` | Lò rèn (đi qua được) / trống đồng trên giá (vật thể: chặn đi, không chặn đạn) / Miếu / Chợ / điểm trùm |
  | `o` | **Vò sành** — chặn đi (cả quái bay) + chặn đạn; mỗi viên đạn bất kỳ phe là 1 đòn (đạn xuyên cũng 1, dừng ở vò); 3 đòn thì vỡ thành sàn: 50% 1 vỏ sò, 50% +3 Long Khí |
  | `x` | **Vò dầu rái** — như `o` nhưng 2 đòn; vỡ → cháy âm ỉ 0,6 s (vòng đỏ r 28, báo trước thật) → nổ: người chơi −14, quái thường −60; lan sang vò dầu trong 28 px. Tự ngắm ưu tiên khi ≥ 2 quái trong vòng nổ, người chơi ngoài 40 px, có đường bắn |
  | `\|` | **Cọc đáy** — chặn đi bộ (người, quái đi bộ; quái bay qua), không chặn đạn, không phá được; Cá Kiếm húc trúng thì choáng như tường |
  | `n` | **Lưới chài** — đi được, người và quái đi bộ chậm 40%; Hóa Rồng lướt qua thì xé (thành sàn) |
  | `t` | **Bãi triều** — chu kỳ 14 s: khô 8 s → bọt báo trước 1,0 s → nước nông 5 s → rút; lệch pha theo luồng `map`, phòng bắt đầu ở pha khô; sạch phòng thì rút hẳn; không bao giờ thành nước sâu |
  | `z` | **Sò tai tượng** — chặn đi + đạn; khép 5 s → hé 0,3 s → mở 2 s (chung nhịp cả phòng); đạn người chơi trúng lúc mở: +8 Long Khí, mỗi sò một lần mỗi phòng |

  Nước nông `,` (và `t` khi dâng): người chơi chậm 25%, **+20% tốc đánh**; chương 1 quái biển không chậm. Gai `^`: **quái đi bộ cũng mất máu** (`vat_the.gai.st_quai`
  mỗi `gai_chu_ky`; `vat_the.gai.bat_quai` = 1, bật từ 19/10) — AI quái đi bộ đi theo `NavField` (chi phí gai 6) nên tránh gai; quái lao/húc
  (Ốc Con, Cá Kiếm) đi thẳng qua thì dính. Ma trận "chặn gì" và số liệu: THIET_KE_MAN §3.3–§3.4; trạng thái động ở `Props`
  (`src/core/props.gd`), có trong băm, dựng lại mỗi đầu phòng (lưu đầu phòng không chép thêm gì).

- Ví dụ `c1_02` (rút gọn hàng giữa):
  ```
  "######DDD#######",
  "#..............#",
  "#..s.......s...#",
  "#...##....##...#",
  "#...##....##...#",
  "#......b.......#",
  ...
  "#.......P......#",
  "################"
  ```
- **Kiểm tra tự động** (test `test_phong.gd`). **Mọi sơ đồ**: kích thước đúng 16 × 26; viền là `#` trừ `D`; có đúng 1 `P`; flood-fill đi bộ từ `P` tới được
  mọi ô đi được (`.`, `,`, `^`, `P`, `L`, `s`, `h` và ô kề `T`/`M`/`C`); không ô đi được nào bị bao kín; mọi điểm hiện cách `P` ≥ 48 px. Thêm theo `loai`:

  | `loai` | Luật thêm |
  |---|---|
  | `chien_dau` | `D` 3 ô ở hàng 0, flood-fill tới ô ngay dưới cửa; ≥ 8 điểm `s`/`b`; nếu `quai_cho_phep` có `khi_nem` thì ≥ 3 điểm `h`; `so_do_phong_1` không có `^` |
  | `phu` | Có `B`; có `D` (mở sau khi trùm phụ chết); ký tự cơ chế nếu trùm cần (`~` hồ cho `c1_phu`) |
  | `trum` | Có `B`; **không có `D`** (thắng là sang tranh); ký tự cơ chế: `L` ×2 cho `c1_tru`, `T` ×4 cho `c3_tru` (đúng 4 vị trí hình vuông 03 §5.1, flood-fill tới ô kề mỗi `T`); vùng `~` của `c1_tru` không tính là ô đi được |
  | `mieu` / `cho` | Có `M` / `C`; có `D`; không cần `s`/`b` |
  | `huong_dan` | Có `D`; ≥ 4 điểm `s`; có ít nhất 1 khối `#` giữa phòng (dạy chặn đạn, 05 §7.1) |

- `RoomRunner` dựng phòng: phòng 1 dùng `so_do_phong_1`; các phòng chiến đấu khác chọn theo luồng RNG `map` trong `so_do_chien_dau`, **không trùng 5 sơ đồ
  chiến đấu gần nhất** và ưu tiên sơ đồ không có trong 8 gần nhất (phòng 1–10 không lặp khi bể ≥ 9; danh sách gần đây lưu trong lượt, 04 §8); rút đợt quái theo ngân sách (02 §8), `quai_cho_phep`, `uu_tien`; chọn điểm hiện theo luồng
  `spawn`, quản lý đợt 2, cửa, phần thưởng, chuyển phòng, lưu đầu phòng (04 §8).

## 7. Nhập liệu

- `InputSource` (lớp gốc): mỗi bước trả `InputFrame { move: Vector2 (độ dài 0–1), ultimate: bool }` — chỉ điều khiển trong trận.
  Mọi lựa chọn khác đi qua `RunDecision` (dưới); `BotInput` và `ScriptInput` sinh cả hai luồng.
  Bản cài: `TouchInput`, `KeyboardInput`, `ScriptInput` (kịch bản chạm), `BotInput`. `RunController` gộp Touch + Keyboard khi chơi thật.
- `JoystickLogic` (thuần, test được): nhận sự kiện chạm thô (`down/move/up`, vị trí logic, thời điểm theo bước mô phỏng) → vector di chuyển theo 02 §2.1
  và cờ chạm đúp theo 02 §2.3. `TouchInput` và `ScriptInput` đều đẩy sự kiện thô vào **cùng** `JoystickLogic` → kịch bản chạm kiểm được cả luật chạm đúp.
- Test đơn vị chạm đúp: các chuỗi chạm "nhấc–đặt lại khi đang chạy" (giữ > 150 ms hoặc kéo > 6 px) **không** kích hoạt; chạm đúp đúng luật thì kích hoạt.
- **Quyết định** (`core/run_decision.gd`): `RunDecision { step: int, kind: String, value: Variant }`. `step` là số bước mô phỏng lúc quyết định được áp.

  | `kind` | `value` | Khi nào |
  |---|---|---|
  | `card` | 0 / 1 / 2 (/ 3 với Bốn Phương) | Chọn thẻ kỹ năng (cả phòng 0) |
  | `reroll` | `"free"` / `"ad"` / `"gem"` | Đổi thẻ (02 §7.1); `ad` chỉ ghi khi quảng cáo đã trả `ok` |
  | `shrine` | `"heal"` / `"relic"` | Miếu |
  | `market` | id món / `"leave"` | Mua ở Chợ, rời Chợ |
  | `revive` | `"ad"` / `"gem"` / `"no"` | Bảng Hồi sinh? (Long Mạch Hộ Mệnh tự động, không là quyết định) |
  | `start_bonus` | 0 / 1 / 2 | Mặt Trống Hành Trang: chọn kỹ năng đầu lượt |
  | `quit` | `"abandon"` | Bỏ lượt |

  World chỉ nhận quyết định hợp lệ với trạng thái chờ hiện tại (sai thì báo lỗi trong test, bỏ qua trong bản phát hành).
- Ghi lượt: `RunRecorder` (`src/run/run_recorder.gd`) ghi `user://phat_lai/<thời điểm>.json`:
  ```json
  { "phien_ban_luat": 1, "seed": "<int64 dạng chuỗi>", "chuong": 1, "do_kho": "thuong", "thu_thach": null,
    "cai_dat_luat": { "hoa_rong_tu_dong": false, "luot_dau_tien": false },
    "ho_so": { "mat_trong": {...}, "vu_khi": {...}, "ky_nang_mo": [...] },
    "vu_khi_chon": "lao_dong",                    // vũ khí mang vào lượt
    "go_loi": { "bat_tu": true },                 // chỉ kiểm thử (--bat-tu); nằm trong tiêu đề vì đổi luật
    "dau_phong": "<var_to_str trạng thái đầu phòng>",  // chỉ khi lượt được tiếp tục từ bản lưu: phát lại bắt đầu từ đây
    "tao_boi": { "cong_cu": "DemoPilot", "seed": "...", "giay": 150, "bat_tu": true },  // chỉ bản ghi sinh bằng phat_lai.gd --tao
    "dau_van": { "du_lieu": "<sha256 assets/data/**/*.json>", "loi": "<sha256 src/core/**/*.gd>" },  // M2, phat_lai.gd ghi: lệch thì báo "data đổi" / "lõi đổi" / "y nguyên → lỗi tất định"
    "input": [[step, mx, my, ult], ...],          // InputFrame nén: chỉ ghi bước có giá trị đổi; mx, my = move × 256
    "decisions": [[step, "card", 1], ...],        // step tuyệt đối; kể cả "quit" lúc đang chơi
    "so_buoc": 9000,                              // bước cuối (phát lại chạy tới đây)
    "bam_cuoi": "<băm trạng thái cuối>" }
  ```
  Seed lưu dạng **chuỗi** (JSON của Godot làm mất `int` 64 bit). `tools/phat_lai.gd` chạy lại trọn lượt. Định dạng này dùng cho `tests/phat_lai/*.json`
  **ngay từ M0b** (khi đó `decisions` có thể rỗng).

## 8. Mô phỏng chi tiết

| Hệ thống | Cách làm |
|---|---|
| Lưới ô | `Grid` 16 × 26 mảng byte loại ô; tia đường bắn bằng DDA; va chạm tròn–ô bằng đẩy ra theo trục |
| Người chơi | Vị trí, vận tốc (tăng tốc 0,06 s, dừng 0,04 s), trạng thái `moving / windup / attacking / dragon / dead`, hồi đòn, bất tử |
| Quái | `Enemy` dữ liệu + một đối tượng AI theo kiểu (9 kiểu, file trong `core/ai/`), mỗi kiểu là máy trạng thái nhỏ với tham số từ `tham_so_ai`. Va chạm quái–tường như người chơi; quái đẩy nhau nhẹ (tách tâm) |
| Trường dòng | `NavField` (`world.nav`, THIET_KE_MAN §7.3): khoảng cách có trọng số (Dial, 4 hướng; sàn 1, nước nông / lưới / triều dâng 2, gai 6) từ mọi ô tới ô đích, đệm theo `grid.version` (tăng khi vò vỡ, lưới rách, cửa mở, triều đổi) → dựng lại ngay khi vật cản đổi. **Mọi AI quái đi qua đây** (`AIKit.nav_dir` / `chase_step` / `shoot_spot_dir` của luồng B gọi `world.nav`; BFS riêng cũ của B đã xóa 19/10): quái đi bộ bước sang ô kề nhỏ nhất (chéo chỉ khi hai ô cạnh qua được và không đắt hơn), thấy thẳng thì đi thẳng; quái lao/húc giữ đường thẳng (để dụ vào cọc, gai). Đo: `tools/do_quai_ket.gd` — 0% cặp (điểm hiện, chỗ đứng) kẹt trên 16 sơ đồ (lái thẳng cũ 16%) |
| Vật tương tác | `Props` (`world.props`): máu vò, ngòi vò dầu, nhịp triều, nhịp sò, nhịp gai với quái; tự ngắm có vật thể `World.select_aim` (§6) |
| Đạn | `BulletManager`: **mảng cấu trúc rời** (`PackedVector2Array` vị trí/vận tốc, `PackedFloat32Array` bán kính/sát thương/tuổi, `PackedInt32Array` cờ) cho đạn địch (trần 256) và đạn người chơi (trần 160). Không `Area2D`, không Node mỗi viên. Đạn lái (lửa cáo, Long Châu) có thêm trường hướng/tốc quay. Va chạm: đạn địch × hitbox người chơi (+ mai rùa); đạn ta × quái (vòng lặp thẳng, ≤ 16 quái) |
| Báo trước | `Telegraph` (loại vòng/vạch/quạt/dải, vị trí, kích thước, thời gian còn) — là dữ liệu mô phỏng; bot đọc được; view vẽ |
| Chuỗi đốt | `Chain`: N đốt bám theo đầu với khoảng cách cố định (theo vết đường đi), mỗi đốt có hitbox, hệ số nhận sát thương và sát thương chạm riêng (`manh[]`, §5). Dùng cho Ngư Tinh, Thuồng Luồng, Rết Tinh, đuôi Hồ Tinh/Cáo Ba Đuôi, cành Mộc Tinh, rồng Hóa Rồng. **Một trùm = một mục tiêu** (02 §2.2): tự ngắm chọn mảnh chính nếu có đường bắn, không thì đốt gần nhất có đường bắn. Mỗi viên đạn ta mang tập `da_trung` (id thực thể); trúng bất kỳ mảnh nào của một trùm thì thêm id trùm vào tập → viên đó không gây sát thương cho trùm này lần nữa (Rìu Xéo: tập riêng cho lượt đi và lượt về). Hệ số lấy theo mảnh trúng đầu tiên |
| Trùm | `BossBase` (máu, ngưỡng pha, bất tử chuyển pha 1,5 s, hàng đợi đòn theo `chu_ky_pha`) + script riêng mỗi trùm cho cơ chế (lò rèn, sắt nung, nước dâng, trống) |
| Sát thương | `Damage.resolve()` thuần theo 02 §11; trả cấu trúc `Hit` cho sự kiện và số nổi |
| Kỹ năng | `Skills` giữ danh sách (id, số chồng); `SkillEffects` gắn móc. Song Kỹ kiểm điều kiện mỗi khi lấy kỹ năng |
| Tối ưu | Quái ≤ 16, đạn tổng ≤ 416 → mỗi bước < 0,5 ms trên M1 (đo bằng `do_hieu_nang.gd`); headless mục tiêu ≥ 30 lần thời gian thực |

**Hiển thị**: đạn vẽ bằng **`MultiMeshInstance2D`** (một MultiMesh cho mỗi texture đạn, cập nhật transform từ mảng mỗi khung); quái là pool 16 `Sprite2D`
(+ bóng); đốt chuỗi là pool `Sprite2D`; hạt là pool `CPUParticles2D` (trần 300 hạt); báo trước vẽ bằng `draw_*` một Node. Nội suy vị trí giữa hai bước
mô phỏng để mượt trên màn 90/120 Hz.

## 9. Kiểm thử

Mọi lệnh chạy ở gốc repo. Chi tiết từng bước và giá trị mong đợi sẽ ở `docs/TESTING.md` (viết ở M0, cập nhật mỗi mốc).

### 9.1. Test tự động headless
```bash
GODOT --headless --path . --import
GODOT --headless --path . -s res://tests/run_tests.gd        # phải in "N test, M kiểm tra, 0 lỗi", mã thoát 0
```
Bộ test tối thiểu: công thức sát thương (02 §11, ví dụ tính tay), trạng thái, từng kỹ năng (bắn đúng số tia, đúng hệ số), Song Kỹ điều kiện, rút thẻ
(phân bố bậc trên 10.000 lần ±2%), chạm đúp (§7), ngân sách phòng, sơ đồ phòng (§6), dữ liệu (§5), kinh tế (thu nhập lượt mẫu), lưu/tải (§9.6),
**tất định** (§9.2), khóa dịch đủ cả vi và en, màu đạn dành riêng (gọi `tools/kiem_mau.py` qua `OS.execute` nếu có Python, không có thì bỏ qua có cảnh báo),
chặn chuỗi cấm trong `chuoi.csv` và mô tả store (`South China Sea`, `Archero`), nhãn nguồn: `kiem_du_lieu.gd --release` lỗi nếu còn mục `chua_doi_chieu`
trong `truyen.json`/`thu_tich.json` (chạy trong bước build release, không chạy ở bản dev).
Công cụ (story 006, 29/10): `GODOT --headless --path . -s res://tools/kiem_du_lieu.gd -- --release` — nhãn nguồn của mọi tệp dữ liệu mang `nhan`
(truyen.json gồm lời kết `ket`, thu_tich.json, `trum/*.json`; nhãn ngoài 4 giá trị là lỗi), chuỗi cấm trong `chuoi.csv`, mô tả store
(`production/release/mo-ta-store.md` hoặc `--mo-ta-store=<tệp>`) và chữ dữ liệu. Mã thoát 0 ĐẠT · 1 LỖI · 2 KHÔNG ĐÁNH GIÁ (thiếu đầu vào —
không bao giờ in ĐẠT cho phần không chạy được). Không `--release`: `chua_doi_chieu` chỉ cảnh báo. Chi tiết: `docs/TESTING.md` §7.

### 9.2. Tất định và phát lại
`tests/phat_lai/*.json` (định dạng §7: tiêu đề lượt + `input` + `decisions` + băm trạng thái cuối). Test: chạy lại → băm phải khớp. Có ít nhất một bản ghi
trọn lượt chương 1 (có chọn thẻ, đổi thẻ, Miếu, Chợ, hồi sinh). Đổi luật có chủ ý thì tăng `phien_ban_luat` (`RunState.RULES_VERSION`) và ghi lại bằng
`tools/phat_lai.gd --ghi-lai`: vì `input`/`decisions` theo bước tuyệt đối, bản ghi có `tao_boi` được **sinh lại** từ tham số đó dưới luật mới; bản ghi
lượt thật (không `tao_boi`) chỉ chép băm mới khi phát lại vẫn không lỗi. Phát lại bản ghi khác `phien_ban_luat` hiện tại là lỗi.

### 9.3. Bot tự chơi
- `BotInput` + `BotBrain`, quyết định 20 lần/giây: thử **16 hướng + đứng yên**, dự đoán vị trí mọi đạn (tuyến tính, đạn lái xấp xỉ) và vùng báo trước
  trong tầm nhìn trước `T`, chấm điểm = nguy hiểm (khoảng cách nhỏ nhất tới đạn/vùng) + phạt sát tường + thưởng đứng yên khi an toàn (để bắn) + giữ khoảng
  cách 70–120 px với quái gần nhất; sạch phòng thì đi vào cửa. Chọn thẻ theo `trong_so_bot` + thưởng cộng hưởng; Miếu: hồi nếu máu < 50%; Chợ: mua hồi
  máu nếu máu < 50%, còn lại mua kỹ năng; Hóa Rồng khi ≥ 3 quái trong 96 px hoặc đang đánh trùm. Biết cơ chế trùm: lấy sắt nung khi miệng sắp há, đi
  vòng 4 trống khi trống đã nghỉ xong, ở Hồ Tinh pha 2 áp sát bản có đuôi lửa. Mọi lựa chọn của bot là `RunDecision` (§7).
- Mức bot (`bot_profiles.gd`):

  | Mức | Trễ phản xạ | Tầm nhìn trước T | Nhiễu hướng | Dùng để |
  |---|---|---|---|---|
  | `de` | 0,35 s | 0,3 s | ±25° | Người mới |
  | `trung_binh` | 0,20 s | 0,5 s | ±12° | **Chuẩn cân bằng** (02 §13) |
  | `gioi` | 0,10 s | 0,7 s | ±5° | Trần kỹ năng |
  | `hoan_hao` | 0 | 1,0 s, biết trước đạn sắp bắn | 0 | Chứng minh mọi đòn né được |

- Mô phỏng nhanh không hình:
  ```bash
  GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuong=1 --lan=100 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --seed-dau=1 --ra=../bao-cao/mp_c1.json
  ../tools/mo_phong_song_song.sh 8 --chuong=1 --lan=500 --bot=trung_binh --ho-so=res://tests/ho_so/vong1_day.json
  python3 tools/tong_hop_mo_phong.py bao-cao/mp_*.json     # bảng: tỉ lệ thắng, phòng chết trung vị, thời gian phòng/trùm, sát thương nhận, tỉ lệ chọn/thắng theo kỹ năng
  ```
  Mỗi lần đổi số liệu: 100 lượt/chương; trước mỗi mốc: 500 lượt/chương (8 tiến trình song song ≈ 25 phút). Hồ sơ mẫu trong `tests/ho_so/`:
  `trong`, `vong1_day`, `giua_game` (vòng 1 đầy + vòng 2 nửa, vũ khí cấp 3), `day_du`. Báo cáo có thêm: DPS hiệu dụng đo được ở phòng 10/20 (so với 02 §11.1),
  số lần phá giáp Mộc Tinh, số lần ném trúng sắt nung.
- **Mô phỏng chuỗi lượt** (tiến trình meta, 04 §9): bot chơi liên tiếp từ hồ sơ trống, sau mỗi lượt tự tiêu tiền rồi chọn chương/độ khó như người chơi
  (chương cao nhất đã mở chưa thắng, rồi Ác Mộng), in giờ chơi mô phỏng tới từng mốc 04 §9:
  ```bash
  GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=khong --bot=trung_binh --seed-dau=1 --ra=../bao-cao/chuoi_khong_qc.json
  GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=moi_luot --bot=trung_binh --seed-dau=1 --ra=../bao-cao/chuoi_qc.json
  ```
  `--tieu-tien=tham_lam`: luôn mua thứ rẻ nhất đang mua được theo thứ tự ưu tiên cố định (ô Mặt Trống vòng thấp trước, rồi vũ khí đang dùng).
  `--quang-cao=khong|moi_luot`: không bao giờ / luôn nhận "+50% vỏ sò" và rương ngày bằng quảng cáo. Giờ chơi = tổng thời gian mô phỏng của các lượt.
  `--nguoi-moi=N` (29/10, mặc định 3): N lượt đầu đời chơi bằng bot `de` (người mới) rồi mới tới `--bot` — `trung_binh` thắng lượt đầu đời (quái ×0,8)
  ≈ 58%, `de` ≈ 10% và chết trung vị phòng 14 (đúng 04 §9 "lượt đầu chết trung vị phòng 11–14"). `--nguoi-moi=0` = cả chuỗi một mức như trước.
- **Bot thắng không có nghĩa người thắng**: hệ số hiệu chỉnh lấy từ lượt chơi thử của chủ dự án (ghi trong `bao-cao/`).

### 9.4. Kịch bản chạm giả lập (có hình, macOS)
```bash
tools/pixel3.sh chay --kich-ban=res://tests/kich_ban/co_ban.txt --seed=5   # Pixel 3 (từ 19/10)
```
(Từ 19/10 chủ dự án cấm mở cửa sổ Godot trên Mac: kịch bản / bot có hình / quay chạy trên Pixel 3 qua `tools/pixel3.sh`, Mac chỉ `--headless` — docs/TESTING.md §2, §5.) Lệnh, mỗi dòng một lệnh, `#` là chú thích; toạ độ là px logic màn hình:

| Lệnh | Ý nghĩa |
|---|---|
| `cham X Y` | Chạm nhanh (down → up sau 3 bước) |
| `giu X Y` / `keo DX DY GIAY` / `nha` | Đặt ngón / kéo ngón đang giữ một đoạn trong thời gian cho trước / nhấc ngón — đi qua `JoystickLogic` thật |
| `cham_dup X Y` | Hai cú gõ đúng luật chạm đúp |
| `cho GIAY` | Chờ theo thời gian mô phỏng |
| `cho_the` / `cho_mieu` / `cho_phong` / `cho_hoi_sinh` / `cho_ket_qua` | Chờ tới màn chọn thẻ / Miếu / phòng mới / Hồi sinh? / kết quả (hết giờ 120 s thì báo lỗi, đếm cả lúc World đứng chờ quyết định; người chơi chết khi đang chờ thẻ / Miếu / phòng → lỗi ngay) |
| `chon_hoi_sinh khong\|qc\|ngoc` | Chọn ở bảng Hồi sinh? (`no` / `ad` / `gem`) |
| `chon N` | Chạm thẻ thứ N (Miếu: 1 hồi máu / 2 Thần khí; Chợ: món thứ N còn bày, món cuối = Đi tiếp; Hành Trang: thẻ N) |
| `cho_cho` / `cho_hanh_trang` / `mua <id>` / `roi_cho` / `doi_the` | (M2) Chờ bảng Chợ / chờ chọn kỹ năng đầu lượt / mua món id ở Chợ / Đi tiếp / đổi thẻ miễn phí |
| `cho_vach` / `cho_huong_dan <bước>` | (M2) Chờ một vạch báo trước mới / chờ bước phòng 0 (`di, ban, vach_do, hoa_rong, ra_cua`, `-` = đã rời phòng 0) — `huong_dan.txt` |
| `nut <chữ>` | Chạm nút có đúng chữ đó |
| `anh <file.png>` | Chụp màn hình vào `user://anh/` (kèm `<file>.json` vị trí đạn để kiểm đọc được) |
| `kiem <muc>` | In `KIỂM dòng N: <muc> = <giá trị>`; `muc` ∈ `mau, long_khi, phong, vo_so, ky_nang, vi_tri, so_quai, so_dan, man_hinh, trum_pha, tien, vat_the, vo_dau`, M2 `huong_dan, huong_dan_ca, dai_huong_dan, goi_y, cho, doi_the, hoi_sinh, sat_nung` (đủ danh sách: docs/API.md `ScriptInput.check_value`) |
| `mo_lai` | (M2) Tắt app rồi mở lại: bỏ lượt đang chạy (không ghi thêm), đọc lại hồ sơ + lượt lưu từ đĩa, tiếp tục như người chơi mở app (đầu phòng đã lưu; chết chưa chọn thì bảng Hồi sinh?) — `luu_giua_luot`, `chet_tat_app` |
| `thoat` | Thoát |

Giá trị mong đợi của từng file ghi ở `tests/kich_ban/README.md`. Kịch bản tối thiểu: `co_ban.txt` (đi, đứng bắn, chọn thẻ), `cham_dup.txt` (chạm đúp đúng/sai luật),
`huong_dan.txt` (lần đầu: phòng 0 → phòng 1, `--moi --menu`; kiểm đủ các bước 05 §7.1, gồm bước 3b vạch đỏ: chưa né thành công thì chưa sang bước 4),
`luu_giua_luot.txt` (về Làng giữa lượt, mở lại, tiếp tục đúng phòng), `chet_tat_app.txt` (để máu về 0, thoát app khi đang ở bảng Hồi sinh?, mở lại:
`kiem man_hinh` phải là Hồi sinh?/Kết quả, không phải phòng; máu không hồi), `mieu_cho.txt`,
`trum_ngu_tinh.txt` (`--phong=20 --ky-nang=... --bat-tu`: vào pha 3, nhặt sắt nung, ném trúng), `mat_trong.txt` (khắc ô, trừ tiền), `cua_hang_stub.txt`.

### 9.5. Máy tự chơi có hình và ảnh chụp
```bash
tools/pixel3.sh chay --tu-dong=trung_binh --chuong=1 --toc=4                       # bot chơi có hình trên Pixel 3, tua ×4
GODOT --path . -- --chuong=3 --phong=20 --seed=2 --tu-dong --cho=40 --anh=moc_tinh.png   # chụp vào user://anh/moc_tinh.png rồi thoát
python3 tools/kiem_doc_duoc.py "$HOME/Library/Application Support/Godot/app_userdata/<tên project>/anh/moc_tinh.png"
# thu nhỏ 50% (lọc hộp), mỗi viên đạn trong .json phải còn ≥ 1 pixel màu lõi dành riêng (ΔE00 < 10); chạy cả với --do-kho=ac_mong (bảng màu đêm).
# Ảnh Hồ Tinh pha 2: dấu đuôi lửa của bản thật phải còn ≥ 2 pixel màu lửa cáo ở 50% (cả Thường và Ác Mộng) — cờ --ho-tinh (đọc khóa `trum` của json; docs/TESTING.md §6).
# Mã thoát: 0 mọi ảnh ĐẠT, 1 có TRƯỢT, 2 có KHÔNG ĐÁNH GIÁ (thiếu/rỗng json) mà không TRƯỢT. Tự kiểm: --tu-kiem. Chi tiết: docs/TESTING.md §6.
```
`--anh=<tên>`: tên file trong `user://anh/`; nếu bắt đầu bằng `/` thì là đường dẫn tuyệt đối (dùng cho thư mục tạm của agent). Lệnh `anh` trong kịch bản chạm theo cùng luật.
Cờ dòng lệnh (`main.gd`): `--moi` (xóa hồ sơ), `--menu`, `--seed=N`, `--chuong=`, `--phong=`, `--do-kho=thuong|ac_mong`, `--thu-thach=YYYYMMDD`, `--luyen-trum=<id trùm>`, `--ngay=YYYYMMDD` (ghim ngày hôm nay), `--vu-khi=`,
`--ky-nang=a,b`, `--than-khi=`, `--vo-so=N` (vỏ sò trong lượt lúc vào), `--bat-tu`, `--toc=N`, `--tu-dong[=mức]`, `--kich-ban=`, `--anh=` + `--cho=`, `--ho-so=`, `--ngon-ngu=vi|en`, `--mo-het`.
Ảnh chụp lưu vào thư mục dữ liệu người dùng của Godot trên Mac (`~/Library/Application Support/Godot/app_userdata/<tên project>/anh/`).
Agent kiểm thử đọc ảnh (công cụ Read xem được PNG) và mô tả bất thường: chữ cắt, nút chồng, đạn khó thấy, hình sai chỗ.

### 9.6. Lưu và tải
Test: lưu đầu phòng → tải → chơi tiếp bằng cùng `input` **và cùng `decisions`** → cùng băm như chơi liền; máu về 0 → `luot_choi.txt` có `cho_hoi_sinh = true`
và tải lại không vào phòng; hồ sơ hỏng → đọc `.bak`; `save_version` cũ → hàm chuyển đổi chạy; `tests/ho_so/trong.json` có đủ mọi khóa của 04 §8.

### 9.7. Agent chơi thử
Ở cuối M1, M2, M3, M4, M5: một agent **khác** agent lập trình chơi bằng kịch bản chạm + bot có hình + xem ảnh, chấm theo phiếu dưới (chép vào
`docs/TESTING.md` ở M0b): đã tay, đọc được, công bằng khi chết (0–10 mỗi mục), nhịp phòng, độ khó cảm nhận, danh sách lỗi (chặn / thường / nhỏ).
Báo cáo vào `bao-cao/YYYY-MM-DD-choi-thu-<mốc>.md`. **Đạt** khi ba mục chấm điểm đều ≥ 7 và 0 lỗi chặn.

| Điểm | Đã tay | Đọc được | Công bằng khi chết |
|---|---|---|---|
| 0 | Trúng đòn không có phản hồi thấy/nghe được; điều khiển trễ hoặc trôi | Không phân biệt được đạn địch với nền ở nhiều cảnh | Chết mà không biết vì sao |
| 4 | Có chớp trắng/số nổi/tiếng nhưng nhạt hoặc lệch nhịp; dừng tay không bắn ngay | Đạn đọc được ở cảnh thường, lẫn ở cảnh trùm hoặc Ác Mộng | Biết vì sao nhưng nhiều lần không né được dù đã đọc đúng |
| 7 | Mọi phản hồi 02 §12 có mặt và khớp nhịp; né sát có "Né!"; chuyển chạy–bắn không vướng | Mọi đạn và vạch báo trước đọc được ở mọi cảnh đã chơi, kể cả ảnh 50% | Mỗi lần chết đều chỉ ra được đòn nào và lẽ ra phải né thế nào |
| 10 | Muốn chơi tiếp chỉ vì cảm giác đánh; Hóa Rồng và hạ trùm có cao trào rõ | Đọc được ngay lần đầu thấy đòn mới, không cần học | Chết luôn thấy là lỗi của mình; màn Kết quả nói đúng nguyên nhân |

## 10. Hiệu năng

| Chỉ tiêu | Mục tiêu |
|---|---|
| Khung hình | 60 fps ổn định trên máy cỡ Pixel 3 / iPhone 11 trong cảnh xấu nhất (60 đạn + 12 quái + 300 hạt + trùm) |
| Bước mô phỏng | ≤ 0,5 ms trên Mac M1, ≤ 2 ms trên Pixel 3 |
| Draw call | ≤ 60 trong trận |
| Bộ nhớ | ≤ 400 MB PSS cho bản 1.0 (~~≤ 250 MB~~), đo cuối phòng 10 bản release trên Pixel 3 |
| Dung lượng app | ≤ 150 MB cho bản 1.0 (~~≤ 80 MB~~); nhạc OGG ≤ 12 MB |
| Khởi động | ≤ 3 s tới Làng |

**Dung lượng app — quyết định 30/10 (chủ dự án giao main session, story 007 vòng 2):** ngân sách bản 1.0 là **≤ 150 MB** (APK/AAB gốc),
thay ~~80 MB~~. Lý do: Google Play giới hạn **200 MB** cho phần tải gốc (base) — 150 MB vẫn chừa ~50 MB dự phòng cho bản cập nhật; 45 nền
phòng nướng sẵn 1216 × 2496 (×4 HD) là phần lớn dung lượng, và các cách xuống 80 MB đều đổi thứ khác (nền ×3 mềm thấy rõ, hoặc tách gói).
Play Asset Delivery theo chương (chương 2–3 là gói tải sau) **hoãn sang phiên bản sau** — cần Gradle build + AAB. Đo và cách làm:
`bao-cao/2026-10-29-hieu-nang-story007.md` (vòng 2: nền ASTC 8×8 + vá khối, `addons/llq_astc8`, `tools/sinh_hinh/kgd_astc8.py`).

**Bộ nhớ — quyết định 30/10 (chủ dự án giao main session, sau duyệt ứng viên 1.0):** ngân sách bản 1.0 là **≤ 400 MB PSS** (tổng PSS của
tiến trình game, bản release, cuối phòng 10 trên Pixel 3), thay ~~250 MB~~. Đo: **374–376 MB** (story 007 vòng 2: 374 MB; duyệt RC 30/10:
376 MB) — đạt, chừa ~25 MB. Lý do bỏ 250 MB: ~170 MB trong số đó là bộ nhớ driver Adreno (GL / EGL mtrack) + bộ đệm màn 1080 × 2160 mà
game không giảm được khi không có root / công cụ GPU; texture của game chỉ ~20–55 MB trên Graphics ~220 MB, gỡ tờ chương / tờ trùm lợi ít
mà dễ khựng khi nạp lại; cách duy nhất bớt đáng kể (vẽ thẳng lên màn, −26 MB) vẽ lộn ngược trên Godot 4.7.2 GL Compatibility Android.
Không lỗi / không bị hệ thống giết trong 36 phút chơi trộn trên Pixel 3 (4 GB). Phân tích R1: `bao-cao/2026-10-29-hieu-nang-story007.md`
§V2.1, §V2.5; duyệt RC: `bao-cao/2026-10-30-duyet-ung-vien-1-0.md` S3. Bản sau: thử lại vẽ thẳng lên màn khi engine sửa, tách tờ theo chương.

`tools/do_hieu_nang.gd` dựng cảnh xấu nhất, in thời gian khung/bước trung bình và p99. Đo trên Mac mỗi mốc; đo trên điện thoại thật ở **M5** (Pixel 3 khi rảnh,
hoặc chủ dự án chạy APK), cùng mốc với 08 §1 M5 (4).

## 11. Quảng cáo, mua hàng, phân tích (lớp trừu tượng)

```
Monetization (autoload)
├─ ads: AdsProvider        ← StubAdsProvider | AdMobAds (1.0.1, §14)
├─ store: StoreProvider    ← StubStoreProvider | PlayBillingStore | StoreKitStore (1.0.1, §14)
└─ analytics: Analytics    ← NoopAnalytics | FileAnalytics (chỉ bản dev, ghi user://su_kien.jsonl)
```

| Giao diện | Hàm / tín hiệu |
|---|---|
| `AdsProvider` | `is_available(placement) -> bool`, `show_rewarded(placement)` → tín hiệu `rewarded(placement, ok)`; `request_consent()`, `can_show_privacy_options()`, `show_privacy_options()` |
| `StoreProvider` | `is_available() -> bool`, `query_products(ids)` → `products_ready(list[{id, price_text}])`; `purchase(id)` → `purchase_finished(id, ok)`; `restore()` → `restored(ids)`; `owns(id) -> bool`; `storefront_country() -> String` |
| `Analytics` | `event(name, params)` |

- **Stub**: bản debug — `show_rewarded` hiện hộp "[Quảng cáo giả lập]" 1 s rồi trả thưởng; `purchase` hỏi "Giả lập mua: Đồng ý / Hủy". Bản release
  (1.0 phát hành với Stub tắt — chủ dự án 30/10): **một chỗ quyết định** `KiemTien` (`src/monetization/kiem_tien.gd`, theo thẻ tính năng
  `debug` / `release`) → `is_available()` = false (provider còn tự chặn: không có đường giả lập nào ở release kể cả khi `enabled` bị đặt) → giao
  diện **ẩn nút quảng cáo** (hồi sinh chỉ còn nút ngọc; +50% vỏ sò không có; rương ngày mở miễn phí; đổi thẻ trả phí chỉ bằng ngọc), Cửa hàng
  "Sắp có" + liên kết Chính sách quyền riêng tư, Cài đặt không có nhóm Mua hàng (Khôi phục giao dịch) và "Lựa chọn quảng cáo". Chính sách
  (`KiemTien.PRIVACY_URL` = https://laclongquan.taiphanvan.dev/privacy.html) và Hỗ trợ (`SUPPORT_URL` …/support.html) mở bằng `OS.shell_open` ở mọi
  bản. Giao diện trong trận hỏi quảng cáo chỉ qua `RunController.ad_available` / `ads()`. Test: `tests/test_phat_hanh.gd` (ép thẻ tính năng).
- Chọn provider lúc khởi động: `KiemTien.chon` (luật thuần, có test) theo bản build (debug / release), cờ `kiem_tien_that` của
  **`assets/data/kiem_tien.json`** (thay `features.cfg` dự kiến trước đây — một file JSON cho mọi mã: app id, ad unit id, sản phẩm, trần ngày,
  `max_ad_content_rating`, `child_directed`, `khong_ca_nhan_hoa`, `iap_tat_o_vn`) và plugin có mặt (`Engine.has_singleton` / `ClassDB`).
  Chi tiết 1.0.1: §14.
- Mọi phần thưởng cấp qua `Economy.grant(reason, ...)` **sau** tín hiệu thành công; quyền "Ấn Thủy Phủ" (`llq_an_thuy_phu`) kiểm bằng `store.owns()` mỗi lần mở app, lưu đệm trong hồ sơ.
- Quyền riêng tư: **không xin ATT** (iOS), quảng cáo **không cá nhân hóa** (`npa=1`); với AdMob phải tích hợp **UMP** (form đồng ý EEA/UK) trước khi tải quảng cáo (đã làm 1.0.1, §14.4).
- **Nội dung quảng cáo**: `max_ad_content_rating` = PG (đặt bằng code) **và** trong AdMob console chặn các nhóm nhạy cảm (cờ bạc/cá cược, hẹn hò, rượu bia,
  vay tiêu dùng, chính trị, tôn giáo, gợi dục) — việc chặn trong console do chủ dự án làm khi tạo ad unit (08 §6). Có cờ `tag_for_child_directed_treatment`
  nối với `child_directed` để dùng ngay nếu phải chuyển đối tượng (08 §4).
  Bản không có SDK quảng cáo: không thu thập dữ liệu → khai "không thu thập" trên cả hai store. Có AdMob: khai Data Safety / nhãn quyền riêng tư theo SDK.
- Plugin cộng đồng cho Godot 4.7.2 có thể lệch phiên bản: gắn plugin là **mốc riêng M6**, không chặn gameplay; game phải phát hành được với Stub.

## 12. Xuất bản

| Nền tảng | Thiết lập |
|---|---|
| Android | Mã ứng dụng `studio.boolery.laclongquan` (08 §6, chủ dự án 30/10), phiên bản 1.0.0 / mã 1. Preset "Android" (debug APK cho Pixel 3, không Gradle, arm64) và "Android HieuNang" (đo hiệu năng); preset phát hành **"Android Release"**: Gradle build → **AAB**, min SDK 24, target SDK 36 (Play: từ 31/8/2026 app mới phải nhắm API 36 — kiểm lại lúc nộp), `arm64-v8a` + `armeabi-v7a`, dọc, immersive, chỉ quyền rung; ký bằng upload key ở `~/keys/` ngoài repo qua biến môi trường (`tools/build_phat_hanh.sh`), Play App Signing |
| iOS | Preset **"iOS"**: bundle id `studio.boolery.laclongquan`, team `K6GZTHQ9Z5`, 1.0.0 (build 1), chỉ iPhone (`targeted_device_family=0`), dọc, iOS ≥ 15, `ITSAppUsesNonExemptEncryption` = false; Godot tự sinh `PrivacyInfo.xcprivacy` (API cần lý do của engine: file timestamp, boot time, disk space; không theo dõi, không thu thập); xuất project Xcode + archive bằng `GODOT --headless --export-release "iOS"` (BUILD.md §6.4) |
| iOS Simulator | Template chính thức 4.7.2 có lát simulator chỉ x86_64, không chạy trên simulator iOS 27 của máy M1 → phải tự build template arm64 (`scons platform=ios target=template_debug arch=arm64 simulator=yes`); làm ở M6. Mở cửa sổ simulator bằng `open -a DeviceHub` (Xcode 27 không có Simulator.app) |
| macOS (chơi thử) | Chạy thẳng `GODOT --path .`; không cần xuất bản Mac |

Lệnh và chi tiết từng bước nằm ở `docs/BUILD.md` (M0), theo khuôn của `games/quang-trung/docs/BUILD.md`.

## 13. Quy tắc cho agent lập trình

1. Không viết số cân bằng trong code; thêm trường vào `data/` và cập nhật tài liệu 02–04 nếu đổi ý nghĩa.
2. `core/` không import gì từ `view/`, `ui/`, không gọi `Node`, `Time`, `OS`, RNG toàn cục.
3. Mỗi tính năng có test headless hoặc kịch bản chạm trước khi coi là xong.
4. Asset chỉ sinh bằng `tools/`; không sửa tay PNG/WAV trong `assets/`. Đổi script sinh → chạy lại `tat_ca.py`, commit cả kết quả.
5. Mỗi commit: `run_tests.gd` 0 lỗi.

## 14. Kiếm tiền thật 1.0.1 (AdMob + Play Billing + StoreKit)

Story 008, nhánh `kiem-tien-that` (30/10/2026). Quyết định của chủ dự án 30/10: có tài khoản AdMob (chưa đưa mã → dùng **mã THỬ chính thức
của Google**, đổi ở MỘT file), bán IAP cả ở Việt Nam (`iap_tat_o_vn` = false, giữ cờ), mục tiêu 1.0.1 = quảng cáo thật + IAP.

### 14.1. Plugin đã chọn (kiểm từ GitHub releases ngày 30/10/2026)

| Phần | Plugin (đã vendor vào repo) | Phiên bản | Giấy phép | Tương thích Godot 4.7.2 | SDK bên trong |
|---|---|---|---|---|---|
| AdMob quảng cáo thưởng + UMP (Android + iOS) | **poingstudios/godot-admob-plugin** → `addons/admob/` (bỏ thư mục `csharp/`, giữ `csharp/.gdignore`) + nhị phân `android-template-v4.7.2.zip` → `addons/admob/android/bin/` (chỉ `ads/`), `ios-template-v4.7.2.zip` → `addons/admob/ios/bin/` (chỉ `ads/`) | **v5.1.0** (13/9/2026) | MIT | **Có** — release notes: "minimum Godot export version to 4.4+ (testing through 4.7.2)"; có gói nhị phân riêng `*-template-v4.7.2.zip`. Đã chạy thật trên Pixel 3 (§14.6) | Android: Google Mobile Ads **Next-Gen SDK 1.4.0** (`com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk`, kéo theo UMP); iOS: GoogleMobileAds 13.9.0 qua Swift Package Manager |
| Google Play Billing | **godot-sdk-integrations/godot-google-play-billing** (chính thức) → `addons/GodotGooglePlayBilling/` | **3.3.0** (27/7/2026) | MIT | **Có** — "supports Godot 4.2 and above" (plugin Android v2 = AAR, không phụ thuộc header engine). Đã kết nối thật trên Pixel 3 (§14.6) | Play Billing Library **9.1.0** (`billing-ktx`) |
| StoreKit (iOS) | **godot-sdk-integrations/godot-storekit2** — **CHƯA vendor** | v0.2 (18/9/2025) | MIT | **KHÔNG** — bản dựng sẵn chỉ tới Godot 4.6.2 (`godot-storekit2-v0.2-Godot-4.6.2.zip`); plugin iOS kiểu `.gdip` biên dịch theo header của đúng bản engine (Godot 4.6 đổi API iOS, PR godotengine/godot#109974) → không dùng bản 4.6.2 cho 4.7.2. API còn "draft", không trả mã giao dịch | StoreKit 2 |

Phương án đã cân nhắc và bỏ: **godot-sdk-integrations/godot-admob v7.0** (MIT, "tested against Godot 4.7", AAR + xcframework gọn hơn) — không có
`showPrivacyOptionsForm` / `getPrivacyOptionsRequirementStatus` của UMP (chỉ form đồng ý ban đầu), trong khi Google yêu cầu điểm vào "tùy
chọn quyền riêng tư" cho người dùng EEA/UK; bản Poing có đủ và ghi rõ đã thử tới 4.7.2. **godot-sdk-integrations/godot-ios-plugins**
(InAppStore): bản phát hành cuối là 3.5 (2022) → không dùng cho 4.x.

Mã băm SHA-256 các gói đã tải (30/10): `poing-godot-admob-v5.1.0.zip` `8c53ff52719edf6a81cc7d32a9cdaad2d9e11693c85faca25008a1c19355726f`,
`android-template-v4.7.2.zip` `f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee`, `ios-template-v4.7.2.zip`
`6e7f1c807761f9c0ad45d335ac4c74acd4bba7a31f9e1c7cd16a5220010cce71`, `godot-google-play-billing.zip` (3.3.0)
`20d75623d6f337f08d8283c83098b73678d5f575e39247af5a8eb80588b18568`.

### 14.2. Khoảng trống (chưa làm được)

- **StoreKit iOS**: `src/monetization/storekit_store.gd` (StoreKitStore) viết sẵn theo API `GodotStoreKit2` (request_product_info,
  purchase_product, sync; TransactionState FAILED…CANCELED), có test với singleton giả, nhưng bản iOS 1.0.1 **không có plugin** → `KiemTien.chon`
  cho store = "tat" → Cửa hàng iOS ghi "Sắp có" (ghi chú "Mua trong game sắp có"), Khôi phục giao dịch ẩn; **quảng cáo iOS vẫn chạy**.
  Để bật: dựng godot-storekit2 với header Godot 4.7.2 (`scripts/generate_headers.sh` + `scripts/make_release.sh` của plugin — cần mã nguồn
  Godot 4.7.2 và scons, nặng cho máy chung → hỏi chủ dự án) hoặc chờ bản phát hành 4.7; chép vào `ios/plugins/`, bật plugin trong preset iOS.
  Plugin không trả mã giao dịch → không chống cấp trùng theo giao dịch như Play (StoreKitStore cấp mỗi lần nhận PURCHASED).
- **AdMob iOS**: plugin Poing iOS 4.7.2 đã vendor và bật (`admob/general/ios/enabled`), export iOS thêm GADApplicationIdentifier,
  SKAdNetworkItems (danh sách của Google trong `addons/admob/ios/bin/ads/poing_godot_admob_ads.gd`), SDK qua SPM — **chưa build / chưa chạy
  thử** (không có iPhone chạy bản build; simulator iOS 27 không chạy template chính thức, §12). Cần `xcodebuild` tải gói SPM lúc archive.
- **Play Billing mua thật**: không thử được khi app chưa có trên Play Console — Play trả 0 sản phẩm (§14.6). Cần: tạo app + 3 sản phẩm một
  lần, tải AAB lên track thử nghiệm nội bộ, thêm tài khoản thử giấy phép (license tester), cài bản từ Play.
- Hoàn tiền Play: chưa tự thu hồi Ấn Thủy Phủ khi Play không còn trả giao dịch (tránh mất quyền vì bộ đệm Stub cũ / lỗi tạm); StoreKit thì có
  (REFUNDED). Giao dịch Play bị hủy sau khi cấp: theo dõi bằng Play Console (Voided Purchases API cần máy chủ — game không có).

### 14.3. Cấu hình — một file `assets/data/kiem_tien.json`

| Khóa | Nghĩa | Hiện tại |
|---|---|---|
| `kiem_tien_that` | Bản phát hành dùng provider thật (false = hành vi 1.0: không quảng cáo, không bán) | `true` |
| `iap_tat_o_vn` | Storefront VN thì ẩn Cửa hàng (04 §7.2) | `false` (chủ dự án 30/10) |
| `quang_cao.tran_ngay` | Trần quảng cáo / ngày (04 §7.1) | 8 |
| `quang_cao.max_ad_content_rating` | G \| PG \| T \| MA → RequestConfiguration | PG |
| `quang_cao.child_directed` | tag_for_child_directed_treatment (08 §4) | false |
| `quang_cao.khong_ca_nhan_hoa` | extras `npa=1` | true |
| `quang_cao.thu_lai_giay` | Chờ trước lần tải lại sau lỗi (phần tử cuối lặp) | 15, 30, 60, 120, 300 |
| `quang_cao.android/ios.app_id` | AdMob App ID (`ca-app-pub-…~…`) | **mã thử Google** |
| `quang_cao.android/ios.rewarded_id` | Ad unit rewarded (`ca-app-pub-…/…`); `rewarded_theo_diem.{hoi_sinh,…}` để tách theo điểm đặt | **mã thử Google** |
| `mua_hang.san_pham` | id sản phẩm (= CuaHang) | llq_an_thuy_phu, llq_ngoc_120, llq_ngoc_650 |
| `mua_hang.ma_cua_hang` | id trên store nếu khác ({"llq_ngoc_120": {"ios": "…"}}) | rỗng (cùng id) |

Đọc bởi `CauHinhKiemTien` (src/monetization/cau_hinh_kiem_tien.gd; thiếu khóa → mặc định an toàn, lỗi ghi vào `loi`), `addons/llq_kiem_tien`
(Android export) và `tools/dong_bo_kiem_tien.gd` (ghi `admob/general/ios/*` vào project.godot cho plugin Poing iOS — test báo lỗi nếu lệch).
`tools/build_phat_hanh.sh aab | ios` **từ chối build** khi `kiem_tien_that` bật mà còn mã thử (mã thoát 2 của dong_bo_kiem_tien).

### 14.4. Luồng chạy

- **Chọn provider** (`KiemTien.chon`, `Monetization._init`): debug → Stub giả lập; release + cờ tắt → Stub tắt (1.0); release + cờ bật → AdMobAds
  nếu đủ 4 singleton `PoingGodotAdMob`, `…RewardedAd`, `…ConsentInformation`, `…UserMessagingPlatform`; PlayBillingStore nếu có singleton
  `GodotGooglePlayBilling` (Android); StoreKitStore nếu `ClassDB.class_exists("GodotStoreKit2")` (iOS). Thiếu phần nào → phần đó tắt,
  **không bao giờ rơi về giả lập** ở bản phát hành. `kiem kiem_tien` (kịch bản) in chế độ + trạng thái AdMob.
- **UMP trước quảng cáo** (AdMobAds): `ConsentInformation.update` → REQUIRED + có form → `load_consent_form` → `show` → đóng → nếu
  NOT_REQUIRED / OBTAINED → `set_request_configuration(PG, child_directed)` → `initialize` → tải 1 rewarded (`npa=1`). Không được yêu cầu
  → không khởi tạo, không tải; game vẫn chơi đủ (rương ngày mở miễn phí, hồi sinh bằng ngọc).
- **Không mời khi chưa có quảng cáo**: `is_available` = đã tải xong ∧ không đang hiện ∧ chưa hết trần (Ấn Thủy Phủ: luôn, thưởng ngay không
  xem). Thưởng chỉ khi SDK báo `user_earned_reward` rồi đóng; đóng sớm / lỗi hiện = không thưởng, không đếm. Xong → hủy, tải cái kế; lỗi tải →
  thử lại theo `thu_lai_giay`. App mất focus khi quảng cáo toàn màn → main.gd không bật Tạm dừng nếu `ads.is_showing()`.
- **ATT (iOS): KHÔNG xin.** Quảng cáo thưởng không cá nhân hóa, không theo dõi qua app khác → không cần IDFA; preset iOS giữ
  `privacy/tracking_enabled=false`, không có `NSUserTrackingUsageDescription`. Plugin Poing vẫn liên kết AppTrackingTransparency.framework
  (không gọi) — App Store chỉ đòi chuỗi mục đích khi app gọi API ATT. Hệ quả: eCPM iOS thấp hơn (chấp nhận, 04 §7.1 ưu tiên uy tín).
- **Mua (PlayBillingStore)**: kết nối → hỏi giá 3 sản phẩm + giao dịch dở; `purchase` → Play UI → `on_purchase_updated`: PURCHASED → **provider tự
  cấp** (tiêu hao: một lần mỗi `purchase_token`, nhớ 100 token gần nhất trong hồ sơ `giao_dich_da_cap`, rồi consume; không tiêu hao: cấp nếu chưa
  có, acknowledge) → `purchase_finished(id, true)`; PENDING → `purchase_pending` (không cấp; xong sau → cấp ở cập nhật / lần mở app sau);
  USER_CANCELED → false "huy"; ITEM_ALREADY_OWNED → hỏi lại giao dịch (consume dở) → true; lỗi → false "loi". Khôi phục = hỏi lại Play.
  Storefront: plugin không cho mã quốc gia → suy từ tiền tệ giá (VND → VN). Màn Shop: giá chuỗi của store ("…" + khóa khi chưa có), không dải
  "Bản thử", không cấp lại khi `tu_cap`, báo "Đang chờ thanh toán" / "Giao dịch không thành" / "Cửa hàng chưa sẵn sàng".
- **Cài đặt**: có store thật → nhóm Mua hàng (Khôi phục giao dịch); có AdMob thật → "Lựa chọn quảng cáo" (UMP `show_privacy_options_form` khi
  `get_privacy_options_requirement_status` = REQUIRED; nơi khác báo "Khu vực của bạn không cần lựa chọn này").

### 14.5. Build

- **Android**: plugin Poing Android **tắt** (`admob/general/android/enabled=false`); `addons/llq_kiem_tien/export_plugin.gd` tự thêm AAR Poing
  (ads + core) + AAR Play Billing, phụ thuộc Maven `ads-mobile-sdk:1.4.0`, `constraintlayout:2.2.0`, `billing-ktx:9.1.0` và
  `<meta-data com.google.android.gms.ads.APPLICATION_ID>` — **chỉ khi** preset Gradle ∧ `--export-release` ∧ `kiem_tien_that`. Preset debug
  "Android" của Pixel 3 / "Android HieuNang" (không Gradle) không đổi gì. Quyền trong manifest bản 1.0.1 (aapt2): VIBRATE, INTERNET,
  ACCESS_NETWORK_STATE, AD_ID (`android.permission` và `com.google.android.gms.permission`), com.android.vending.BILLING,
  READ_BASIC_PHONE_STATE, WAKE_LOCK, FOREGROUND_SERVICE (ba quyền cuối do SDK Google kéo theo qua manifest merger).
- **iOS**: plugin Poing iOS bật theo cờ; app id từ project.godot `[admob]` (đồng bộ từ kiem_tien.json). Plugin cần `ruby`/`xcodebuild` để
  thêm gói SPM vào project Xcode lúc export (chưa chạy — §14.2).
- project.godot có đủ mọi khóa `admob/*` mà plugin đăng ký → plugin không gọi `ProjectSettings.save()` (lệnh đó viết lại project.godot, mất
  chú thích). Preset mới **"Android KiemTienThu"**: Gradle release APK arm64, thẻ `thu_kiem_tien` (đọc file cờ thử như HieuNang, thêm
  `--ump-eea --ump-thiet-bi=<mã>` chỉ khi còn mã thử), tên app "LLQ THỬ — KHÔNG NỘP STORE", mã build 1 — `tools/build_phat_hanh.sh thu_qc`.
- Phiên bản: 1.0.1, mã build Android 2, iOS build 2 (preset "Android Release", "iOS"; project.godot `config/version`).

### 14.6. Kiểm chứng

- `tests/test_kiem_tien_that.gd` (18 test, plugin giả): cấu hình (file thật + mặc định / lỗi), luật chọn provider, autoload Monetization theo
  plugin, UMP trước quảng cáo, chỉ thưởng khi xem hết, trần ngày + Ấn Thủy Phủ + thử lại, Lựa chọn quảng cáo, Play Billing (giá, cấp một lần
  mỗi token, acknowledge, khôi phục, chờ / hủy / lỗi / đã sở hữu), StoreKit (các trạng thái, khôi phục, hoàn tiền), Shop + Cài đặt với store
  thật, project.godot khớp JSON, luật bật export Android. `tests/test_phat_hanh.gd` (đường Stub / 1.0) vẫn đạt.
- **Pixel 3, 30/10 08:55–09:08** (`production/qa/evidence/story-008/kiem-tien-that/`): APK THỬ release → `ads=admob store=play_billing`;
  quảng cáo thưởng THỬ của Google tải sau UMP, nút hồi sinh hiện khi đã tải, xem hết → "Reward granted" → đóng → hồi 50% máu, đếm 1, tải cái kế;
  UMP gỡ lỗi EEA (`--ump-eea --ump-thiet-bi=<mã băm UMP in ở logcat>`) hiện form đồng ý trước khi tải quảng cáo, "Do not consent" → OBTAINED
  → vẫn tải (không cá nhân hóa); Cài đặt › Lựa chọn quảng cáo mở form tùy chọn UMP. Play Billing: kết nối OK, `queryPurchases` mã 0,
  `queryProductDetails` mã 0 với **0 sản phẩm** (app chưa có trên Play Console) → giá "…" khóa nút — mua thật **không thử được** trước khi
  có app + sản phẩm trên Play Console và bản cài từ track thử nghiệm.
- Lỗi chỉ thấy trên máy (đã sửa): gọi `initPlugin` sau `has_method` — JNISingleton không báo has_method cho hàm Java → Play không kết nối.

### 14.7. Chủ dự án cần đưa / làm

1. AdMob: **App ID Android + iOS** và **ad unit rewarded** Android + iOS (một cho mỗi nền tảng; tách theo điểm đặt tùy chọn) → điền vào
   `assets/data/kiem_tien.json`; tạo **thông điệp GDPR** (Privacy & messaging › European regulations) cho cả hai app; chặn nhóm nhạy cảm
   (04 §7.1) và đặt xếp hạng nội dung tối đa ở AdMob console; liên kết app AdMob với app trên store sau khi phát hành; `app-ads.txt` trên
   `laclongquan.taiphanvan.dev` (dòng do AdMob cấp).
2. Play Console: sản phẩm trong ứng dụng `llq_an_thuy_phu` (một lần, không tiêu hao — game tự acknowledge), `llq_ngoc_120`, `llq_ngoc_650`
   (tiêu hao — game consume), giá 79.000đ / 25.000đ / 129.000đ (US$2.99 / 0.99 / 4.99); license tester để thử mua.
3. App Store Connect: In-App Purchases cùng 3 id (Non-Consumable / Consumable ×2), ảnh xét duyệt + mô tả; Paid Apps Agreement + thuế / ngân hàng.
4. Quyết định cho iOS StoreKit (§14.2): cho phép dựng plugin từ mã nguồn Godot 4.7.2 trên máy này, hay phát hành 1.0.1 iOS chỉ có quảng cáo.
5. Data Safety / App Privacy / chính sách quyền riêng tư mới: `production/release/checklist-1.0.1.md`, bản nháp `laclongquan-landing/privacy-1.0.1.html`.
