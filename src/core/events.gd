class_name Events
extends RefCounted
## Hợp đồng sự kiện mô phỏng (docs/07 §3.1) — luồng A giữ. Mỗi sự kiện là một Dictionary có khóa "type" (một hằng dưới)
## cộng các trường liệt kê ở chú thích. `World.step()` trả mảng sự kiện của bước đó (cộng sự kiện sinh bởi
## `World.apply_decision()` kể từ bước trước). View/UI/âm thanh chỉ đọc sự kiện + trạng thái, không sửa World.
## Thêm loại sự kiện: thêm hằng ở đây + dòng trong docs/API.md.

# --- Phòng, lượt ---
const ROOM_STARTED := "room_started"          # room: int, map_id: String, room_type: String ("chien_dau"|"tinh_anh"|"mieu"|"phu"|"trum"|"cho"), placeholder: bool
const WAVE_SPAWNED := "wave_spawned"          # wave: int (1/2), count: int
const ROOM_CLEARED := "room_cleared"          # room: int, room_type: String ("khoảnh khắc thở" 02 §1.2: vỏ sò bay về, nhạc giảm)
const DOOR_OPENED := "door_opened"            # cells: Array[Vector2i], next_map: String (sơ đồ phòng kế đoán trước — RoomRunner.predict_next_map; "" = không biết; chỉ để view nạp trước),
                                              #   next_boss: String (id trùm / trùm phụ của phòng kế, vd. "thuong_luong" ở cửa phòng 9; "" = phòng kế không có trùm) — view nạp
                                              #   trước hình trùm (Pixel 3 lượt 3: khựng vào phòng Thuồng Luồng 147,8 ms / 150)
const ROOM_EXITED := "room_exited"            # room: int
const RUN_ENDED := "run_ended"                # result: "thang" | "thua" | "bo" | "het_lat_cat" (World.RESULT_SLICE: hết lát cắt M1 ở phòng `cai_dat_luat.het_sau`), room: int
const DECISION_NEEDED := "decision_needed"    # kind: String, options: Variant (card → PackedStringArray id thẻ; shrine → ["heal", id Thần khí?]);
                                              #   card thêm: tiers: PackedStringArray (bậc từng thẻ: thuong|quy|than|""), twins: PackedStringArray
                                              #   (Song Kỹ sẽ đủ nếu lấy thẻ đó, "" nếu không), min_tier: String, context: "" | "market" (thẻ Quý mua ở Chợ) | "co_dinh" (phòng 0,
                                              #   không đổi), rerolls_free: int (miễn phí + dự trữ còn), reroll_paid_used: bool, rerolls_used: int;
                                              #   shrine thêm: heal_amount: int, relic: String;
                                              #   market (M2): options = id món chưa mua + "leave"; items: [{id, price, bought, can_buy, relic}], shells: int;
                                              #   start_bonus (M2, Hành Trang): options = id kỹ năng; tiers, tier ("thuong"|"quy")
const DECISION_APPLIED := "decision_applied"  # kind: String, value: Variant (giá trị đã áp), requested?: Variant (chỉ khi World áp khác giá trị gửi: Miếu "relic" hết Thần khí, ngoài strict)
const SKILL_TAKEN := "skill_taken"            # id: String, stacks: int, tier: String
const RELIC_GAINED := "relic_gained"          # id: String (Thần khí — Miếu)
const SKILL_PROC := "skill_proc"              # id: String, pos: Vector2 (kỹ năng / Thần khí kích hoạt theo nhịp — SkillEffects phát: Trống Đồng, Chiêng Đồng...)

# --- Người chơi ---
const ATTACK_WINDUP := "attack_windup"        # target: int (uid quái; 0 khi ngắm vật thể), dir: Vector2, cell: Vector2i (ô vật thể; (-1, -1) = quái)
const ATTACK_CANCELLED := "attack_cancelled"  # reason: "move" (di chuyển trong lúc ra tay) | "no_target" (mục tiêu chết, không còn quái để chọn) | "dragon"
const ATTACK_FIRED := "attack_fired"          # count: int (số tia), dir: Vector2
const PLAYER_HIT := "player_hit"              # amount: int, source: String ("dan" | "cham:<kind>" | "gai" | id đòn), pos: Vector2, hp: int,
                                              #   owner_kind: String (quái/trùm gây đòn, "" nếu không rõ), attack: String (id đòn nếu AI ghi)
const PLAYER_DODGED := "player_dodged"        # source: String, how: "dodge" (Thủy Độn — "Độn!") | "block" (khiên chặn trọn) | "shield" (Trống Hộ Mệnh, +left: int)
                                              #   | "rua_che" (Rùa Che cấp 2 chặn đòn đầu phòng), pos: Vector2
const PLAYER_HEALED := "player_healed"        # amount: int, hp: int
const PLAYER_DIED := "player_died"            # source: String
const PLAYER_REVIVED := "player_revived"      # how: "ad" | "gem" | "long_mach" (RunController ghi lại bản lưu đầu phòng)
const NEAR_MISS := "near_miss"                # pos: Vector2 (vị trí viên đạn)
const LONG_KHI_FULL := "long_khi_full"
const ULTIMATE_DENIED := "ultimate_denied"    # (chạm đúp khi Long Khí chưa đầy → UI rung thanh 0,15 s)
const DRAGON_STARTED := "dragon_started"      # pos: Vector2, seconds: float (màn tối 30% 0,1 s + gầm, 02 §12)
const DRAGON_ENDED := "dragon_ended"          # pos: Vector2 (chỗ Long Quân hiện lại), wave: bool (false = bị cắt khi chuyển phòng), head: Vector2 (đầu rồng lúc hết),
                                              # landed: bool (rồng hết trên nước sâu → Long Quân đáp vào ô đi được gần nhất; pos ≠ head)
const DRAGON_WAVE := "dragon_wave"            # pos: Vector2, radius: float (sóng nước cuối Hóa Rồng)

# --- Quái ---
const ENEMY_SPAWN_STARTED := "enemy_spawn_started"  # uid: int, kind: String, pos: Vector2, elite: bool (vòng sáng 0,6 s)
const ENEMY_SPAWNED := "enemy_spawned"              # uid: int (hết vòng sáng, bắt đầu đánh/nhận đòn)
const ENEMY_HIT := "enemy_hit"                      # uid: int, amount: int (số nổi), dealt: int (máu thật mất: sau kẹp ngưỡng pha, trừ phần thừa khi chết — đo DPS dùng cái này), crit: bool, pos: Vector2, source: String ("dan"|"hoa_rong"|"song_rong"|"chay"|"doc"|id kỹ năng),
                                                    #   part: int (mảnh trúng: chỉ số trong enemy.chain; 0 = thân quái thường, -1 = không rõ), boss: bool, knockback: Vector2 (px đã đẩy lùi, 02 §12)
const ENEMY_KILLED := "enemy_killed"                # uid: int, kind: String, pos: Vector2, elite: bool, boss: bool, sub_boss: bool, minion: bool
const ENEMY_VANISHED := "enemy_vanished"            # uid: int, kind: String, pos: Vector2 (quái phụ tan khi trùm chết — không rơi, không tính hạ)
const STATUS_APPLIED := "status_applied"            # uid: int, status: "cham"|"chay"|"doc"|"troi"|"choang", seconds: float (lần đầu dính, view tô màu)
const BOSS_APPEARED := "boss_appeared"              # uid: int, kind: String, sub_boss: bool, hp_max: float, thresholds: PackedFloat32Array (HUD thanh máu trùm)
const BOSS_DEFEATED := "boss_defeated"              # uid: int, kind: String, sub_boss: bool, pos: Vector2 (sau enemy_killed; chậm thời gian 0,25× 1,2 s)
const ENEMY_DASH := "enemy_dash"                    # uid: int, kind: String (bắt đầu húc — Cá Kiếm; AI phát, M1)
const ENEMY_ACTION := "enemy_action"                # uid: int, kind: String, action: String (hành động có tiếng không có báo trước — vd. Thuồng Luồng
                                                    #   "lan" lúc bắt đầu lặn, "troi", "quay_duoi", "phun"; AI phát)
const BOSS_ROAR := "boss_roar"                      # uid: int (đòn có tiếng gầm; AI trùm phát, M1)
const TELEGRAPH_STARTED := "telegraph_started"      # uid: int (telegraph), kind: String, owner: int
const PHASE_CHANGED := "phase_changed"              # uid: int, kind: String, phase: int (2, 3…), name: String (khóa dịch tên pha, "" nếu không có),
                                                    #   invuln: float (giây bất tử chuyển pha) — kèm bullets_cleared
const HINH_RONG_TAKEN := "hinh_rong_taken"          # uid: int (trùm), kind: String ("giao_long"), chum: int, pos: Vector2, seconds: float, count: int
                                                    #   (lần thứ mấy trong trận) — người chơi vừa nhận Hình Rồng từ chum mực (1.1, docs/10 §5;
                                                    #   GiaoLongAI phát cùng bước với enemy_action "hinh_rong")
const TRE_NGA_TAKEN := "tre_nga_taken"              # uid: int (trùm), kind: String ("yeu_khoi_binh"), bui: int, pos: Vector2, seconds: float,
                                                    #   count: int (lần thứ mấy trong trận) — người chơi vừa nhổ bụi tre đang sáng, được Tre Ngà
                                                    #   (1.2, docs/11 §2 #9; YeuKhoiBinhAI phát cùng bước với enemy_action "nho_tre")

# --- Đạn, vật phẩm ---
const BULLET_SPAWNED := "bullet_spawned"      # side: "enemy" | "player", count: int (gộp theo loạt)
const BULLET_BLOCKED := "bullet_blocked"      # side: String, pos: Vector2, cell: Vector2i, tile: int (Grid.*; ô chặn — vắng ở chặn do kỹ năng `by`). Hướng dẫn "đứng sau đá" chỉ nhận ô trong phòng (không phải tường bao)
const BULLETS_CLEARED := "bullets_cleared"    # side: String, count: int, reason?: "hoa_rong" | "song_rong" | "pha" | "sach_phong" | "hoi_sinh" | "long_mach"
const PICKUP_SPAWNED := "pickup_spawned"      # id: int, kind: "vo_so", pos: Vector2, amount: int (số gốc)
const PICKUPS_ATTRACTED := "pickups_attracted"  # count: int, seconds: float (mọi vỏ sò bay về người chơi)
const PICKUP_COLLECTED := "pickup_collected"  # kind: "vo_so", amount: int (vỏ sò cộng thêm trên HUD, đã nhân hệ số), count: int (số vật phẩm gộp
                                              #   trong bước), pos: Vector2, total: int (vỏ sò trong lượt sau khi nhặt)

# --- Vật tương tác của phòng (Props, THIET_KE_MAN §3.4) ---
const PROP_HIT := "prop_hit"                  # cell: Vector2i, kind: "vo" | "vo_dau", hp: int (đòn còn lại), side: "player" | "enemy"
const PROP_BROKEN := "prop_broken"            # cell: Vector2i, kind: "vo" | "vo_dau" | "luoi" (Hóa Rồng xé), pos: Vector2,
                                              #   drop: "vo_so" | "long_khi" | "", amount (vỏ sò gốc / Long Khí)
const PROP_IGNITED := "prop_ignited"          # cell: Vector2i, pos: Vector2, seconds: float (0,6 — cháy âm ỉ), radius: float (vòng đỏ, kèm telegraph_started)
const PROP_EXPLODED := "prop_exploded"        # cell: Vector2i, pos: Vector2, radius: float, hit_player: bool, hits: int (số quái trúng) — nổ hai phe
const TIDE_CHANGED := "tide_changed"          # state: "kho" | "bao_truoc" (bọt trắng dọc vạch triều) | "dang" (bãi `t` = nước nông),
                                              #   seconds: float (tới lần đổi kế; −1 = dừng hẳn sau sạch phòng)
const CLAM_CHANGED := "clam_changed"          # state: "khep" | "he" | "mo" (mọi sò tai tượng của phòng chung một nhịp)
const CLAM_PEARL := "clam_pearl"              # cell: Vector2i, pos: Vector2, amount: float (Long Khí, trước × lk_mult),
                                              #   kind: "so" | "long_chim" (chương 2: thả chim)
# Chương 2 (THIET_KE_MAN §4.1, §4.3): PROP_HIT / PROP_BROKEN thêm kind "cong" (cửa cống — vỡ thì ruộng `t` ngập, TIDE_CHANGED kèm
#   cong: true) và PROP_BROKEN kind "bay_kep" (bẫy sập; who: "player" | loại quái, seconds: thời gian Trói).
const REED_BURNING := "reed_burning"          # cell: Vector2i, pos: Vector2, seconds: float (3 — ô đỏ), depth: int (ô thứ mấy từ ô cháy đầu)
const REED_BURNT := "reed_burnt"              # cell: Vector2i, pos: Vector2 — lau cháy hết, ô thành sàn
# Chương 3 (THIET_KE_MAN §4.1, §4.4; Props): TIDE_CHANGED kèm re: true (ô `t` là rễ trồi — "dang" = rễ thành tường tạm, cells: số ô đã trồi);
#   PROP_EXPLODED kèm may_doc: true (nấm phấn: không nổ, thả mây độc); CLAM_PEARL kind "to_ong" (amount = máu hồi).
const CLOUD_STARTED := "cloud_started"        # pos: Vector2, radius: float, seconds: float, owner_kind: String ("" = nấm phấn `x`; "nam_doc" = Nấm Độc chết)
const GONG_STRUCK := "gong_struck"            # cell: Vector2i, pos: Vector2, radius: float (sóng âm), hits: int (số quái choáng), cooldown: float (s)

# --- M2 ---
const MARKET_BOUGHT := "market_bought"        # id: String (món Chợ), price: int, shells: int (vỏ sò còn), relic: String (món Thần khí của Chợ Lớn)
const TUTORIAL_HINT := "tutorial_hint"        # step: "di"|"ban"|"vach_do"|"hoa_rong"|"ra_cua" (phòng 0, 05 §7.1), hint: String (khóa dịch dải chữ),
                                              #   pause: float (> 0: RunController đứng hình thật bấy nhiêu giây — vạch đỏ đầu tiên 0,3 s)
# (Sắt nung Ngư Tinh: luồng B làm trọn trong `boss/ngu_tinh.gd`, báo bằng `enemy_action` — nhat_sat, nem_sat, sat_trung, sat_truot, lo_ren_bat.)


static func make(type: String, fields: Dictionary = {}) -> Dictionary:
	var e := {"type": type}
	e.merge(fields)
	return e
