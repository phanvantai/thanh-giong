class_name KetThucLuot
extends RefCounted
## Phần hồ sơ sau một lượt có lưu (story 007; docs/04 §2.2, §5, §6, §8, 02 §9). RunOverlay gọi `apply` lúc hết lượt, TRƯỚC
## Profile.record_chapter_win (để biết "lần đầu thắng Ác Mộng"); không ghi đĩa — người gọi `Profile.save()`. Bot (src/bot/chuoi_luot.gd) có
## bản riêng cho mô phỏng kinh tế. Theo chế độ (`che_do`):
## - "luyen_trum": không gì cả (02 §9: không thưởng, không thành tựu, không lần đầu hạ trùm, không mở kỹ năng).
## - "thuong" / "thu_thach": đếm cộng dồn (`dem.quai_ha`, `dem.hoa_rong`, `dem.khong_xuoc_lien`), trùm đã gặp (`trum_da_gap` — mở Luyện trùm),
##   lần đầu hạ trùm phụ / trùm (20 / 50 ngọc, 04 §2.2) + kỹ năng mở theo trùm (`ky_nang.json › mo_khoa`), lần đầu thắng Ác Mộng mỗi chương
##   (100 ngọc; chương 3 thêm trang phục Hắc Long), thưởng thử thách ngày (ThuThach.apply_reward), lượt đổi thẻ dự trữ đã dùng trừ khỏi hồ sơ
##   (rương thứ Năm, 04 §7.1), Thư Tịch mỗi 10 trang (30 ngọc), thành tựu (ThanhTuu.record_run + sync).
##
## Ví dụ (RunOverlay):
##   var r := KetThucLuot.apply(Profile.data(), tracker.tong_ket(w.state, result), {"che_do": "thuong", "chuong": 1, "do_kho": "thuong",
##       "ket_qua": "thang", "phong": 20, "doi_the_du_tru_da_dung": 0})
##   r → {"ngoc": 70, "thanh_tuu": ["tt02"], "trang_phuc": [], "ky_nang": ["kim_..."], "thu_thach": {...}, "trum_moi": ["ngu_tinh"]}

const GEMS_SUB_BOSS := 20
const GEMS_BOSS := 50
const GEMS_NIGHTMARE := 100
const NIGHTMARE_COSTUME := {3: "tp_hac_long"}
const CODEX_STEP := 10
const CODEX_GEMS := 30


static func apply(profile: Dictionary, tong_ket: Dictionary, ctx: Dictionary, rules: RulesData = null) -> Dictionary:
	var out := {"ngoc": 0, "thanh_tuu": [], "trang_phuc": [], "ky_nang": [], "thu_thach": {}, "trum_moi": []}
	var mode := str(ctx.get("che_do", "thuong"))
	if mode == "luyen_trum":
		return out
	var rd := rules if rules != null else RulesData.get_default()
	var dem := _dict(profile, "dem")
	var tk: Dictionary = tong_ket.get("dem", {})
	dem["quai_ha"] = int(dem.get("quai_ha", 0)) + int(tk.get("quai_ha", 0))
	dem["hoa_rong"] = int(dem.get("hoa_rong", 0)) + int(tk.get("hoa_rong", 0))
	dem["khong_xuoc_lien"] = int(tong_ket.get("khong_xuoc_lien", dem.get("khong_xuoc_lien", 0)))
	var gap := _arr(profile, "trum_da_gap")
	for k: Variant in tong_ket.get("trum_gap", []):
		if not gap.has(str(k)):
			gap.append(str(k))
	var ha := _arr(profile, "trum_da_ha")
	var opened := _arr(profile, "ky_nang_mo")
	var gems := 0
	for b: Variant in tong_ket.get("trum_ha", []):
		var kind := str((b as Dictionary).get("kind", ""))
		if kind == "" or ha.has(kind):
			continue
		ha.append(kind)
		if not gap.has(kind):
			gap.append(kind)
		(out["trum_moi"] as Array).append(kind)
		gems += GEMS_SUB_BOSS if bool((b as Dictionary).get("sub_boss", false)) else GEMS_BOSS
		var sids: Array = rd.skills.keys()
		sids.sort()
		for sid: Variant in sids:
			if str((rd.skills[sid] as Dictionary).get("mo_khoa", "")) == kind and not opened.has(str(sid)):
				opened.append(str(sid))
				(out["ky_nang"] as Array).append(str(sid))
	var ch := int(ctx.get("chuong", 1))
	var won := str(ctx.get("ket_qua", "")) == "thang"
	if mode == "thuong" and won and str(ctx.get("do_kho", "thuong")) == "ac_mong" and not Unlocks.nightmare_won(profile, ch):
		gems += GEMS_NIGHTMARE
		if NIGHTMARE_COSTUME.has(ch) and TrangPhuc.grant(profile, str(NIGHTMARE_COSTUME[ch])):
			(out["trang_phuc"] as Array).append(str(NIGHTMARE_COSTUME[ch]))
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) + gems
	out["ngoc"] = gems
	if mode == "thu_thach":
		var tt := ThuThach.apply_reward(profile, str(ctx.get("ngay", "")), int(ctx.get("phong", 0)), won)
		out["thu_thach"] = tt
		out["ngoc"] = int(out["ngoc"]) + int(tt.get("ngoc_trai", 0))
	var used := int(ctx.get("doi_the_du_tru_da_dung", 0))
	if used > 0:
		profile["doi_the_du_tru"] = maxi(0, int(profile.get("doi_the_du_tru", 0)) - used)
	out["ngoc"] = int(out["ngoc"]) + codex_milestones(profile)
	var got := ThanhTuu.record_run(profile, tong_ket)
	got.append_array(ThanhTuu.sync(profile))
	out["thanh_tuu"] = Array(got)
	return out


## Thư Tịch mỗi 10 trang: 30 ngọc (04 §2.2), trả một lần mỗi mốc (hồ sơ `thu_tich_moc` = số mốc đã trả). Trả số ngọc vừa cộng.
static func codex_milestones(profile: Dictionary) -> int:
	var reached := ThuTich.count(profile) / CODEX_STEP
	var paid := int(profile.get("thu_tich_moc", 0))
	if reached <= paid:
		return 0
	var n := (reached - paid) * CODEX_GEMS
	profile["thu_tich_moc"] = reached
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) + n
	return n


static func _dict(profile: Dictionary, key: String) -> Dictionary:
	if not (profile.get(key) is Dictionary):
		profile[key] = {}
	return profile[key]


static func _arr(profile: Dictionary, key: String) -> Array:
	if not (profile.get(key) is Array):
		profile[key] = []
	return profile[key]
