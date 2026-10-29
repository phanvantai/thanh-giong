#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kiểm màu đạn địch dành riêng — bảng Khắc gỗ & Mực HD (docs/06 §0, §2; HUONG.md §4, §6.1), khoảng cách CIEDE2000.

Luật:
  1. LÕI (DAN_A, DAN_B) so với MỌI màu của: bảng `kg_mau.BANG`, mọi pixel (alpha ≥ 128) của asset sàn đấu trong assets
     (nhân vật, quái, trùm, đạn ta, hiệu ứng fx/, vật phẩm, hộ vệ, tile, nền phòng, vật thể... — mọi thư mục trừ KHONG_QUET_LOI,
     mọi file trừ KHONG_QUET_LOI_FILE), viền + khe shader Tinh Anh (SON, TRANG), và các màu đó sau shader Ác Mộng → mỗi khoảng
     cách ≥ 20; hai lõi cách nhau ≥ 20.
  2. TÁCH NỀN (HUONG §6.1 — đĩa 3 vòng): mỗi màu nền sàn đấu (`kg_mau.NEN_SAN_DAU` + mọi pixel của tiles/ và nen_phong/), cả sau
     Ác Mộng, phải tách khỏi đạn bằng VÀNH MỰC hoặc QUẦNG ĐIỆP: max(ΔE(MUC, nền), ΔE(DAN_VIEN, nền)) ≥ 20.
     (Bản pixel cũ đòi riêng viền sáng ≥ 20 với mọi nền — với giấy dó HD thì giấy gần quầng điệp, vành mực 3 px lo phần đó.)
  3. Màu dành riêng (DAN_A, DAN_B, DAN_VIEN) không xuất hiện trong bất kỳ asset nào ngoài tờ đạn địch.
Quét vector hoá (np.unique trên pixel) — ảnh HD có hàng trăm nghìn màu.

Khoảng cách MẶC ĐỊNH = ΔE00 THUẦN, đúng 06 §2 hiện hành. Cờ `--san-de76` bật luật nới D đề xuất (max(ΔE00, 0,3 × ΔE76), chưa ghi
vào 06 §2 — giữ tới khi trưởng nhóm chốt); khi bật, báo cáo liệt kê chỗ chỉ đạt nhờ sàn (`chi_dat_nho_san`).

Chạy:  python3 tools/kiem_mau.py              (in bảng, mã thoát 0 = đạt, 1 = trượt)
       python3 tools/kiem_mau.py --json       (in kết quả JSON một dòng cho tests/test_hinh*.gd)
       python3 tools/kiem_mau.py --chi-bang   (bỏ quét asset, chỉ kiểm bảng màu)
       python3 tools/kiem_mau.py --ac-mong    (in thông số Ác Mộng theo chương đọc từ chuong.json — mọi luật kiểm sau Ác Mộng dùng từng bộ)
       python3 tools/kiem_mau.py --san-de76   (luật NỚI đề xuất: max(ΔE00, 0,3 × ΔE76) — chưa chốt; mặc định là ΔE00 thuần)
       (--de00-thuan: cờ cũ, nay là mặc định — vẫn nhận)
       python3 tools/kiem_mau.py --tep a.png b.png  luật 1 (+ luật 2 nếu ảnh nằm dưới tiles/ hoặc nen_phong/) cho từng ảnh, in JSON
               {ảnh: {dat, a, b, a_am, b_am, tach, px_truot}} — kg_import.py dùng để chọn kiểu nén VRAM theo bản đã giải.
       python3 tools/kiem_mau.py --goc=<thư mục>   quét thư mục khác thay assets — dùng cho bản ĐÃ GIẢI của texture nén
               VRAM (tools/sinh_hinh/giai_vram.gd ctex <thư mục>; review chéo M2: ETC2 của nền kéo lõi A từ 26,6 xuống 14,8 mà quét PNG gốc
               vẫn ĐẠT). tests/test_hinh_kg.gd::test_kiem_mau_vram chạy cả hai bước. Cùng luật 1–3, cùng ngưỡng.
Cần Python 3 + Pillow + numpy.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(DIR, "sinh_hinh"))

import kg_mau  # noqa: E402

DIR_ASSETS = os.path.join(os.path.dirname(DIR), "assets")
NGUONG = 20.0

# Shader Ác Mộng (06 §2): giảm bão hoà rồi nhân màu. ac_mong.gdshader phải dùng đúng công thức này. Hằng dưới đây là MẶC ĐỊNH
# (06 §2: 30%, #6E7FB0 — = AcMong.GIAM_MAC_DINH / NHAN_MAC_DINH khi chuong.json thiếu khóa). Từ 28/10 (duyệt mỹ thuật chương 2 mục 1)
# mỗi chương có thông số riêng ở assets/data/chuong.json › chuong[i].ac_mong → luật 1–2 kiểm màu sau Ác Mộng của TỪNG bộ thông số
# (ac_mong_theo_chuong), lấy khoảng cách nhỏ nhất. `--ac-mong` in các bộ đã dùng (tests/test_ac_mong.gd so với data).
AC_MONG_GIAM_BAO_HOA = 0.30
AC_MONG_NHAN = "#6E7FB0"
FILE_CHUONG = os.path.join(os.path.dirname(DIR), "assets", "data", "chuong.json")
VIEN_TINH_ANH = kg_mau.SON    # tinh_anh.gdshader: viền son
KHE_TINH_ANH = kg_mau.TRANG   # tinh_anh.gdshader: khe trắng điệp giữa hình và viền son

# Thư mục KHÔNG bao giờ vẽ trên sàn đấu dưới đạn (vẫn bị luật 3 quét). Đạn địch nằm trong dan/ nhưng loại theo tên file.
KHONG_QUET_LOI = ("ui", "ui_hd", "tranh", "store", "thu_tich", "am", "phong", "bieu_tuong_app")   # bieu_tuong_app: icon launcher, ngoài game (29/10)
# File lẻ trong thư mục sàn đấu nhưng chỉ hiện trên giao diện (vẫn bị luật 3 quét). Đường dẫn tương đối assets.
KHONG_QUET_LOI_FILE: tuple[str, ...] = ()
DAN_DICH = ("dan_dich_a.png", "dan_dich_b.png", "la_cay.png", "bao_tu.png", "lua_cao.png")
THU_MUC_NEN = ("tiles", "nen_phong")


def hex_rgb(h: str) -> tuple[int, int, int]:
    return kg_mau.hex_rgb(h)


def thu_muc_con() -> tuple[str, ...]:
    if not os.path.isdir(DIR_ASSETS):
        return ()
    return tuple(sorted(d for d in os.listdir(DIR_ASSETS)
                        if os.path.isdir(os.path.join(DIR_ASSETS, d)) and not d.startswith(".")))


def thu_muc_loi() -> tuple[str, ...]:
    return tuple(d for d in thu_muc_con() if d not in KHONG_QUET_LOI)


# ---------------------------------------------------------------------------
# sRGB → Lab (D65) và CIEDE2000 (Sharma, Wu, Dalal 2005), vector hoá
# ---------------------------------------------------------------------------
def srgb_lab(rgb) -> np.ndarray:
    c = np.asarray(rgb, dtype=np.float64) / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array([[0.4124564, 0.3575761, 0.1804375],
                  [0.2126729, 0.7151522, 0.0721750],
                  [0.0193339, 0.1191920, 0.9503041]])
    xyz = c @ m.T
    xyz = xyz / np.array([0.95047, 1.0, 1.08883])
    e = 216 / 24389
    k = 24389 / 27
    f = np.where(xyz > e, np.cbrt(xyz), (k * xyz + 16) / 116)
    L = 116 * f[..., 1] - 16
    a = 500 * (f[..., 0] - f[..., 1])
    b = 200 * (f[..., 1] - f[..., 2])
    return np.stack([L, a, b], axis=-1)


def de2000(lab1: np.ndarray, lab2: np.ndarray) -> np.ndarray:
    L1, a1, b1 = lab1[..., 0], lab1[..., 1], lab1[..., 2]
    L2, a2, b2 = lab2[..., 0], lab2[..., 1], lab2[..., 2]
    C1 = np.hypot(a1, b1)
    C2 = np.hypot(a2, b2)
    Cb = (C1 + C2) / 2
    G = 0.5 * (1 - np.sqrt(Cb ** 7 / (Cb ** 7 + 25.0 ** 7)))
    a1p, a2p = (1 + G) * a1, (1 + G) * a2
    C1p, C2p = np.hypot(a1p, b1), np.hypot(a2p, b2)
    h1p = np.degrees(np.arctan2(b1, a1p)) % 360
    h2p = np.degrees(np.arctan2(b2, a2p)) % 360
    dLp = L2 - L1
    dCp = C2p - C1p
    dh = h2p - h1p
    dh = np.where(C1p * C2p == 0, 0, np.where(dh > 180, dh - 360, np.where(dh < -180, dh + 360, dh)))
    dHp = 2 * np.sqrt(C1p * C2p) * np.sin(np.radians(dh / 2))
    Lbp = (L1 + L2) / 2
    Cbp = (C1p + C2p) / 2
    hs = h1p + h2p
    hbp = np.where(C1p * C2p == 0, hs,
                   np.where(np.abs(h1p - h2p) <= 180, hs / 2,
                            np.where(hs < 360, (hs + 360) / 2, (hs - 360) / 2)))
    T = (1 - 0.17 * np.cos(np.radians(hbp - 30)) + 0.24 * np.cos(np.radians(2 * hbp))
         + 0.32 * np.cos(np.radians(3 * hbp + 6)) - 0.20 * np.cos(np.radians(4 * hbp - 63)))
    dth = 30 * np.exp(-(((hbp - 275) / 25) ** 2))
    Rc = 2 * np.sqrt(Cbp ** 7 / (Cbp ** 7 + 25.0 ** 7))
    Sl = 1 + 0.015 * (Lbp - 50) ** 2 / np.sqrt(20 + (Lbp - 50) ** 2)
    Sc = 1 + 0.045 * Cbp
    Sh = 1 + 0.015 * Cbp * T
    Rt = -np.sin(np.radians(2 * dth)) * Rc
    return np.sqrt((dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh))


# CIEDE2000 chỉ chuẩn cho chênh lệch nhỏ–vừa; với cặp gần ĐỐI SẮC mà một màu gần trục xám (vd. lõi hồng #FF3C8E với xám ngả chàm
# #738582 do mép chàm pha giấy) nó cho số nhỏ giả (18,7, trong khi xám trung tính #808080 là 28,6 và ΔE76 = 84). Khoảng cách dùng
# để kiểm = max(ΔE00, SAN_DE76 × ΔE76): sàn 0,3 không đổi số nào của bảng HUONG §4 (hồng–son 26,9, chanh–nghệ nhạt 23,5,
# chanh–nhũ sáng 21,3 giữ nguyên) mà chỉ chặn chỗ công thức gãy. `de_goc` = ΔE00 thuần. Mặc định TẮT (06 §2: ΔE00 thuần);
# `--san-de76` bật để so — trưởng nhóm chốt thì đổi tài liệu, không đổi mặc định ngầm.
SAN_DE76 = 0.3 if "--san-de76" in sys.argv else 0.0


def de_goc(c1, c2) -> float:
    return float(de2000(srgb_lab(np.array(c1)), srgb_lab(np.array(c2))))


def de(c1, c2) -> float:
    l1, l2 = srgb_lab(np.array(c1)), srgb_lab(np.array(c2))
    return float(max(de2000(l1, l2), SAN_DE76 * np.linalg.norm(l1 - l2)))


def de00_nhieu(goc, mau: np.ndarray) -> np.ndarray:
    """ΔE00 thuần (06 §2 nguyên văn) từ một màu tới mảng màu (N, 3)."""
    if len(mau) == 0:
        return np.zeros(0)
    return de2000(srgb_lab(np.array(goc, np.float64))[None, :], srgb_lab(mau))


def de_nhieu(goc, mau: np.ndarray) -> np.ndarray:
    """Khoảng cách kiểm (ΔE00 có sàn ΔE76, xem SAN_DE76) từ một màu tới mảng màu (N, 3)."""
    if len(mau) == 0:
        return np.zeros(0)
    lg = srgb_lab(np.array(goc, np.float64))[None, :]
    lm = srgb_lab(mau)
    return np.maximum(de2000(lg, lm), SAN_DE76 * np.linalg.norm(lm - lg, axis=-1))


def ac_mong_theo_chuong() -> dict[int, tuple[float, str]]:
    """{chương: (giam_bao_hoa, nhan)} từ chuong.json (thiếu khóa → mặc định 06 §2, như AcMong.thong_so). Không đọc được → {1: mặc định}."""
    try:
        with open(FILE_CHUONG, encoding="utf-8") as f:
            ds = json.load(f).get("chuong", [])
    except (OSError, ValueError):
        ds = []
    out: dict[int, tuple[float, str]] = {}
    for c in ds:
        am = c.get("ac_mong") if isinstance(c.get("ac_mong"), dict) else {}
        out[int(c.get("id", len(out) + 1))] = (float(am.get("giam_bao_hoa", AC_MONG_GIAM_BAO_HOA)), str(am.get("nhan", AC_MONG_NHAN)).upper())
    return out or {1: (AC_MONG_GIAM_BAO_HOA, AC_MONG_NHAN)}


def _bo_ac_mong() -> list[tuple[float, str]]:
    """Các bộ thông số Ác Mộng KHÁC NHAU cần kiểm (mọi chương + mặc định), thứ tự cố định."""
    bo = sorted(set(ac_mong_theo_chuong().values()) | {(AC_MONG_GIAM_BAO_HOA, AC_MONG_NHAN)})
    return bo


def ac_mong_nhieu(rgb: np.ndarray, giam: float | None = None, nhan: str | None = None) -> np.ndarray:
    """Shader ac_mong.gdshader trên CPU (mảng (N, 3) uint8 → uint8) với một bộ thông số (mặc định 06 §2)."""
    giam = AC_MONG_GIAM_BAO_HOA if giam is None else giam
    nhan = AC_MONG_NHAN if nhan is None else nhan
    c = np.asarray(rgb, dtype=np.float64) / 255.0
    y = c @ np.array([0.2126, 0.7152, 0.0722])
    c = c * (1 - giam) + y[..., None] * giam
    c = c * (np.array(hex_rgb(nhan)) / 255.0)
    return np.clip(np.round(c * 255), 0, 255).astype(np.uint8)


def chuong_cua_tep(p: str) -> int | None:
    """Chương duy nhất mà ảnh này được vẽ dưới shader Ác Mộng: nền phòng riêng chương `nen_phong/c<N>_*` (c0_huong_dan = lượt hướng dẫn
    chương 1) → N; mọi ảnh khác (quái, vật thể, phòng dùng chung chung_*) → None (mọi chương)."""
    import re
    m = re.search(r"nen_phong[\\/]c(\d)_", p)
    if not m:
        return None
    return max(1, int(m.group(1)))


def ac_mong_moi_chuong(rgb: np.ndarray, chuong: int | None = None) -> tuple[np.ndarray, np.ndarray]:
    """Màu sau Ác Mộng của MỌI bộ thông số chương nối nhau → (màu (M·N, 3), chỉ số màu gốc (M·N,)): luật kiểm trên đây = kiểm từng chương.
    `chuong` = chỉ bộ của chương đó (ảnh chỉ hiện ở một chương, xem chuong_cua_tep)."""
    rgb = np.asarray(rgb)
    bo = _bo_ac_mong()
    if chuong is not None:
        bo = [ac_mong_theo_chuong().get(chuong, (AC_MONG_GIAM_BAO_HOA, AC_MONG_NHAN))]
    if len(rgb) == 0:
        return np.zeros((0, 3), np.uint8), np.zeros(0, int)
    return (np.concatenate([ac_mong_nhieu(rgb, g, n) for g, n in bo]), np.tile(np.arange(len(rgb)), len(bo)))


def ac_mong(rgb) -> tuple[int, int, int]:
    return tuple(int(v) for v in ac_mong_nhieu(np.array([rgb]))[0])  # type: ignore[return-value]


# ---------------------------------------------------------------------------
# Quét asset
# ---------------------------------------------------------------------------
LOI_DOC: list[str] = []   # PNG không đọc được (hỏng) → KHÔNG ĐẠT


def _doc_png(p: str):
    """Đọc PNG; luồng khác đang ghi dở thì thử lại vài lần (nhiều agent sinh hình song song)."""
    import time
    from PIL import Image
    for lan in range(4):
        try:
            return np.asarray(Image.open(p).convert("RGBA"))
        except (OSError, ValueError):
            time.sleep(0.4 * (lan + 1))
    return None


def mau_trong_thu_muc(thu_muc: tuple[str, ...], bo_qua: tuple[str, ...] = ()) -> tuple[np.ndarray, list[str]]:
    """Mọi màu đặc (alpha ≥ 128) trong PNG của các thư mục → (mảng màu duy nhất (N, 3), tên file đầu tiên chứa từng màu).
    Thư mục "" = chỉ các PNG nằm ngay gốc assets (không đệ quy)."""
    from PIL import Image
    tat_ca: list[np.ndarray] = []
    ten_file: list[str] = []
    for tm in thu_muc:
        if tm.endswith(".png"):   # một file (tương đối assets)
            a = _doc_png(os.path.join(DIR_ASSETS, tm)) if os.path.exists(os.path.join(DIR_ASSETS, tm)) else None
            if a is not None:
                px = a[a[:, :, 3] >= 128][:, :3].astype(np.uint32)
                if len(px):
                    tat_ca.append(np.unique(px[:, 0] << 16 | px[:, 1] << 8 | px[:, 2]))
                    ten_file.append(tm)
            continue
        goc = os.path.join(DIR_ASSETS, tm)
        if not os.path.isdir(goc):
            continue
        cay = [(goc, [], sorted(os.listdir(goc)))] if tm == "" else sorted(os.walk(goc))
        for dp, _, fs in cay:
            for f in sorted(fs):
                p = os.path.join(dp, f)
                if not f.endswith(".png") or f in bo_qua or os.path.relpath(p, DIR_ASSETS) in bo_qua:
                    continue
                a = _doc_png(p)
                if a is None:
                    LOI_DOC.append(os.path.relpath(p, DIR_ASSETS))
                    continue
                px = a[a[:, :, 3] >= 128][:, :3].astype(np.uint32)
                if len(px) == 0:
                    continue
                tat_ca.append(np.unique(px[:, 0] << 16 | px[:, 1] << 8 | px[:, 2]))
                ten_file.append(os.path.relpath(p, DIR_ASSETS))
    if not tat_ca:
        return np.zeros((0, 3), np.uint8), []
    goi = np.concatenate(tat_ca)
    nguon = np.concatenate([np.full(len(t), i) for i, t in enumerate(tat_ca)])
    u, idx = np.unique(goi, return_index=True)
    rgb = np.stack([(u >> 16) & 255, (u >> 8) & 255, u & 255], axis=-1).astype(np.uint8)
    return rgb, [ten_file[nguon[i]] for i in idx]


def kiem_tep(p: str, nen: bool | None = None) -> dict:
    """Luật 1 (lõi A/B, cả sau Ác Mộng) cho MỘT ảnh (+ luật 2 tách nền nếu `nen`; None = theo thư mục tiles/ nen_phong/ trong đường dẫn).
    → {dat, a, b, a_am, b_am, tach?, px_truot}: ΔE nhỏ nhất và số điểm ảnh (alpha ≥ 128) < NGUONG. Dùng cho bản đã giải VRAM (kg_import)."""
    a = _doc_png(p)
    if a is None:
        return {"dat": False, "loi": "không đọc được"}
    if nen is None:
        nen = any(f"{os.sep}{t}{os.sep}" in os.sep + os.path.normpath(p) for t in THU_MUC_NEN)
    px = a[a[:, :, 3] >= 128][:, :3].astype(np.uint32)
    if len(px) == 0:
        return {"dat": True, "px_truot": 0}
    goi, dem = np.unique(px[:, 0] << 16 | px[:, 1] << 8 | px[:, 2], return_counts=True)
    u = np.stack([(goi >> 16) & 255, (goi >> 8) & 255, goi & 255], axis=-1).astype(np.uint8)
    u_am, i_am = ac_mong_moi_chuong(u, chuong_cua_tep(p))
    kq: dict = {"dat": True, "px_truot": 0}
    xau = np.zeros(len(u), bool)
    for ten, goc in (("a", kg_mau.DAN_A), ("b", kg_mau.DAN_B)):
        for hau, m, idx in (("", u, np.arange(len(u))), ("_am", u_am, i_am)):
            d = de_nhieu(hex_rgb(goc), m)
            kq[ten + hau] = round(float(d.min()), 1)
            np.logical_or.at(xau, idx, d < NGUONG)
    if nen:
        t = np.maximum(de_nhieu(hex_rgb(kg_mau.MUC), u), de_nhieu(hex_rgb(kg_mau.DAN_VIEN), u))
        t_am = np.maximum(de_nhieu(hex_rgb(kg_mau.MUC), u_am), de_nhieu(hex_rgb(kg_mau.DAN_VIEN), u_am))
        kq["tach"] = round(float(min(t.min(), t_am.min())), 1)
        xau |= t < NGUONG
        np.logical_or.at(xau, i_am, t_am < NGUONG)
    kq["px_truot"] = int(dem[xau].sum())
    kq["dat"] = kq["px_truot"] == 0
    return kq


def _mau_te_nhat(mau_tat_ca: np.ndarray, idx: np.ndarray, d: np.ndarray, n: int) -> np.ndarray:
    """Với mỗi màu gốc (n màu), chọn màu sau Ác Mộng có khoảng cách `d` nhỏ nhất qua các bộ thông số chương."""
    out = np.zeros((n, 3), np.uint8)
    if n == 0:
        return out
    tot = np.full(n, np.inf)
    for k in np.argsort(-d, kind="stable"):    # duyệt từ xa tới gần: cái gần nhất ghi sau cùng
        i = idx[k]
        if d[k] <= tot[i]:
            tot[i] = d[k]
            out[i] = mau_tat_ca[k]
    return out


def _hex(c) -> str:
    return "#%02X%02X%02X" % tuple(int(v) for v in c)


def kiem(quet_asset: bool = True) -> dict:
    A, B, V, MUC = (hex_rgb(kg_mau.DAN_A), hex_rgb(kg_mau.DAN_B), hex_rgb(kg_mau.DAN_VIEN), hex_rgb(kg_mau.MUC))
    rieng = {A, B, V}
    bang = [(f"bảng:{k}", hex_rgb(v)) for k, v, _ in kg_mau.BANG] + [("tinh_anh", hex_rgb(VIEN_TINH_ANH)),
                                                                    ("tinh_anh_khe", hex_rgb(KHE_TINH_ANH))]
    loi_mau = np.array([c for _, c in bang], np.uint8)
    loi_ten = [n for n, _ in bang]
    nen = [(f"nền:{k}", hex_rgb(kg_mau.bang_dict()[k])) for k in kg_mau.NEN_SAN_DAU]
    nen_mau = np.array([c for _, c in nen], np.uint8)
    nen_ten = [n for n, _ in nen]
    vi_pham_rieng: list[str] = []
    if quet_asset:
        loi_tm = thu_muc_loi()
        m, t = mau_trong_thu_muc(loi_tm, bo_qua=DAN_DICH + KHONG_QUET_LOI_FILE)
        loi_mau = np.concatenate([loi_mau, m])
        loi_ten += t
        for c, f in zip(m.tolist(), t):
            if tuple(c) in rieng:
                vi_pham_rieng.append(f"{f} dùng màu dành riêng {_hex(c)}")
        m, t = mau_trong_thu_muc(THU_MUC_NEN)
        nen_mau = np.concatenate([nen_mau, m])
        nen_ten += t
        con_lai = tuple(d for d in thu_muc_con() if d not in loi_tm) + ("",) + KHONG_QUET_LOI_FILE
        m, t = mau_trong_thu_muc(con_lai)
        for c, f in zip(m.tolist(), t):
            if tuple(c) in rieng:
                vi_pham_rieng.append(f"{f} dùng màu dành riêng {_hex(c)}")

    ket_qua: dict = {"nguong": NGUONG, "san_de76": SAN_DE76, "muc": [], "dat": True, "chi_dat_nho_san": []}
    loi_am_tat_ca, i_am = ac_mong_moi_chuong(loi_mau)
    for ten, goc in (("dan_a_loi", A), ("dan_b_loi", B)):
        d = de_nhieu(goc, loi_mau)
        # khoảng cách sau Ác Mộng của mỗi màu gốc = nhỏ nhất qua mọi bộ thông số chương; loi_am = màu sau Ác Mộng tệ nhất (để báo cáo)
        d_tat_ca = de_nhieu(goc, loi_am_tat_ca)
        d_am = np.full(len(loi_mau), np.inf)
        np.minimum.at(d_am, i_am, d_tat_ca)
        loi_am = _mau_te_nhat(loi_am_tat_ca, i_am, d_tat_ca, len(loi_mau))
        thu = np.argsort(d)
        dat = bool(d.min() >= NGUONG and d_am.min() >= NGUONG)
        truot = [[round(float(d[i]), 1), loi_ten[i], _hex(loi_mau[i])] for i in thu if d[i] < NGUONG][:10]
        d00 = de00_nhieu(goc, loi_mau)
        d00_am = de00_nhieu(goc, loi_am)
        for dd, dd00, hau in ((d, d00, ""), (d_am, d00_am, " (Ác Mộng)")):
            for i in np.argsort(dd00):
                if dd00[i] >= NGUONG:
                    break
                if dd[i] >= NGUONG:
                    ket_qua["chi_dat_nho_san"].append([ten, round(float(dd00[i]), 1), round(float(dd[i]), 1), loi_ten[i] + hau, _hex(loi_mau[i])])
        ia = int(np.argmin(d_am))
        truot += [[round(float(d_am[i]), 1), loi_ten[i] + " (Ác Mộng)", _hex(loi_mau[i])] for i in np.argsort(d_am) if d_am[i] < NGUONG][:10]
        i00 = int(np.argmin(d00))
        ket_qua["muc"].append({"ten": ten, "dat": dat,
                               "gan_nhat": [[round(float(d[i]), 1), loi_ten[i], _hex(loi_mau[i])] for i in thu[:3]],
                               "de00_thuan_min": [round(float(d00[i00]), 1), loi_ten[i00], _hex(loi_mau[i00])],
                               "sau_ac_mong_min": [round(float(d_am[ia]), 1), loi_ten[ia]], "truot": truot})
        ket_qua["dat"] &= dat
    d_ab = de(A, B)
    ket_qua["loi_a_loi_b"] = round(d_ab, 1)
    ket_qua["dat"] &= d_ab >= NGUONG
    # Luật 2: tách nền bằng vành mực hoặc quầng điệp (cả sau Ác Mộng)
    tach = np.maximum(de_nhieu(MUC, nen_mau), de_nhieu(V, nen_mau))
    nen_am_tat_ca, j_am = ac_mong_moi_chuong(nen_mau)
    t_tat_ca = np.maximum(de_nhieu(MUC, nen_am_tat_ca), de_nhieu(V, nen_am_tat_ca))
    tach_am = np.full(len(nen_mau), np.inf)
    np.minimum.at(tach_am, j_am, t_tat_ca)
    nen_am = _mau_te_nhat(nen_am_tat_ca, j_am, t_tat_ca, len(nen_mau))
    i0, i1 = int(np.argmin(tach)), int(np.argmin(tach_am))
    tach00 = np.maximum(de00_nhieu(MUC, nen_mau), de00_nhieu(V, nen_mau))
    tach00_am = np.maximum(de00_nhieu(MUC, nen_am), de00_nhieu(V, nen_am))
    for dd, dd00, hau in ((tach, tach00, ""), (tach_am, tach00_am, " (Ác Mộng)")):
        for i in np.argsort(dd00):
            if dd00[i] >= NGUONG:
                break
            if dd[i] >= NGUONG:
                ket_qua["chi_dat_nho_san"].append(["tach_nen", round(float(dd00[i]), 1), round(float(dd[i]), 1), nen_ten[i] + hau, _hex(nen_mau[i])])
    j00 = int(np.argmin(tach00))
    dat2 = bool(tach.min() >= NGUONG and tach_am.min() >= NGUONG)
    dv = de_nhieu(V, nen_mau)
    thu = np.argsort(dv)
    ket_qua["muc"].append({"ten": "tach_nen", "dat": dat2,
                           "gan_nhat": [[round(float(dv[i]), 1), nen_ten[i], _hex(nen_mau[i])] for i in thu[:3]],
                           "tach_min": [round(float(tach[i0]), 1), nen_ten[i0]],
                           "de00_thuan_min": [round(float(tach00[j00]), 1), nen_ten[j00], _hex(nen_mau[j00])],
                           "sau_ac_mong_min": [round(float(tach_am[i1]), 1), nen_ten[i1]],
                           "truot": [[round(float(tach[i]), 1), nen_ten[i], _hex(nen_mau[i])] for i in np.argsort(tach) if tach[i] < NGUONG][:10]})
    ket_qua["dat"] &= dat2
    ta = hex_rgb(VIEN_TINH_ANH)
    ket_qua["tinh_anh"] = {"cach_loi_a": round(de(ta, A), 1), "cach_loi_b": round(de(ta, B), 1)}
    ket_qua["vi_pham_mau_rieng"] = vi_pham_rieng
    if vi_pham_rieng:
        ket_qua["dat"] = False
    ket_qua["loi_doc"] = sorted(set(LOI_DOC))
    if LOI_DOC:
        ket_qua["dat"] = False
    ket_qua["so_mau_quet"] = {"loi": int(len(loi_mau)), "nen": int(len(nen_mau))}
    ket_qua["ac_mong_theo_chuong"] = {str(k): {"giam_bao_hoa": g, "nhan": n} for k, (g, n) in sorted(ac_mong_theo_chuong().items())}
    ket_qua["thu_muc_loi"] = list(thu_muc_loi()) if quet_asset else []
    ket_qua["dat"] = bool(ket_qua["dat"])
    return ket_qua


def _png_moi_ghi(giay: float) -> list[str]:
    """PNG dưới DIR_ASSETS có mtime trong `giay` giây gần nhất (luồng khác đang sinh hình)."""
    import time
    gio = time.time()
    moi = []
    for dp, _, fs in os.walk(DIR_ASSETS):
        for f in fs:
            if f.endswith(".png"):
                p = os.path.join(dp, f)
                try:
                    if gio - os.path.getmtime(p) < giay:
                        moi.append(os.path.relpath(p, DIR_ASSETS))
                except OSError:
                    moi.append(os.path.relpath(p, DIR_ASSETS))
    return moi


def kiem_on_dinh(quet_asset: bool = True, lan_toi_da: int = 4) -> dict:
    """kiem() nhưng KHÔNG ĐẠT mà có PNG vừa ghi (< 15 s; review chéo M2: test_kiem_mau_hd chập chờn khi D2/G sinh hình song song —
    đọc phải ảnh ghi dở / nửa bộ) hoặc PNG không đọc được thì chờ rồi quét lại, tối đa `lan_toi_da` lần. Kết quả ghi `lan_quet` và
    `png_dang_ghi` (lần cuối) để biết lỗi do tệp đang ghi hay lỗi thật."""
    import time
    kq: dict = {}
    for lan in range(1, lan_toi_da + 1):
        LOI_DOC.clear()
        kq = kiem(quet_asset)
        kq["lan_quet"] = lan
        if kq["dat"] or not quet_asset:
            return kq
        moi = _png_moi_ghi(15.0)
        kq["png_dang_ghi"] = moi[:20]
        if not moi and not kq["loi_doc"]:
            return kq     # trượt thật: không tệp nào đang ghi
        time.sleep(4.0 * lan)
    return kq


def main() -> int:
    global DIR_ASSETS
    for a in sys.argv[1:]:
        if a.startswith("--goc="):
            DIR_ASSETS = os.path.abspath(a.split("=", 1)[1])
            if not os.path.isdir(DIR_ASSETS):
                print(f"kiem_mau: không có thư mục {DIR_ASSETS}", file=sys.stderr)
                return 2
    if "--ac-mong" in sys.argv:
        print(json.dumps({str(k): {"giam_bao_hoa": g, "nhan": n} for k, (g, n) in sorted(ac_mong_theo_chuong().items())}))
        return 0
    if "--tep" in sys.argv:
        ds = [a for a in sys.argv[sys.argv.index("--tep") + 1:] if not a.startswith("--")]
        kq_tep = {p: kiem_tep(p) for p in ds}
        print(json.dumps(kq_tep, ensure_ascii=False))
        return 0 if all(v["dat"] for v in kq_tep.values()) else 1
    quet = "--chi-bang" not in sys.argv
    kq = kiem_on_dinh(quet)
    if "--json" in sys.argv:
        print(json.dumps(kq, ensure_ascii=False))
        return 0 if kq["dat"] else 1
    luat = "ΔE00 thuần (06 §2)" if SAN_DE76 == 0 else f"max(ΔE00, {SAN_DE76} × ΔE76) — đề xuất, chưa chốt"
    print(f"KIỂM MÀU ĐẠN — Khắc gỗ & Mực HD ({luat}, ngưỡng {NGUONG}) — quét asset: {'có' if quet else 'không'}"
          f" ({kq['so_mau_quet']['loi']} màu cho lõi, {kq['so_mau_quet']['nen']} màu nền)")
    for m in kq["muc"]:
        gan = " · ".join(f"{n} {d}" for d, n, _ in m["gan_nhat"])
        them = f" | tách nền ≥ {m['tach_min'][0]} ({m['tach_min'][1]})" if "tach_min" in m else ""
        print(f"  {'✓' if m['dat'] else '✗'} {m['ten']:10s} gần nhất: {gan}{them} | sau Ác Mộng ≥ {m['sau_ac_mong_min'][0]}"
              f" ({m['sau_ac_mong_min'][1]}) | ΔE00 thuần min {m['de00_thuan_min'][0]} ({m['de00_thuan_min'][1]} {m['de00_thuan_min'][2]})")
        for d, n, h in m["truot"]:
            print(f"      TRƯỢT: {n} {h} = {d}")
    print(f"  {'✓' if kq['loi_a_loi_b'] >= NGUONG else '✗'} lõi A – lõi B = {kq['loi_a_loi_b']}")
    print(f"  · viền Tinh Anh (son) cách lõi A {kq['tinh_anh']['cach_loi_a']}, lõi B {kq['tinh_anh']['cach_loi_b']}")
    if kq["chi_dat_nho_san"]:
        print(f"  ! {len(kq['chi_dat_nho_san'])} cặp CHỈ ĐẠT NHỜ SÀN ΔE76 (trượt với ΔE00 thuần — luật mặc định):")
        for ten, d00, d, n, h in kq["chi_dat_nho_san"][:12]:
            print(f"      {ten}: {n} {h} ΔE00 {d00} → {d}")
    for v in kq["vi_pham_mau_rieng"]:
        print(f"  ✗ {v}")
    for v in kq["loi_doc"]:
        print(f"  ✗ không đọc được PNG {v}")
    print("ĐẠT" if kq["dat"] else "KHÔNG ĐẠT")
    return 0 if kq["dat"] else 1


if __name__ == "__main__":
    sys.exit(main())
