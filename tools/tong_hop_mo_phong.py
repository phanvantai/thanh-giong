#!/usr/bin/env python3
"""Gộp báo cáo mô phỏng bot (docs/07 §9.3) — đầu ra `tools/mo_phong.gd --ra=<file>.json` — và in bảng tổng hợp.

Dùng:
    python3 tools/tong_hop_mo_phong.py bao-cao/mp_*.json            # in bảng
    python3 tools/tong_hop_mo_phong.py --ra=bao-cao/mp_gop.json a.json b.json   # gộp + ghi một file (định dạng như mo_phong.gd)

Bảng: số lượt, kết quả, tỉ lệ thắng, tỉ lệ qua phòng 10 (tiêu chí M1 (3): 45–65%), phòng chết trung vị, thời gian phòng sạch trung vị,
trùm (tỉ lệ hạ, thời gian hạ trung vị, DPS hiệu dụng trung vị), nguồn đòn trúng / kết liễu, máu mất theo phòng, theo kỹ năng
(tỉ lệ qua phòng 10 khi build lúc vào phòng 10 có kỹ năng, lệch so với trung bình — 02 §13: trong ±15 điểm %).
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
        for sid in r.get("ky_nang_den_10", {}):
            skill_runs[sid] = skill_runs.get(sid, 0) + 1
            skill_pass[sid] = skill_pass.get(sid, 0) + (1 if passed else 0)
    rate10 = pass10 / max(1, n)
    out.update({
        "ti_le_thang": wins / max(1, n), "ti_le_qua_10": rate10, "phong_chet_trung_vi": median(deaths),
        "giay_phong_trung_vi": median(room_times), "trung_boi": hit_by, "chet_boi": killed_by, "mat_mau_phong": dmg_room,
        "trum": {k: {"tran": v["tran"], "ha": v["ha"], "ti_le_ha": v["ha"] / max(1, v["tran"]), "giay_ha_trung_vi": median(v["giay_ha"]),
                     "dps_trung_vi": median(v["dps"]), "trung_tb": v["trung"] / max(1, v["tran"])} for k, v in bosses.items()},
        "theo_ky_nang": {k: {"so_luot": c, "ti_le_qua_10": skill_pass[k] / c, "lech_diem": (skill_pass[k] / c - rate10) * 100.0}
                         for k, c in skill_runs.items()},
    })
    return out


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
    if s["theo_ky_nang"]:
        print("Theo kỹ năng (tỉ lệ qua phòng 10 khi có · lệch, điểm % — 02 §13: ±15):")
        for k, v in sorted(s["theo_ky_nang"].items(), key=lambda x: -x[1]["lech_diem"]):
            flag = "  ← lệch quá 15" if abs(v["lech_diem"]) > 15 and v["so_luot"] >= 20 else ""
            print(f"  {k:<16} {v['so_luot']:4d} lượt · {v['ti_le_qua_10'] * 100:5.1f}% · {v['lech_diem']:+5.1f}{flag}")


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
    show(s)
    if out_path:
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump({"cau_hinh": cfgs[0], "tong_hop": s, "luot": runs}, f, ensure_ascii=False, indent=1)
        print("Đã ghi", out_path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
