#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh toàn bộ âm thanh vào godot/assets/am/ (06 §7). Chạy lại ra đúng file cũ (seed cố định).

    python3 tools/sinh_am/tat_ca.py              # hiệu ứng + nhạc + danh_sach.json + README.md, rồi chạy kiem_am.py
    python3 tools/sinh_am/tat_ca.py --chi=sfx    # chỉ hiệu ứng (nhanh)
    python3 tools/sinh_am/tat_ca.py --chi=nhac   # chỉ nhạc
    python3 tools/sinh_am/tat_ca.py --chi=sfx_hoa_rong,nh_c1   # chỉ vài id

Đầu ra:
    godot/assets/am/hieu_ung/<id>.wav    WAV 16-bit 44,1 kHz mono
    godot/assets/am/nhac/<id>.ogg        OGG Vorbis (oggenc -q 4, serial cố định) — lặp liền mạch
    godot/assets/am/danh_sach.json       siêu dữ liệu cho scripts/audio.gd (bus, số tiếng tối đa, lặp, lớp, sự kiện)
    godot/assets/am/README.md            danh sách âm + số đo
    tools/out/am/<id>.wav                bản gốc WAV của nhạc (không commit — tools/out/ trong .gitignore)
"""

from __future__ import annotations

import hashlib
import json
import os
import subprocess
import sys
import zlib

DUOI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DUOI)

import numpy as np  # noqa: E402

import hieu_ung as hu  # noqa: E402
import nhac  # noqa: E402
from chung import SR, db, dinh, dinh_that, ghi_wav, lufs, rms, tu_db  # noqa: E402

GOC = os.path.normpath(os.path.join(DUOI, "..", ".."))
AM = os.path.join(GOC, "godot", "assets", "am")
OUT = os.path.join(GOC, "tools", "out", "am")


def seed_cua(id_: str) -> int:
    return zlib.crc32(id_.encode("utf-8"))


def ma_hoa_ogg(wav: str, ogg: str, id_: str) -> None:
    subprocess.run(["oggenc", "-Q", "-q", "4", "--serial", str(seed_cua(id_) & 0x7FFFFFFF),
                    "-c", f"TITLE={id_}", "-o", ogg, wav], check=True)


def sinh_hieu_ung(chon: set[str] | None) -> dict:
    os.makedirs(os.path.join(AM, "hieu_ung"), exist_ok=True)
    ra = {}
    for h in hu.DANH_SACH:
        rel = f"hieu_ung/{h.id}.wav"
        muc = {"tep": rel, "mo_ta": h.mo_ta, "bus": h.bus, "toi_da": h.toi_da, "cach_ms": h.cach_ms,
               "cao_do": h.cao_do, "lap": h.lap, "nhom": h.nhom, "su_kien": list(h.su_kien)}
        if h.id in hu.CAO_DO_LY_DO:
            muc["cao_do_ly_do"] = hu.CAO_DO_LY_DO[h.id]
        if chon is None or h.id in chon:
            x = hu.sinh(h, seed_cua(h.id))
            ghi_wav(os.path.join(AM, rel), x)
            print(f"  {h.id:24} {len(x) / SR:5.2f} s  đỉnh {db(dinh(x)):6.1f} dBFS  RMS {db(rms(x)):6.1f} dB")
        muc["dai"] = round(_dai_wav(os.path.join(AM, rel)), 3)
        ra[h.id] = muc
    return ra


def _dai_wav(p: str) -> float:
    if not os.path.exists(p):
        return 0.0
    return (os.path.getsize(p) - 44) / 2 / SR


def sinh_nhac(chon: set[str] | None) -> dict:
    os.makedirs(os.path.join(AM, "nhac"), exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    ra = {}
    for id_, ham in nhac.BAN.items():
        lop_phu = nhac.LOP_PHU.get(id_, [])
        muc = {"tep": f"nhac/{id_}.ogg", "lap": True, "lop": {f: f"nhac/{id_}_{f}.ogg" for f in lop_phu}}
        if chon is None or id_ in chon:
            ban, he_so = ham()
            chinh = [k for k in ban.lop if k not in lop_phu]
            x = nhac.tron_lop(ban, he_so, chinh)
            x, g = nhac.hoan_thien(x, -18.0)
            cac_lop = {"": x}
            for f in lop_phu:
                y = nhac.tron_lop(ban, he_so, [f])
                # cùng lọc + cùng hệ số khuếch đại với lớp chính để tỉ lệ trộn giữ đúng
                # (lớp có thể lọc cao hơn 30 Hz — nhac.LOC_CAO_LOP — để năng lượng nằm ở dải loa nhỏ phát được)
                from scipy import signal
                fc = nhac.LOC_CAO_LOP.get(f, 30.0)
                sos = signal.butter(2, fc / (SR / 2), btype="highpass", output="sos")
                y = nhac._loc_vong(y, sos) * g
                # lớp gõ dày có đỉnh nhọn: nén đỉnh mềm (không nhớ trạng thái → giữ lặp liền mạch) để tổng các lớp
                # không phải hạ cả bản chính xuống dưới −18 LUFS
                tran = nhac.TRAN_LOP.get(f)
                if tran is not None:
                    y = nhac.nen_dinh_mem(y, tu_db(tran))
                cac_lop[f] = y
            # bảo đảm tổng các lớp không vượt −0,8 dBTP (trong game bus Nhac mặc định −3 dB + chặn đỉnh ở Master,
            # nên đây chỉ là chống vỡ khi phát file thô): nếu vượt thì hạ đều mọi lớp (giữ tỉ lệ)
            tong = sum(cac_lop.values())
            p = dinh_that(tong)
            if p > tu_db(-0.8):
                h = tu_db(-0.8) / p
                cac_lop = {k: v * h for k, v in cac_lop.items()}
                print(f"  {id_}: hạ {db(h):.2f} dB để tổng các lớp ≤ −0,8 dBTP")
            for f, y in cac_lop.items():
                ten = id_ + (f"_{f}" if f else "")
                wav = os.path.join(OUT, ten + ".wav")
                ghi_wav(wav, y)
                ma_hoa_ogg(wav, os.path.join(AM, "nhac", ten + ".ogg"), ten)
                print(f"  {ten:24} {len(y) / SR:6.2f} s  {ban.so_o} ô × {ban.nhip:g} BPM  "
                      f"LUFS {lufs(y, vong=True):6.1f}  đỉnh thật {db(dinh_that(y)):6.1f} dBTP")
            muc.update({"ten": ban.ten, "nhip": ban.nhip, "so_o": ban.so_o, "dai": round(ban.n / SR, 3)})
        else:
            cu = _doc_danh_sach().get("nhac", {}).get(id_, {})
            for k in ("ten", "nhip", "so_o", "dai"):
                if k in cu:
                    muc[k] = cu[k]
        ra[id_] = muc
    return ra


def _doc_danh_sach() -> dict:
    p = os.path.join(AM, "danh_sach.json")
    if os.path.exists(p):
        with open(p, encoding="utf-8") as f:
            return json.load(f)
    return {}


def ghi_danh_sach(ds_hu: dict, ds_nh: dict) -> dict:
    # sự kiện → danh sách luật (có điều kiện đứng trước, luật đầu tiên khớp thắng)
    su_kien: dict[str, list] = {}
    for id_, m in ds_hu.items():
        for loai, khi in m.get("su_kien", []):
            su_kien.setdefault(loai, []).append({"id": id_, "khi": khi})
    for loai in su_kien:
        su_kien[loai].sort(key=lambda r: -len(r["khi"]))
    for m in ds_hu.values():
        m["su_kien"] = [loai for loai, _ in m.get("su_kien", [])]
    ds = {
        "phien_ban": 1,
        "ghi_chu": "SINH RA bởi tools/sinh_am/tat_ca.py — không sửa tay. scripts/audio.gd đọc file này.",
        "bus": {"Nhac": {"mac_dinh": 0.7}, "HieuUng": {"mac_dinh": 0.9}, "GiaoDien": {"mac_dinh": 0.9}},
        "hieu_ung": ds_hu,
        "nhac": ds_nh,
        "su_kien": su_kien,
    }
    with open(os.path.join(AM, "danh_sach.json"), "w", encoding="utf-8") as f:
        json.dump(ds, f, ensure_ascii=False, indent=1, sort_keys=False)
        f.write("\n")
    return ds


def ghi_readme(ds: dict) -> None:
    import kiem_am
    ket_qua, loi = kiem_am.kiem_tat_ca(AM)
    do = {r["id"]: r for r in ket_qua}
    d = []
    d.append("# Âm thanh — `godot/assets/am/`\n")
    d.append("**SINH RA bằng code** — không sửa tay. Nguồn: `tools/sinh_am/` (06 §7). Chạy lại:\n")
    d.append("```bash\npython3 tools/sinh_am/tat_ca.py      # sinh + kiểm (từ games/lac-long-quan/)\n"
             "python3 tools/sinh_am/kiem_am.py     # chỉ kiểm: đỉnh, RMS, LUFS, clipping, chỗ nối lặp\n```\n")
    d.append("Cách dùng trong game: autoload `AmThanh` (`scripts/audio.gd`) — `AmThanh.play(\"sfx_trung_quai\")`, `AmThanh.play_sim_event(e)`, "
             "`AmThanh.play_music(\"nh_c1\")`, `AmThanh.set_boss_layer(true)`, `AmThanh.duck_music(true)`, "
             "`AmThanh.set_nightmare(true)`. Siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, "
             "sự kiện gợi ý) ở `danh_sach.json`.\n")
    d.append("## Nhạc (OGG Vorbis q4, 44,1 kHz mono, lặp liền mạch)\n")
    d.append("| id | Tên | Nhịp | Ô nhịp | Dài (s) | LUFS | Đỉnh thật (dBTP) | KB | Nối lặp |")
    d.append("|---|---|---|---|---|---|---|---|---|")
    for id_, m in ds["nhac"].items():
        for ten_lop, rel in [("", m["tep"])] + list(m.get("lop", {}).items()):
            k = id_ + (f"/{ten_lop}" if ten_lop else "")
            r = do.get(k, {})
            noi = r.get("noi_lap", {})
            ten = m.get("ten", "") if not ten_lop else f"lớp {ten_lop}: trống dồn gấp đôi, bật khi trùm < 30% máu"
            d.append(f"| `{rel}` | {ten} | {m.get('nhip', '')} | {m.get('so_o', '')} | {r.get('dai', 0):.2f} | "
                     f"{r.get('lufs', 0):.1f} | {r.get('dinh_that_db', 0):.1f} | {r.get('kb', 0):.0f} | "
                     f"{'đạt' if noi.get('dat') else 'LỖI'} |")
    d.append("\nLặp: độ dài = số nguyên ô nhịp, điểm lặp ở đầu ô 1; phần ngân vượt cuối bản được cộng vòng vào đầu bản, "
             "nền sóng tạo tuần hoàn → mẫu cuối nối mẫu đầu liền mạch (kiểm trên bản OGG đã giải mã). "
             "Ác Mộng dùng cùng bản: `AmThanh.set_nightmare(true)` hạ cao độ 1 nửa cung + lọc thông thấp nhẹ. "
             "**Cao độ hạ bằng `pitch_scale` 0,944 nên nhịp cũng chậm 5,6%** (nh_c1 110 → 103,8 BPM, nh_trum 132 → "
             "124,6 BPM; lớp 2 vẫn đồng bộ) — cố ý: nặng nề hơn hợp Ác Mộng, không tốn CPU như `AudioEffectPitchShift` "
             "(FFT) trên điện thoại. Muốn giữ nhịp thì sinh sẵn bản Ác Mộng (thêm ~1 MB OGG mỗi bản).\n")
    d.append(f"Lớp 2 của `nh_trum` lọc cao {nhac.LOC_CAO_LOP['lop2']:.0f} Hz, nén đỉnh mềm và dồn phách/mõ/trống cơm \"tình\" (1–4 kHz) để vẫn nghe rõ trên loa "
             "điện thoại; `kiem_am.py` bắt buộc bật lớp 2 làm bản to thêm ≥ 2 LU sau lọc thông cao 400 Hz (giả lập loa nhỏ).\n")
    d.append("## Hiệu ứng (WAV 16-bit, 44,1 kHz mono)\n")
    d.append("Nhóm `m1` = 20 hiệu ứng ưu tiên của M1; `m1_them` = cần cho nội dung M1 (Cá Kiếm húc, Miếu hồi máu). "
             "Cột *Sự kiện* là loại sự kiện mô phỏng (`Events.*`, scripts/core/events.gd) tự phát âm đó khi lớp view "
             "chuyển sự kiện vào `AmThanh.play_sim_event(e)` (điều kiện xem `su_kien` trong danh_sach.json). "
             "Âm giao diện (thẻ, nút) do lớp ui gọi `AmThanh.play(id)`.\n")
    d.append("| id | Mô tả | Nhóm | Bus | Tối đa | Cách (ms) | Dài (s) | Đỉnh (dBFS) | RMS (dB) | Tụt loa nhỏ (dB) | Sự kiện |")
    d.append("|---|---|---|---|---|---|---|---|---|---|---|")
    for id_, m in ds["hieu_ung"].items():
        r = do.get(id_, {})
        d.append(f"| `{id_}` | {m['mo_ta']} | {m['nhom']} | {m['bus']} | {m['toi_da']} | {m['cach_ms']} | "
                 f"{r.get('dai', 0):.2f} | {r.get('dinh_db', 0):.1f} | {r.get('rms_db', 0):.1f} | "
                 f"{r.get('tut_loa_nho_db', 0):.1f} | "
                 f"{', '.join(m.get('su_kien', []))} |")
    d.append("\nNhóm `m2` = sinh sẵn cho Ngư Tinh (M2), chưa dùng ở M1. Trùm phụ (Thuồng Luồng) và trùm chết → "
             "`sfx_trum_chet` (sự kiện `enemy_killed` có `boss = true`); Tinh Anh chết → `sfx_tinh_anh_chet`.\n")
    d.append("**Loa nhỏ**: mỗi hiệu ứng đo độ to ngắn hạn (cửa sổ 100 ms, trọng số K) ở dải đầy đủ và sau lọc thông cao "
             "400 Hz bậc 4 (giả lập loa điện thoại); `kiem_am.py` báo lỗi nếu tụt quá 6 dB. Cột *Tụt loa nhỏ* dưới đây.\n")
    d.append("### Ngoại lệ đổi cao độ (06 §7.4 quy định ±5%)\n")
    for id_, m in ds["hieu_ung"].items():
        if "cao_do_ly_do" in m:
            d.append(f"- `{id_}` ±{m['cao_do'] * 100:.0f}% — {m['cao_do_ly_do']}")
    d.append("\nCòn lại theo 06 §7.3 (làm ở mốc sau): `sfx_no_ban`, `sfx_riu_xoay`, `sfx_long_chau`, `sfx_khien_chan`, "
             "`sfx_no_toa`, `sfx_tho_dat`, `sfx_ong`, `sfx_ma_troi`, `sfx_song_quet`, `sfx_sat_nung_nhat`, "
             "`sfx_sat_nung_trung`, `sfx_trong_danh`, `sfx_pha_giap`, `sfx_nuoc_dang`, `sfx_duoi_rung`, `sfx_ui_khac`, "
             "`sfx_ui_thieu`, `sfx_ui_thuong`; nhạc `nh_lang`, `nh_c2`, `nh_c3`, `nh_ket`, `st_thang`, `st_thua`.\n")
    tong_hu = sum(r["kb"] for r in ket_qua if r["loai"] == "hieu_ung")
    tong_nh = sum(r["kb"] for r in ket_qua if r["loai"] == "nhac")
    d.append(f"Dung lượng: hiệu ứng {tong_hu / 1024:.2f} MB / 6 MB · nhạc {tong_nh / 1024:.2f} MB / 12 MB. "
             f"Kiểm: {'0 lỗi' if not loi else str(len(loi)) + ' lỗi'}.\n")
    with open(os.path.join(AM, "README.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(d))


def main() -> int:
    chon = None
    for a in sys.argv[1:]:
        if a.startswith("--chi="):
            v = a.split("=", 1)[1]
            if v == "sfx":
                chon = {h.id for h in hu.DANH_SACH}
            elif v == "nhac":
                chon = set(nhac.BAN)
            else:
                chon = set(v.split(","))
    print("Hiệu ứng:")
    ds_hu = sinh_hieu_ung(chon)
    print("Nhạc:")
    ds_nh = sinh_nhac(chon)
    ds = ghi_danh_sach(ds_hu, ds_nh)
    ghi_readme(ds)
    print("Kiểm:")
    import kiem_am
    return kiem_am.main()


if __name__ == "__main__":
    sys.exit(main())
