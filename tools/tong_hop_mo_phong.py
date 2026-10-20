#!/usr/bin/env python3
"""Gộp báo cáo mô phỏng bot (docs/07 §9.3) — đầu ra `tools/mo_phong.gd --ra=<file>.json` — và in bảng tổng hợp.

Dùng:
    python3 tools/tong_hop_mo_phong.py bao-cao/mp_*.json            # in bảng
    python3 tools/tong_hop_mo_phong.py --ra=bao-cao/mp_gop.json a.json b.json   # gộp + ghi một file (định dạng như mo_phong.gd)

Bảng: số lượt, kết quả, tỉ lệ thắng, tỉ lệ qua phòng 10 (tiêu chí M1 (3): 45–65%), phòng chết trung vị, thời gian phòng sạch trung vị,
trùm (tỉ lệ hạ, thời gian hạ trung vị, DPS hiệu dụng trung vị), nguồn đòn trúng / kết liễu, máu mất theo phòng, theo kỹ năng
(tỉ lệ qua phòng 10 khi build lúc vào phòng 10 có kỹ năng, lệch so với trung bình — 02 §13: trong ±15 điểm %; thêm cột
"có − không" chỉ trong lượt vào được phòng 10, bỏ thiên lệch sống sót),
theo sơ đồ (số phòng, giây sạch trung vị, máu mất TB, tỉ lệ chết; THIET_KE_MAN §7.3: mỗi sơ đồ trong ±30% trung vị bể),
quái kẹt (% quái thường từng kẹt ≥ 3 s, BotSim._sample_stuck).
M2 (20/10): tiêu chí M2 (1) (thắng chương 25–35%, phòng chết trung vị 11–14); theo kỹ năng — tỉ lệ thắng chương (build lúc vào phòng 11,
"có − không" chỉ trong lượt tới phòng 11; 02 §13 ±15); theo Song Kỹ (số lượt lấy, thắng khi lấy, "có − không" trong lượt tới phòng 20);
Khối Sắt Nung (trận trùm tới pha 3 có ném trúng ≥ 1 lần — 02 §13: ≥ 60%); món Chợ đã mua.
Chỉ dùng thư viện chuẩn. Mã thoát 0; 1 nếu không đọc được file nào; 2 nếu các file khác cấu hình (bot/chương/độ khó/luật).
"""
import json
import statistics
import sys


def median(xs):
    return statistics.median(xs) if xs else 0.0


def load(paths):
    runs, cfgs = [], []
    for p in paths:
        try:
            with open(p, encoding="utf-8") as f:
                d = json.load(f)
        except (OSError, ValueError) as e:
            print(f"bỏ {p}: {e}", file=sys.stderr)
            continue
        cfgs.append(d.get("cau_hinh", {}))
        runs.extend(d.get("luot", []))
    return runs, cfgs


def summarize(runs):
    n = len(runs)
    out = {"so_luot": n, "ket_qua": {}}
    wins = pass10 = 0
    deaths, room_times = [], []
    hit_by, killed_by, dmg_room, bosses, skill_runs, skill_pass = {}, {}, {}, {}, {}, {}
    maps = {}
    met = stuck = 0
    stuck_s = 0.0
    jars = {k: 0 for k in ("vo_dau_no", "vo_dau_ta_no", "vo_dau_quai_no", "vo_dau_trung_quai", "vo_dau_trung_ta", "vo_dau_no_cum")}
    for r in runs:
        res = r.get("ket_qua", "")
        out["ket_qua"][res] = out["ket_qua"].get(res, 0) + 1
        if res == "thang":
            wins += 1
        elif res == "thua":
            deaths.append(int(r.get("phong", 0)))
            k = r.get("chet_boi") or r.get("nguyen_nhan", "")
            killed_by[k] = killed_by.get(k, 0) + 1
        passed = bool(r.get("qua_10", False))
        pass10 += passed
        room_times += [float(x[1]) for x in r.get("phong_giay", [])]
        for k, v in r.get("trung_boi", {}).items():
            hit_by[k] = hit_by.get(k, 0) + int(v)
        for k, v in r.get("mat_mau_phong", {}).items():
            dmg_room[k] = dmg_room.get(k, 0) + int(v)
        for b in r.get("trum", []):
            bs = bosses.setdefault(b["kind"], {"tran": 0, "ha": 0, "giay_ha": [], "dps": [], "trung": 0})
            bs["tran"] += 1
            bs["trung"] += int(b.get("trung", 0))
            bs["dps"].append(float(b.get("dps", 0)))
            if b.get("thang"):
                bs["ha"] += 1
                bs["giay_ha"].append(float(b.get("giay", 0)))
        for k in jars:
            jars[k] += int(r.get(k, 0))
        met += int(r.get("quai_gap", 0))
        stuck += int(r.get("quai_ket", 0))
        stuck_s += float(r.get("giay_ket", 0.0))
        for m in r.get("phong_so_do", []):
            if m.get("loai") != "chien_dau":
                continue
            ms = maps.setdefault(m["so_do"], {"phong": 0, "giay": [], "giay_diem": [], "mat_mau": 0, "chet": 0, "chi_phong_1": True})
            ms["phong"] += 1
            if int(m.get("phong", 0)) != 1:
                ms["chi_phong_1"] = False
            ms["mat_mau"] += int(m.get("mat_mau", 0))
            ms["chet"] += 1 if m.get("chet") else 0
            if float(m.get("giay", -1)) >= 0:
                ms["giay"].append(float(m["giay"]))
                if int(m.get("ngan_sach", 0)) > 0:
                    ms["giay_diem"].append(float(m["giay"]) / int(m["ngan_sach"]))
        for sid in r.get("ky_nang_den_10", {}):
            skill_runs[sid] = skill_runs.get(sid, 0) + 1
            skill_pass[sid] = skill_pass.get(sid, 0) + (1 if passed else 0)
    rate10 = pass10 / max(1, n)
    # Lệch "có / không" chỉ trong các lượt VÀO được phòng 10 (cùng số lần chọn thẻ ≈ 8): bỏ thiên lệch sống sót của cột 02 §13 (lượt chết
    # sớm có ít kỹ năng hơn nên kỹ năng nào cũng "có lợi") — còn lại là tác dụng thật lên trận Thuồng Luồng.
    reach = [r for r in runs if int(r.get("phong", 0)) >= 10 or bool(r.get("qua_10", False))]
    with_without = {}
    for sid in skill_runs:
        a = [bool(r.get("qua_10", False)) for r in reach if sid in r.get("ky_nang_den_10", {})]
        b = [bool(r.get("qua_10", False)) for r in reach if sid not in r.get("ky_nang_den_10", {})]
        if a and b:
            with_without[sid] = {"co": len(a), "khong": len(b), "lech_diem": (sum(a) / len(a) - sum(b) / len(b)) * 100.0}
    out.update({
        "ti_le_thang": wins / max(1, n), "ti_le_qua_10": rate10, "phong_chet_trung_vi": median(deaths),
        "giay_phong_trung_vi": median(room_times), "trung_boi": hit_by, "chet_boi": killed_by, "mat_mau_phong": dmg_room,
        "trum": {k: {"tran": v["tran"], "ha": v["ha"], "ti_le_ha": v["ha"] / max(1, v["tran"]), "giay_ha_trung_vi": median(v["giay_ha"]),
                     "dps_trung_vi": median(v["dps"]), "trung_tb": v["trung"] / max(1, v["tran"])} for k, v in bosses.items()},
        "theo_ky_nang": {k: {"so_luot": c, "ti_le_qua_10": skill_pass[k] / c, "lech_diem": (skill_pass[k] / c - rate10) * 100.0,
                             "co_khong_den_10": with_without.get(k, {})}
                         for k, c in skill_runs.items()},
        "theo_so_do": {k: {"so_phong": v["phong"], "giay_trung_vi": median(v["giay"]),
                           "giay_moi_diem_trung_vi": median(v["giay_diem"]), "chi_phong_1": v["chi_phong_1"], "mat_mau_tb": v["mat_mau"] / max(1, v["phong"]),
                           "ti_le_chet": v["chet"] / max(1, v["phong"])} for k, v in maps.items()},
        "quai_gap": met, "quai_ket": stuck, "ti_le_quai_ket": stuck / max(1, met), "giay_ket": stuck_s,
        "vo_dau": jars,
    })
    return out


def with_without(runs, key, twins):
    ids = set()
    for r in runs:
        for k in r.get(key, {}):
            if k.startswith("sk_") == twins:
                ids.add(k)
    out = {}
    for sid in ids:
        a = [r.get("ket_qua") == "thang" for r in runs if sid in r.get(key, {})]
        b = [r.get("ket_qua") == "thang" for r in runs if sid not in r.get(key, {})]
        ra = sum(a) / len(a) if a else 0.0
        rb = sum(b) / len(b) if b else 0.0
        out[sid] = {"so_luot": len(a), "ti_le_thang": ra, "co_khong": (ra - rb) * 100.0 if a and b else 0.0}
    return out


def summarize_m2(runs):
    r11 = [r for r in runs if r.get("ky_nang_den_11")]
    r20 = [r for r in runs if r.get("ky_nang_den_20")]
    twins = with_without(r20, "ky_nang_den_20", True)
    taken, won = {}, {}
    shop = {}
    iron = {"nhat": 0, "nem": 0, "trung": 0, "tran_toi_pha_3": 0, "tran_trung_it_nhat_1": 0}
    for r in runs:
        for t in r.get("song_ky", []):
            taken[t] = taken.get(t, 0) + 1
            won[t] = won.get(t, 0) + (1 if r.get("ket_qua") == "thang" else 0)
        for m in r.get("cho_mua", []):
            shop[m] = shop.get(m, 0) + 1
        for k in ("nhat", "nem", "trung"):
            iron[k] += int(r.get("sat_nung", {}).get(k, 0))
        for b in r.get("trum", []):
            if not b.get("phu") and int(b.get("pha_cuoi", 1)) >= 3:
                iron["tran_toi_pha_3"] += 1
                iron["tran_trung_it_nhat_1"] += 1 if int(b.get("sat_nung_trung", 0)) > 0 else 0
    for t, c in taken.items():
        twins.setdefault(t, {})
        twins[t]["so_luot_lay"] = c
        twins[t]["ti_le_thang_khi_lay"] = won[t] / c
    iron["ti_le"] = iron["tran_trung_it_nhat_1"] / max(1, iron["tran_toi_pha_3"])
    # Chặng chết (lượt thua theo phòng chết: ≤ 10 / 11–19 / 20) và vỏ sò lúc vào phòng 11 (02 §1.3: ≈ 110–150) — M2, 20/10.
    lost = [int(r["phong"]) for r in runs if r.get("ket_qua") == "thua"]
    stages = {"<=10": sum(1 for p in lost if p <= 10), "11-19": sum(1 for p in lost if 11 <= p <= 19), "20": sum(1 for p in lost if p >= 20)}
    shells11 = [int(r["vo_so_den_11"]) for r in runs if int(r.get("vo_so_den_11", -1)) >= 0]
    return {"theo_ky_nang_thang": with_without(r11, "ky_nang_den_11", False), "theo_song_ky": twins, "sat_nung": iron,
            "cho_mua": shop, "so_luot_toi_11": len(r11), "so_luot_toi_20": len(r20), "chang_chet": stages,
            "vo_so_den_11_trung_vi": median(shells11) if shells11 else None}


def show_m2(s):
    pk = s.get("theo_ky_nang_thang", {})
    if pk:
        print(f"Theo kỹ năng — thắng chương (build lúc vào phòng 11, {s['so_luot_toi_11']} lượt tới 11; thắng khi có · có − không, 02 §13 ±15):")
        for k, v in sorted(pk.items(), key=lambda x: -x[1]["co_khong"]):
            flag = "  ← lệch quá 15" if abs(v["co_khong"]) > 15 and v["so_luot"] >= 20 else ""
            print(f"  {k:<16} {v['so_luot']:4d} lượt · {v['ti_le_thang'] * 100:5.1f}% · {v['co_khong']:+5.1f}{flag}")
    pt = s.get("theo_song_ky", {})
    if pt:
        print(f"Theo Song Kỹ (lấy · thắng khi lấy · [có − không trong {s['so_luot_toi_20']} lượt tới phòng 20]):")
        for k, v in sorted(pt.items()):
            print(f"  {k:<12} lấy {v.get('so_luot_lay', 0):4d} lượt · thắng {v.get('ti_le_thang_khi_lay', 0) * 100:5.1f}% · [{v.get('co_khong', 0):+5.1f}]")
    sn = s.get("sat_nung", {})
    if sn.get("tran_toi_pha_3") or sn.get("nhat"):
        print(f"Khối Sắt Nung: nhặt {sn['nhat']} · ném {sn['nem']} · trúng {sn['trung']} · trận tới pha 3: {sn['tran_toi_pha_3']}, "
              f"ném trúng ≥ 1 lần {sn['tran_trung_it_nhat_1']} ({sn['ti_le'] * 100:.0f}% — 02 §13: ≥ 60%)")
    if s.get("cho_mua"):
        print("Chợ đã mua:", top(s["cho_mua"]))
    if s.get("vo_so_den_11_trung_vi") is not None:
        print(f"Vỏ sò lúc vào phòng 11 (trung vị, 02 §1.3: ≈ 110–150): {s['vo_so_den_11_trung_vi']}")
    cs = s.get("chang_chet")
    if cs:
        lost = max(1, sum(cs.values()))
        print(f"Lượt thua theo chặng: ≤ 10: {cs['<=10']} ({cs['<=10'] * 100 / lost:.0f}%) · 11–19: {cs['11-19']} · 20: {cs['20']} "
              f"(trung vị ≥ 11 cần chặng ≤ 10 < 50% lượt thua)")
    w = s["ti_le_thang"]
    d = s["phong_chet_trung_vi"] or 0
    print(f"Tiêu chí M2 (1) — thắng chương 25–35%: {'ĐẠT' if 0.25 <= w <= 0.35 else 'CHƯA'} ({w * 100:.1f}%) · "
          f"phòng chết trung vị 11–14: {'ĐẠT' if 11 <= d <= 14 else 'CHƯA'} ({d})")


def top(d, k=8):
    return ", ".join(f"{a} {b}" for a, b in sorted(d.items(), key=lambda x: -x[1])[:k]) or "—"


def show(s):
    res = ", ".join(f"{k} {v}" for k, v in s["ket_qua"].items())
    print(f"{s['so_luot']} lượt ({res}) · thắng {s['ti_le_thang'] * 100:.1f}% · qua phòng 10: {s['ti_le_qua_10'] * 100:.1f}% "
          f"(M1: 45–65%) · phòng chết trung vị {s['phong_chet_trung_vi'] or '—'} · phòng sạch trung vị {s['giay_phong_trung_vi']:.1f} s")
    for k, b in s["trum"].items():
        print(f"Trùm {k}: {b['tran']} trận, hạ {b['ti_le_ha'] * 100:.0f}%, thời gian hạ trung vị {b['giay_ha_trung_vi']:.1f} s, "
              f"DPS hiệu dụng trung vị {b['dps_trung_vi']:.1f}, trúng TB {b['trung_tb']:.1f}")
    print("Bị trúng bởi:", top(s["trung_boi"]))
    print("Đòn kết liễu:", top(s["chet_boi"]))
    if s["mat_mau_phong"]:
        n = max(1, s["so_luot"])
        print("Máu mất TB theo phòng:", " ".join(f"{k}:{v / n:.1f}" for k, v in sorted(s["mat_mau_phong"].items(), key=lambda x: int(x[0]))))
    if s.get("theo_so_do"):
        # ±30% trung vị bể (giây sạch); sơ đồ chỉ dùng cho phòng 1 (B(1) = 5) không vào bể, so theo giây mỗi điểm ngân sách — như mo_phong.gd.
        pool_rows = [v for v in s["theo_so_do"].values() if not v.get("chi_phong_1")]
        pool = median([v["giay_trung_vi"] for v in pool_rows if v["giay_trung_vi"] > 0])
        pool_pt = median([v.get("giay_moi_diem_trung_vi", 0) for v in pool_rows if v.get("giay_moi_diem_trung_vi", 0) > 0])
        print(f"Theo sơ đồ (phòng chiến đấu; trung vị bể {pool:.1f} s = {pool_pt:.2f} s/điểm ngân sách — THIET_KE_MAN §7.3: "
              f"mỗi sơ đồ ±30%; sơ đồ chỉ phòng 1 so theo s/điểm):")
        for k, v in sorted(s["theo_so_do"].items()):
            pt = v.get("giay_moi_diem_trung_vi", 0)
            p1 = bool(v.get("chi_phong_1"))
            if p1 and pool_pt > 0 and pt > 0:
                off = abs(pt / pool_pt - 1) > 0.3
            else:
                off = pool > 0 and abs(v["giay_trung_vi"] / pool - 1) > 0.3
            flag = "  ← lệch quá 30%" if off and v["so_phong"] >= 20 else ""
            print(f"  {k:<12} {v['so_phong']:5d} phòng · sạch {v['giay_trung_vi']:5.1f} s ({pt:4.2f} s/điểm){' [chỉ phòng 1]' if p1 else ''} · "
                  f"−{v['mat_mau_tb']:4.1f} máu · chết {v['ti_le_chet'] * 100:4.1f}%{flag}")
    print(f"Quái kẹt (≥ 3 s đứng yên, không đường bắn / không áp sát): {s.get('quai_ket', 0)}/{s.get('quai_gap', 0)} "
          f"= {s.get('ti_le_quai_ket', 0) * 100:.2f}% · tổng {s.get('giay_ket', 0):.0f} s")
    vd = s.get("vo_dau", {})
    if vd.get("vo_dau_no", 0):
        print(f"Vò dầu rái: nổ {vd['vo_dau_no']} lần (đạn ta làm vỡ {vd['vo_dau_ta_no']}, đạn quái {vd['vo_dau_quai_no']}) · "
              f"quái trúng {vd['vo_dau_trung_quai']} lượt · nổ trúng ≥ 2 quái {vd['vo_dau_no_cum']} lần · nổ trúng người chơi {vd['vo_dau_trung_ta']} lần")
    if s["theo_ky_nang"]:
        print("Theo kỹ năng (tỉ lệ qua phòng 10 khi có · lệch, điểm % — 02 §13: ±15 · [có − không, chỉ lượt vào được phòng 10]):")
        for k, v in sorted(s["theo_ky_nang"].items(), key=lambda x: -x[1]["lech_diem"]):
            flag = "  ← lệch quá 15" if abs(v["lech_diem"]) > 15 and v["so_luot"] >= 20 else ""
            ck = v.get("co_khong_den_10") or {}
            extra = f" · [{ck['lech_diem']:+5.1f}]" if ck else ""
            print(f"  {k:<16} {v['so_luot']:4d} lượt · {v['ti_le_qua_10'] * 100:5.1f}% · {v['lech_diem']:+5.1f}{extra}{flag}")


def main(argv):
    out_path = None
    paths = []
    for a in argv:
        if a.startswith("--ra="):
            out_path = a[5:]
        else:
            paths.append(a)
    runs, cfgs = load(paths)
    if not cfgs:
        print("không đọc được file nào", file=sys.stderr)
        return 1
    keys = ("bot", "chuong", "do_kho", "phien_ban_luat", "dung_phong", "luyen_trum", "vu_khi")
    first = {k: cfgs[0].get(k) for k in keys}
    for c in cfgs[1:]:
        if {k: c.get(k) for k in keys} != first:
            print(f"các file khác cấu hình: {first} ≠ {({k: c.get(k) for k in keys})}", file=sys.stderr)
            return 2
    s = summarize(runs)
    s.update(summarize_m2(runs))
    show(s)
    show_m2(s)
    if out_path:
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump({"cau_hinh": cfgs[0], "tong_hop": s, "luot": runs}, f, ensure_ascii=False, indent=1)
        print("Đã ghi", out_path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
