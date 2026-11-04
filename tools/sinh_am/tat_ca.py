#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Sinh toàn bộ âm thanh vào assets/am/ (06 §7). Chạy lại ra đúng file cũ (seed cố định).

    python3 tools/sinh_am/tat_ca.py              # hiệu ứng + nhạc + danh_sach.json + README.md, rồi chạy kiem_am.py
    python3 tools/sinh_am/tat_ca.py --chi=sfx    # chỉ hiệu ứng (nhanh)
    python3 tools/sinh_am/tat_ca.py --chi=nhac   # chỉ nhạc
    python3 tools/sinh_am/tat_ca.py --chi=sfx_hoa_rong,nh_c1   # chỉ vài id
    python3 tools/sinh_am/tat_ca.py --chi=nh_c5                # chỉ một bản (file khác giữ nguyên byte; danh_sach.json + README.md ghi lại)

Đầu ra:
    assets/am/hieu_ung/<id>.wav    WAV 16-bit 44,1 kHz mono
    assets/am/nhac/<id>.ogg        OGG Vorbis (oggenc -q 4, serial cố định) — lặp liền mạch
    assets/am/danh_sach.json       siêu dữ liệu cho src/audio.gd (bus, số tiếng tối đa, lặp, lớp, sự kiện)
    assets/am/README.md            danh sách âm + số đo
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
AM = os.path.join(GOC, "assets", "am")
OUT = os.path.join(GOC, "tools", "out", "am")


def seed_cua(id_: str) -> int:
    return zlib.crc32(id_.encode("utf-8"))


def hang_su_kien() -> set[str]:
    """Giá trị mọi hằng `const X := "..."` trong src/core/events.gd (hợp đồng sự kiện của luồng A)."""
    import re
    duong = os.path.join(GOC, "src", "core", "events.gd")
    try:
        with open(duong, encoding="utf-8") as f:
            return set(re.findall(r'^const\s+[A-Z0-9_]+\s*:?=\s*"([^"]+)"', f.read(), re.M))
    except OSError:
        return set()


def su_kien_de_nghi_con_lai() -> dict[str, str]:
    """SU_KIEN_DE_NGHI trừ những loại luồng A đã thêm hằng — sinh lại là tự gọn, không cần sửa tay hieu_ung.py."""
    co = hang_su_kien()
    return {k: v for k, v in hu.SU_KIEN_DE_NGHI.items() if k not in co}


def ma_hoa_ogg(wav: str, ogg: str, id_: str) -> None:
    subprocess.run(["oggenc", "-Q", "-q", "4", "--serial", str(seed_cua(id_) & 0x7FFFFFFF),
                    "-c", f"TITLE={id_}", "-o", ogg, wav], check=True)


def sinh_hieu_ung(chon: set[str] | None) -> dict:
    os.makedirs(os.path.join(AM, "hieu_ung"), exist_ok=True)
    ra = {}
    for h in hu.DANH_SACH:
        rel = f"hieu_ung/{h.id}.wav"
        muc = {"tep": rel, "mo_ta": h.mo_ta, "bus": h.bus, "toi_da": h.toi_da, "cach_ms": h.cach_ms,
               "cao_do": h.cao_do, "lap": h.lap, "nhom": h.nhom, "uu_tien": h.uu_tien, "su_kien": list(h.su_kien)}
        if h.nhuong_nhac is not None:
            muc["nhuong_nhac"] = {"db": h.nhuong_nhac[0], "giay": h.nhuong_nhac[1]}
        if h.chuoi is not None:
            muc["chuoi"] = dict(h.chuoi)
        if h.kem:
            muc["kem"] = [list(k) for k in h.kem]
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
        lap = id_ not in nhac.KHONG_LAP
        muc = {"tep": f"nhac/{id_}.ogg", "lap": lap, "lop": {f: f"nhac/{id_}_{f}.ogg" for f in lop_phu}}
        if chon is None or id_ in chon:
            ban, he_so = ham()
            chinh = [k for k in ban.lop if k not in lop_phu]
            x = nhac.tron_lop(ban, he_so, chinh)
            x, g = nhac.hoan_thien(x, -18.0, vong=lap)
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
                      f"LUFS {lufs(y, vong=lap):6.1f}  đỉnh thật {db(dinh_that(y)):6.1f} dBTP")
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
    # luật im lặng (id rỗng) đứng trước luật thường có cùng số điều kiện (sắp xếp ổn định)
    su_kien: dict[str, list] = {}
    for loai, khi in hu.LUAT_IM:
        su_kien.setdefault(loai, []).append({"id": "", "khi": khi})
    for id_, m in ds_hu.items():
        for luat in m.get("su_kien", []):
            loai, khi = luat[0], luat[1]
            r = {"id": id_, "khi": khi}
            if len(luat) > 2:
                r.update(luat[2])
            su_kien.setdefault(loai, []).append(r)
    # thứ tự (luật đầu tiên khớp thắng): luật im lặng → luật theo nguồn sát thương (`source`: rồng, rắn nước, Cháy...)
    # → còn lại theo số điều kiện giảm dần; cùng hạng giữ thứ tự khai báo. Nhờ vậy nhịp Cháy trên trùm vẫn im, thân
    # rồng trúng trùm vẫn ra tiếng rồng (không bị luật "trúng trùm" nuốt).
    for loai in su_kien:
        su_kien[loai].sort(key=lambda r: (0 if r["id"] == "" else 1, 0 if "source" in r["khi"] else 1, -len(r["khi"])))
    for m in ds_hu.values():
        loai_sk: list[str] = []
        for luat in m.get("su_kien", []):
            if luat[0] not in loai_sk:
                loai_sk.append(luat[0])
        m["su_kien"] = loai_sk
    ds = {
        "phien_ban": 2,
        "ghi_chu": "SINH RA bởi tools/sinh_am/tat_ca.py — không sửa tay. src/audio.gd đọc file này.",
        "bus": hu.BUS,
        "hieu_ung": ds_hu,
        "nhac": ds_nh,
        "su_kien": su_kien,
        "su_kien_de_nghi": su_kien_de_nghi_con_lai(),
        "su_kien_tu_suy": hu.SU_KIEN_TU_SUY,
        "nhac_theo_phong": hu.NHAC_THEO_PHONG,
        "nhac_mac_dinh": hu.NHAC_MAC_DINH,
        "nhac_lang": hu.NHAC_LANG,
        "nhac_ket": hu.NHAC_KET,
        "nhac_ket_qua": hu.NHAC_KET_QUA,
        "phong_yen": hu.PHONG_YEN,
        "the_theo_bac": hu.THE_THEO_BAC,
        "can_chet": hu.CAN_CHET,
        "loi_nuoc": hu.LOI_NUOC,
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
    d.append("# Âm thanh — `assets/am/`\n")
    d.append("**SINH RA bằng code** — không sửa tay. Nguồn: `tools/sinh_am/` (06 §7). Chạy lại:\n")
    d.append("```bash\npython3 tools/sinh_am/tat_ca.py      # sinh + kiểm (từ gốc repo)\n"
             "python3 tools/sinh_am/kiem_am.py     # chỉ kiểm: đỉnh, RMS, LUFS, clipping, chỗ nối lặp\n```\n")
    d.append("Cách dùng trong game: autoload `AmThanh` (`src/audio.gd`) **tự nghe** mọi `RunController` vào cây cảnh "
             "(`events_emitted`): hiệu ứng theo sự kiện, đổi nhạc theo loại phòng, lớp 2 nhạc trùm, Ác Mộng, cận chết — "
             "lớp view không cần chuyển sự kiện. Lớp ui gọi `AmThanh.play(\"sfx_ui_cham\")`, "
             "`AmThanh.play_card_flip(bac)`; Cài đặt gọi `AmThanh.set_music_volume(x)` / `set_sfx_volume(x)`; thoát gọi "
             "`AmThanh.shutdown()`. Siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, ưu tiên, sự kiện) ở "
             "`danh_sach.json`.\n")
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
                     f"{('đạt' if noi.get('dat') else 'LỖI') if m.get('lap', True) else '— (đoạn ngắn, không lặp)'} |")
    d.append("\nLặp: độ dài = số nguyên ô nhịp, điểm lặp ở đầu ô 1; phần ngân vượt cuối bản được cộng vòng vào đầu bản, "
             "nền sóng tạo tuần hoàn → mẫu cuối nối mẫu đầu liền mạch (kiểm trên bản OGG đã giải mã). "
             "Ác Mộng dùng cùng bản: `AmThanh.set_nightmare(true)` hạ cao độ 1 nửa cung + lọc thông thấp nhẹ. "
             "**Cao độ hạ bằng `pitch_scale` 0,944 nên nhịp cũng chậm 5,6%** (nh_c1 110 → 103,8 BPM, nh_c2 96 → 90,6 BPM, nh_c3 104 → 98,2 BPM, nh_c4 90 → 85,0 BPM, nh_c5 96 → 90,6 BPM, nh_trum 132 → "
             "124,6 BPM; lớp 2 vẫn đồng bộ) — cố ý: nặng nề hơn hợp Ác Mộng, không tốn CPU như `AudioEffectPitchShift` "
             "(FFT) trên điện thoại. Muốn giữ nhịp thì sinh sẵn bản Ác Mộng (thêm ~1 MB OGG mỗi bản).\n")
    d.append(f"`{ds['nhac_lang']}` dài 20 ô (66,7 s) chứ không 64 s như 06 §7.2: 64 s × 72 BPM = 19,2 ô, không đặt điểm lặp ở "
             "đầu ô được. Làng / Chọn chương (không có RunController) gọi `AmThanh.play_village_music()`; Miếu, Chợ tự đổi "
             f"sang `{ds['nhac_lang']}` theo `nhac_theo_phong`. Đoạn ngắn (`lap = false`, không lặp, mẫu cuối về 0): sự kiện "
             "`run_ended` → " + ", ".join(f"`{k}` → `{v}`" for k, v in ds["nhac_ket_qua"].items()) +
             " (thay cho tắt nhạc dần); `bo` (bỏ lượt) vẫn tắt nhạc dần. Nhịp của đoạn ngắn chỉ để đặt nốt "
             "(st_thang 120 BPM × 2 ô = 4 s, st_thua 80 BPM × 1 ô = 3 s).\n")
    d.append("`nh_c2` (Hang Cáo Đêm, chương 2 — `chuong.json` → `nhac`): 96 BPM × 32 ô = 80 s đúng 06 §7.2. Cùng ngũ cung "
             "C D F G A nhưng hát theo **điệu Oán** (06 §7.1): mọi nốt Xự (D) và Cống (A) vào non " +
             f"{nhac.OAN_NON * 100:+.0f} cent, nhấn lên rồi rung rộng ±{nhac.OAN_RUNG * 100:.0f} cent "
             f"{nhac.OAN_RUNG_HZ:g} Hz ".replace("-", "−").replace(".", ",") +
             "(`giai_dieu(..., oan=True)`). Sáo điệu Oán dẫn, mõ hai tiếng so le, cồng trầm mở mỗi câu (06); thêm đàn bầu đáp và "
             "độc tấu trượt (chữ ký cả bộ), trống cơm \"tùng\" thưa, dây gảy trầm, nền đêm (gió hang, dế, giọt nước) thay sóng; "
             "sáo/đàn bầu có vang hang dội vòng (giữ lặp liền). Trùm phụ/trùm chương 2 vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.\n")
    d.append("`nh_c3` (Rừng Thiêng, chương 3 — `chuong.json` → `nhac`): 104 BPM × 34 ô = 78,5 s (06 §7.2 ghi 80 s: 80 s × 104 "
             "BPM = 34,67 ô, không đặt điểm lặp ở đầu ô được) = 2 ô mở (chiêng một mình) + 8 câu × 4 ô. Xoay quanh Xê (G) trên "
             "cùng ngũ cung C D F G A. Chiêng Mường ostinato so le (06 §7.1; bộ 6 chiếc A2 C3 D3 F3 G3 A3 — F3 thay E3 để giữ "
             "đúng thang), trống đồng Đông Sơn (vệt đồng sáng), sáo dẫn, đàn đá điểm xuyết (06); thêm đàn bầu đáp và độc tấu trượt, "
             "dây gảy trầm, phách tre thưa, nền rừng (lá xào xạc, chim gọi). Chiêng con quãng 8 trên đỡ phách lẻ để ostinato còn "
             "nghe trên loa điện thoại. Trùm phụ/trùm chương 3 vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.\n")
    d.append("`nh_c4` (Bến Phong Châu, chương 4 — bản 1.1 \"Bọc trăm trứng\", docs/10 §4 #15; `chuong.json` → `nhac`): "
             "90 BPM × 30 ô = 80,0 s = 2 ô mở (nước chảy + dây gảy) + 7 câu × 4 ô. Xoay quanh Cống (A) trên cùng ngũ cung "
             "C D F G A. Sáo dẫn (Âu Cơ), trống đồng Đông Sơn (đất Văn Lang), dây gảy cao chạy móc như nước chảy + lướt ngũ cung "
             "cuối câu căng, đàn bầu đáp và độc tấu trượt, chiêng Mường chỉ mở câu (không ostinato như nh_c3), cồng thưa, đàn đá "
             "điểm xuyết, dây gảy trầm, phách tre ở câu có đà; nền sông (dòng nước + róc rách), chim, giọt nước. Trống đồng nén "
             "đỉnh mềm để giữ −18 LUFS ở ≤ −1 dBTP. Trùm phụ (Ngạc Ngư) / trùm (Giao Long) vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.\n")
    d.append("`nh_c5` (Trâu Sơn, chương 5 — bản 1.2 \"Ngựa sắt\", docs/11 §2 #17; `chuong.json` → `nhac`): "
             "96 BPM × 32 ô = 80,0 s = 4 ô mở (trống trận + tù và gọi quân) + 7 câu × 4 ô. Xoay quanh Xang (F) trên cùng "
             "ngũ cung C D F G A. Trận đánh giặc ở Vũ Ninh, khí thế mà trang nghiêm: trống đồng đi đều mỗi phách, trống cơm "
             "\"ta-ta\" móc kép chen trước phách (vó ngựa phi), chiêng Mường F3 / C3 phách 1 và 3 ở câu có đà, cồng trầm "
             "mỗi câu, tù và gọi quân, sáo dẫn, đàn bầu đáp và độc tấu trượt (câu 4 nửa nhịp cho người chơi thở), dây gảy "
             "trầm, phách tre ở câu căng; nền gió đồng + rền xa. Trống nén đỉnh mềm để giữ −18 LUFS ở ≤ −1 dBTP. Trùm phụ "
             "(Châu Chấu Chúa) / trùm (Yêu Khói Binh) vẫn `nh_trum`, Miếu/Chợ vẫn `nh_lang`.\n")
    d.append(f"`{ds['nhac_ket']}` (Rồng Tiên — tranh truyện, lời kết): 60 BPM × 18 ô = 72 s đúng 06 §7.2; **bản lặp** (06 xếp "
             "trong 6 bản lặp) nên màn lời kết đọc lâu bao nhiêu cũng không tắt giữa chừng. Đàn bầu độc tấu + sáo (06), dây gảy "
             "trầm ngân, trống đồng khẽ mở mỗi câu, cồng/chuông đồng, nền biển + gió núi rất khẽ; khép về Hò (C). Lớp ui gọi "
             "`AmThanh.play_ending_music()` (trộn chéo 2 s) — sau khi lượt cuối đã hết (`run_ended`) hoặc khi không có "
             "RunController; giữa lượt thì bị bỏ như `play_music`.\n")
    d.append(f"Lớp 2 của `nh_trum` lọc cao {nhac.LOC_CAO_LOP['lop2']:.0f} Hz, nén đỉnh mềm và dồn phách/mõ/trống cơm \"tình\" (1–4 kHz) để vẫn nghe rõ trên loa "
             "điện thoại; `kiem_am.py` bắt buộc bật lớp 2 làm bản to thêm ≥ 2 LU sau lọc thông cao 400 Hz (giả lập loa nhỏ).\n")
    d.append("## Hiệu ứng (WAV 16-bit, 44,1 kHz mono)\n")
    d.append("Nhóm `m1` = 20 hiệu ứng ưu tiên của M1 (08 §1); `m1_them` = cần cho nội dung M1 (Cá Kiếm húc, hồi máu, "
             "Thuồng Luồng, Hóa Rồng, Miếu, kỹ năng theo bậc, Lửa Lan, cận chết); `m1_vat_the` = vật tương tác và địa hình của "
             "thiết kế màn mới (vò sành, vò dầu rái, lưới, cọc đáy, nước nông, bãi triều, sò tai tượng) + nhũ vàng (06 §0). "
             "Giao diện theo Khắc gỗ & Mực: lật thẻ = lật tờ giấy dó (`sfx_the_lat`), chọn = đóng triện son (`sfx_chon_the`). "
             "Cột *Sự kiện* là loại sự kiện mô phỏng (`Events.*`, src/core/events.gd) tự phát âm đó (điều kiện, "
             "biến thể âm lượng/cao độ: `su_kien` trong danh_sach.json). *Ưu tiên* 0–3: hết kênh thì cướp kênh ưu tiên "
             "thấp nhất; ≥ 2 không bị trần 8 tiếng mới mỗi khung.\n")
    d.append("| id | Mô tả | Nhóm | Bus | Tối đa | Cách (ms) | Ưu tiên | Dài (s) | Đỉnh (dBFS) | RMS (dB) | Tụt loa nhỏ (dB) | Sự kiện |")
    d.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for id_, m in ds["hieu_ung"].items():
        r = do.get(id_, {})
        d.append(f"| `{id_}` | {m['mo_ta']} | {m['nhom']} | {m['bus']} | {m['toi_da']} | {m['cach_ms']} | {m['uu_tien']} | "
                 f"{r.get('dai', 0):.2f} | {r.get('dinh_db', 0):.1f} | {r.get('rms_db', 0):.1f} | "
                 f"{r.get('tut_loa_nho_db', 0):.1f} | "
                 f"{', '.join(m.get('su_kien', []))} |")
    d.append("\nNhóm `m2` = sinh sẵn cho Ngư Tinh (M2), chưa dùng ở M1. Trùm phụ (Thuồng Luồng) và trùm chết → "
             "`sfx_trum_chet` (sự kiện `enemy_killed` có `boss = true`); Tinh Anh chết → `sfx_tinh_anh_chet`.\n")
    d.append("### Sự kiện chưa có hằng (đề nghị luồng A) và sự kiện tự suy\n")
    for loai, mo in ds["su_kien_de_nghi"].items():
        d.append(f"- `{loai}` — {mo} *(chờ hằng trong events.gd; luật đã sẵn)*")
    if not ds["su_kien_de_nghi"]:
        d.append("- *(không còn sự kiện chờ hằng — mọi loại luật âm dùng đã có trong events.gd)*")
    for loai, mo in ds["su_kien_tu_suy"].items():
        d.append(f"- `{loai}` — {mo} *(audio.gd tự suy từ `world.telegraphs`)*")
    d.append("\nLuật im lặng (khớp thì không phát, đứng trước luật chung): " + ", ".join(
        f"`{loai}` {json.dumps(khi, ensure_ascii=False)}" for loai, khi in hu.LUAT_IM) + ".\n")
    d.append("### Trộn âm (06 §7.4)\n")
    d.append("- Bus (dB cộng vào thanh âm lượng): " + ", ".join(
        f"`{b}` mặc định {c['mac_dinh']:.0%} {c['tron_db']:+.0f} dB" for b, c in ds["bus"].items()) + ".")
    d.append("- Nhạc nhường (bus Nhac lùi khi tiếng lớn phát): " + ", ".join(
        f"`{i}` {m['nhuong_nhac']['db']:+.0f} dB {m['nhuong_nhac']['giay']:g} s" for i, m in ds["hieu_ung"].items()
        if "nhuong_nhac" in m) + ". Sạch phòng −6 dB trong 2 s; Miếu/Chợ phát `nh_lang` (khi thiếu file thì nhạc chương −6 dB).")
    cc = ds["can_chet"]
    d.append(f"- Cận chết: máu ≤ {cc['vao']:.0%} bật `{cc['id']}` lặp ({cc['db']:+.0f} dB), nhạc {cc['nhac_db']:+.0f} dB; "
             f"tắt khi máu > {cc['ra']:.0%}, chết, hết lượt.")
    d.append("- Nhạc theo phòng: " + ", ".join(f"`{k}` → `{v}`" for k, v in ds["nhac_theo_phong"].items()) +
             f"; còn lại nhạc chương (`chuong.json` → `nhac`, mặc định `{ds['nhac_mac_dinh']}`). Chết: nhạc tắt dần; "
             "hồi sinh: phát lại. Trùm < 30% máu: lớp 2.")
    d.append("- Thẻ theo bậc (`AmThanh.play_card_flip(bac)`): " + "; ".join(
        f"{b}: " + " + ".join(f"`{x[0]}` {x[1]:+.0f} dB" for x in lst) for b, lst in ds["the_theo_bac"].items()) +
             ". Nhận kỹ năng Quý/Thần (sự kiện `skill_taken`): thêm `sfx_ky_nang_quy` / `sfx_ky_nang_than`.")
    d.append("- Mỗi id đổi cao độ ngẫu nhiên ±`cao_do` và không lặp lại gần đúng cao độ lần trước; tối đa 8 tiếng mới "
             "mỗi khung (tiếng ưu tiên ≥ 2 luôn được phát).\n")
    d.append("**Loa nhỏ**: mỗi hiệu ứng đo độ to ngắn hạn (cửa sổ 100 ms, trọng số K) ở dải đầy đủ và sau lọc thông cao "
             "400 Hz bậc 4 (giả lập loa điện thoại); `kiem_am.py` báo lỗi nếu tụt quá 6 dB. Cột *Tụt loa nhỏ* dưới đây.\n")
    d.append("### Ngoại lệ đổi cao độ (06 §7.4 quy định ±5%)\n")
    for id_, m in ds["hieu_ung"].items():
        if "cao_do_ly_do" in m:
            d.append(f"- `{id_}` ±{m['cao_do'] * 100:.0f}% — {m['cao_do_ly_do']}")
    d.append("\nId mới ngoài danh sách 42 của 06 §7.3 (đề nghị thêm vào tài liệu): `sfx_nuoc_lan`, `sfx_nuoc_troi`, "
             "`sfx_rong_trung`, `sfx_mieu`, `sfx_ky_nang_quy`, `sfx_ky_nang_than`, `sfx_can_chet`, `sfx_the_quy`; vật tương tác "
             "(THIET_KE_MAN §3.4): " + ", ".join(f"`{i}`" for i, m in ds["hieu_ung"].items() if m["nhom"] == "m1_vat_the") + ".\n")
    kem = [f"`{i}` + " + " + ".join(f"`{k[0]}` {k[1]:+.0f} dB" for k in m["kem"]) for i, m in ds["hieu_ung"].items() if m.get("kem")]
    if kem:
        d.append("Tiếng kèm (`kem`, phát cùng lúc mỗi lần tiếng chính phát): " + "; ".join(kem) + ".\n")
    d.append(f"Tự suy từ trạng thái World (audio.gd `_process`): lội nước nông mỗi {ds['loi_nuoc']['buoc_px']:g} px → "
             "`player_waded`. Quái húc đâm vật chặn: AI (huc.gd) phát `enemy_action` \"dam\" + `tile` = ô chặn trước mặt "
             "(`coc` → `sfx_coc`, `nuoc_sau` → `sfx_rong_trung`, còn lại → `sfx_dam_da`). Tiếng kèm phát ở bus của tiếng "
             "chính; `play_card_flip` phát mọi lớp ở bus GiaoDien. Đòn làm vỡ vò (`prop_hit` hp 0) im — chỉ tiếng vỡ.\n")
    d.append("Còn lại theo 06 §7.3 (làm ở mốc sau): `sfx_no_ban`, `sfx_riu_xoay`, `sfx_long_chau`, `sfx_khien_chan`, "
             "`sfx_tho_dat`, `sfx_ong`, `sfx_ma_troi`, `sfx_sat_nung_nhat`, "
             "`sfx_sat_nung_trung`, `sfx_pha_giap`, `sfx_nuoc_dang`, `sfx_duoi_rung`, `sfx_ui_khac`, "
             "`sfx_ui_thieu`, `sfx_ui_thuong`.\n")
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
