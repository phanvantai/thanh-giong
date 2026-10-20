#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hàm dùng chung cho mọi script sinh hình (docs/06, 07 §2).

Quy ước:
- Ảnh là mảng numpy (cao, rộng, 4) kiểu uint8, RGBA. Pixel art: alpha chỉ 0 hoặc 255
  (trừ bóng đổ và hiệu ứng trong suốt).
- Toạ độ (x, y) với gốc trên-trái; x sang phải, y xuống dưới.
- Mọi đầu ra vào godot/assets/<đường dẫn> (tên theo 06 §3); tờ tổng hợp vào tools/out/.
- Thông tin khung (kích thước, số khung, hoạt cảnh, điểm neo) ghi vào
  godot/assets/khung_hinh.json để luồng hiển thị đọc, không phải đoán.
- Tất định: mọi ngẫu nhiên dùng rng(seed) — chạy lại ra đúng file cũ.
"""
from __future__ import annotations

import json
import math
import os
from typing import Iterable, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from bang_mau import M, VIEN

DIR_SINH_HINH = os.path.dirname(os.path.abspath(__file__))
DIR_TOOLS = os.path.dirname(DIR_SINH_HINH)
DIR_GAME = os.path.dirname(DIR_TOOLS)
DIR_ASSETS = os.path.join(DIR_GAME, "godot", "assets")
DIR_OUT = os.path.join(DIR_TOOLS, "out")
FILE_KHUNG = os.path.join(DIR_ASSETS, "khung_hinh.json")

Mau = tuple[int, int, int, int]
TRONG: Mau = (0, 0, 0, 0)


# ---------------------------------------------------------------------------
# Tạo, đặt điểm, ghép
# ---------------------------------------------------------------------------
def moi(w: int, h: int, mau: Mau = TRONG) -> np.ndarray:
    a = np.zeros((h, w, 4), dtype=np.uint8)
    if mau != TRONG:
        a[:, :] = mau
    return a


def dat(a: np.ndarray, x: int, y: int, mau: Mau) -> None:
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
        a[y, x] = mau


def lay(a: np.ndarray, x: int, y: int) -> Mau:
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
        return tuple(int(v) for v in a[y, x])  # type: ignore[return-value]
    return TRONG


def ve_ascii(a: np.ndarray, x0: int, y0: int, hang: Sequence[str],
             bang: dict[str, Mau | None]) -> None:
    """Vẽ bản đồ ký tự: mỗi ký tự tra màu trong `bang`; ' ' và '.' là trong suốt.
    Màu None cũng là trong suốt (dùng để 'đục' khi cần thì dùng ký tự riêng)."""
    for dy, dong in enumerate(hang):
        for dx, ch in enumerate(dong):
            if ch in " .":
                continue
            if ch not in bang:
                raise KeyError(f"ký tự '{ch}' chưa có trong bảng màu ascii")
            mau = bang[ch]
            if mau is None:
                continue
            dat(a, x0 + dx, y0 + dy, mau)


def chong(dst: np.ndarray, src: np.ndarray, x: int = 0, y: int = 0) -> None:
    """Đặt src lên dst tại (x, y): pixel alpha > 0 của src đè lên (pixel art, không pha)."""
    h, w = src.shape[:2]
    H, W = dst.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(W, x + w), min(H, y + h)
    if x0 >= x1 or y0 >= y1:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    m = s[:, :, 3] > 0
    d[m] = s[m]


def chong_pha(dst: np.ndarray, src: np.ndarray, x: int = 0, y: int = 0) -> None:
    """Đặt src lên dst có pha alpha (dùng cho tranh, bóng)."""
    h, w = src.shape[:2]
    H, W = dst.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(W, x + w), min(H, y + h)
    if x0 >= x1 or y0 >= y1:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32)
    d = dst[y0:y1, x0:x1].astype(np.float32)
    sa = s[:, :, 3:4] / 255.0
    da = d[:, :, 3:4] / 255.0
    oa = sa + da * (1 - sa)
    oc = np.where(oa > 0, (s[:, :, :3] * sa + d[:, :, :3] * da * (1 - sa)) / np.maximum(oa, 1e-6), 0)
    dst[y0:y1, x0:x1, :3] = np.clip(oc + 0.5, 0, 255).astype(np.uint8)
    dst[y0:y1, x0:x1, 3] = np.clip(oa[:, :, 0] * 255 + 0.5, 0, 255).astype(np.uint8)


def lat(a: np.ndarray) -> np.ndarray:
    """Lật ngang."""
    return a[:, ::-1].copy()


def dich(a: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """Dịch nội dung trong khung (phần ra ngoài bị cắt)."""
    b = np.zeros_like(a)
    chong(b, a, dx, dy)
    return b


def mat_na(a: np.ndarray) -> np.ndarray:
    return a[:, :, 3] > 0


def vien(a: np.ndarray, mau: Mau | None = None, cheo: bool = False) -> np.ndarray:
    """Thêm viền 1 px (mặc định màu tối nhất bảng) quanh mọi pixel đặc, đặt vào ô trong suốt.
    cheo=True: tính cả 8 hướng (viền dày góc)."""
    if mau is None:
        mau = M(VIEN)
    m = mat_na(a)
    n = np.zeros_like(m)
    n[1:, :] |= m[:-1, :]
    n[:-1, :] |= m[1:, :]
    n[:, 1:] |= m[:, :-1]
    n[:, :-1] |= m[:, 1:]
    if cheo:
        n[1:, 1:] |= m[:-1, :-1]
        n[1:, :-1] |= m[:-1, 1:]
        n[:-1, 1:] |= m[1:, :-1]
        n[:-1, :-1] |= m[1:, 1:]
    b = a.copy()
    b[n & ~m] = mau
    return b


def lam_sach(a: np.ndarray, lan: int = 1) -> np.ndarray:
    """Bỏ pixel lẻ: pixel đặc không có láng giềng 4 hướng cùng màu thì lấy màu láng giềng
    phổ biến nhất (chỉ trong vùng đặc). Dùng sau khi tô bóng thủ tục."""
    b = a.copy()
    H, W = a.shape[:2]
    for _ in range(lan):
        c = b.copy()
        for y in range(H):
            for x in range(W):
                if b[y, x, 3] == 0:
                    continue
                me = tuple(b[y, x])
                ke = [tuple(b[yy, xx]) for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1))
                      if 0 <= yy < H and 0 <= xx < W and b[yy, xx, 3] > 0]
                if not ke or me in ke:
                    continue
                dem: dict = {}
                for k in ke:
                    dem[k] = dem.get(k, 0) + 1
                c[y, x] = max(dem.items(), key=lambda kv: kv[1])[0]
        b = c
    return b


def luoi(khung: Sequence[np.ndarray], cot: int, w: int | None = None,
         h: int | None = None) -> np.ndarray:
    """Ghép các khung cùng cỡ thành tờ lưới `cot` cột, theo hàng."""
    if w is None:
        w = khung[0].shape[1]
    if h is None:
        h = khung[0].shape[0]
    hang = (len(khung) + cot - 1) // cot
    t = moi(cot * w, hang * h)
    for i, k in enumerate(khung):
        chong(t, k, (i % cot) * w, (i // cot) * h)
    return t


def phong_to(a: np.ndarray, k: int) -> np.ndarray:
    return np.repeat(np.repeat(a, k, axis=0), k, axis=1)


def dem_mau(a: np.ndarray) -> int:
    """Số màu đặc (alpha > 0) khác nhau."""
    m = mat_na(a)
    if not m.any():
        return 0
    px = a[m][:, :3]
    return len({tuple(p) for p in px.tolist()})


def ds_mau(a: np.ndarray) -> list[tuple[int, int, int]]:
    m = mat_na(a)
    return sorted({tuple(p) for p in a[m][:, :3].tolist()})  # type: ignore[misc]


# ---------------------------------------------------------------------------
# Vẽ hình học (không khử răng cưa)
# ---------------------------------------------------------------------------
def duong(a: np.ndarray, x0: int, y0: int, x1: int, y1: int, mau: Mau) -> None:
    """Đoạn thẳng Bresenham."""
    x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx + dy
    while True:
        dat(a, x0, y0, mau)
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def hinh_tron_mask(w: int, h: int, cx: float, cy: float, rx: float,
                   ry: float | None = None) -> np.ndarray:
    """Mặt nạ elip (tâm cx, cy theo toạ độ tâm pixel)."""
    if ry is None:
        ry = rx
    yy, xx = np.mgrid[0:h, 0:w]
    return ((xx + 0.5 - cx) / rx) ** 2 + ((yy + 0.5 - cy) / ry) ** 2 <= 1.0


def to_mask(a: np.ndarray, m: np.ndarray, mau: Mau) -> None:
    a[m] = mau


def da_giac_mask(w: int, h: int, diem: Iterable[tuple[float, float]]) -> np.ndarray:
    img = Image.new("L", (w, h), 0)
    ImageDraw.Draw(img).polygon([(float(x), float(y)) for x, y in diem], fill=255)
    return np.array(img) > 0


def doan_day_mask(w: int, h: int, diem: Sequence[tuple[float, float]], day: float) -> np.ndarray:
    """Nét dày theo đường gấp khúc (dùng cho tranh)."""
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    d.line([(float(x), float(y)) for x, y in diem], fill=255, width=max(1, int(round(day))),
           joint="curve")
    r = day / 2.0
    if r >= 1.0:
        for x, y in (diem[0], diem[-1]):
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return np.array(img) > 0


def do_sang_khoi(mask: np.ndarray, sigma: float = 1.0) -> np.ndarray:
    """Độ sáng theo pháp tuyến của một khối (ánh sáng từ trên-trái, 06 §1): > 0 mặt hướng về nguồn
    sáng (mép trên-trái), < 0 mặt khuất (mép dưới-phải), ≈ 0 lòng khối. Chuẩn hoá về [-1, 1]."""
    from scipy.ndimage import gaussian_filter
    g = gaussian_filter(mask.astype(np.float64), sigma, mode="constant")
    gy, gx = np.gradient(g)
    s = (gx + gy) / math.sqrt(2.0)
    m = float(np.abs(s[mask]).max()) if mask.any() else 1.0
    return s / max(m, 1e-9)


def to_khoi(a: np.ndarray, mask: np.ndarray, toi: Mau, giua: Mau, sang: Mau,
            sigma: float = 1.0, nguong: float = 0.3, nguong_toi: float | None = None,
            bong: Mau | None = None, nguong_bong: float = 0.8) -> np.ndarray:
    """Tô khối `mask` lên `a` bằng 3 bậc (tối, giữa, sáng) + tuỳ chọn điểm bóng — không gradient,
    không dithering (06 §1). Trả mảng độ sáng để nơi gọi thêm chi tiết."""
    s = do_sang_khoi(mask, sigma)
    nt = nguong if nguong_toi is None else nguong_toi
    a[mask] = giua
    a[mask & (s > nguong)] = sang
    a[mask & (s < -nt)] = toi
    if bong is not None:
        a[mask & (s > nguong_bong)] = bong
    return s


def elip(w: int, h: int, cx: float, cy: float, rx: float, ry: float, goc: float = 0.0) -> np.ndarray:
    """Mặt nạ elip xoay `goc` radian (tâm theo toạ độ pixel thực, tâm pixel = +0,5)."""
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = xx + 0.5 - cx, yy + 0.5 - cy
    c, s = math.cos(goc), math.sin(goc)
    u, v = dx * c + dy * s, -dx * s + dy * c
    return (u / rx) ** 2 + (v / ry) ** 2 <= 1.0


# ---------------------------------------------------------------------------
# Ngẫu nhiên tất định
# ---------------------------------------------------------------------------
def rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def bam_o(x: int, y: int, seed: int = 0) -> int:
    """Băm số nguyên của ô (x, y) — CÔNG THỨC DUY NHẤT (tiles.py gọi hàm này). Chọn biến thể sàn
    dùng seed = 0, khi đó số hạng seed biến mất và hàm trùng đúng chuỗi `chon_san` trong
    khung_hinh.json: ((x*73856093) ^ (y*19349663)) & 0x7FFFFFFF. Luồng hiển thị cài theo chuỗi đó."""
    h = (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
    return h & 0x7FFFFFFF


# ---------------------------------------------------------------------------
# Lưu tệp
# ---------------------------------------------------------------------------
def _dam_bao_thu_muc(p: str) -> None:
    os.makedirs(os.path.dirname(p), exist_ok=True)


def luu_pil(img: Image.Image, rel: str) -> str:
    p = os.path.join(DIR_ASSETS, rel)
    _dam_bao_thu_muc(p)
    img.save(p, optimize=True)
    return p


def luu(a: np.ndarray, rel: str) -> str:
    """Lưu vào godot/assets/<rel>."""
    return luu_pil(Image.fromarray(a, "RGBA"), rel)


def luu_out(a: np.ndarray | Image.Image, ten: str) -> str:
    p = os.path.join(DIR_OUT, ten)
    _dam_bao_thu_muc(p)
    img = a if isinstance(a, Image.Image) else Image.fromarray(a, "RGBA")
    img.save(p, optimize=True)
    return p


# ---------------------------------------------------------------------------
# Thông tin khung (khung_hinh.json)
# ---------------------------------------------------------------------------
_KHUNG: dict[str, dict] = {}


def dang_ky(rel: str, **thong_tin) -> None:
    """Ghi thông tin một tờ sprite: khung [w, h], cot, hang, hoat_canh, neo... (07: view đọc).
    Tờ HD (có `ti_le`) được ghi thêm `don_vi`: "logic" cho quai/* (khoá khung/tam/neo_ban không hậu tố là toạ độ LOGIC của lõi —
    view đọc khung_px/tam_px), "px" cho mọi tờ khác (khung = px texture). View nên đọc qua một hàm chung: khung_px nếu có, không thì khung."""
    if "ti_le" in thong_tin:
        thong_tin.setdefault("don_vi", "logic" if rel.startswith("quai/") else "px")
    _KHUNG[rel] = thong_tin


_BO: set[str] = set()


def bo_dang_ky(rel: str) -> None:
    """Đánh dấu một tờ đã bỏ/đổi tên: xoá mục khỏi khung_hinh.json lần ghi tới, xoá PNG + .import cũ trên đĩa."""
    _BO.add(rel)
    _KHUNG.pop(rel, None)
    for p in (os.path.join(DIR_ASSETS, rel), os.path.join(DIR_ASSETS, rel) + ".import"):
        if os.path.exists(p):
            os.remove(p)


def ghi_khung_json() -> str:
    """Gộp các mục đã đăng ký vào khung_hinh.json (giữ mục của script khác, bỏ mục đã `bo_dang_ky`).
    Nhiều luồng (D, D2) chạy song song cùng ghi tệp này (M2: gặp tệp đang ghi dở → JSONDecodeError): đọc lại tới 20 lần khi tệp hỏng,
    ghi ra tệp tạm rồi `os.replace` (nguyên tử — luồng khác không bao giờ đọc phải tệp ghi dở)."""
    import time
    cu: dict[str, dict] = {}
    for lan in range(20):
        if not os.path.exists(FILE_KHUNG):
            break
        try:
            with open(FILE_KHUNG, encoding="utf-8") as f:
                cu = json.load(f)
            break
        except json.JSONDecodeError:
            if lan == 19:
                raise
            time.sleep(0.5)
    cu.update(_KHUNG)
    for rel in _BO:
        cu.pop(rel, None)
    _dam_bao_thu_muc(FILE_KHUNG)
    tam = FILE_KHUNG + ".%d.tmp" % os.getpid()
    with open(tam, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(cu.items())), f, ensure_ascii=False, indent=1)
        f.write("\n")
    os.replace(tam, FILE_KHUNG)
    return FILE_KHUNG


# ---------------------------------------------------------------------------
# Phông và tờ tổng hợp
# ---------------------------------------------------------------------------
def phong_chu(co: int, dam: bool = False) -> ImageFont.FreeTypeFont:
    ten = "BeVietnamPro-Bold.ttf" if dam else "BeVietnamPro-Regular.ttf"
    p = os.path.join(DIR_ASSETS, "phong", ten)
    if os.path.exists(p):
        return ImageFont.truetype(p, co)
    return ImageFont.load_default()


NEN_TONG_HOP = (110, 106, 102, 255)


def tong_hop(nhom: str, muc: Sequence[tuple], k: int = 4,
             rong_toi_da: int = 1400, nen: Mau = NEN_TONG_HOP) -> str:
    """Tờ tổng hợp tools/out/tong_hop_<nhom>.png: mỗi mục phóng ×k trên nền xám, có tên."""
    img = anh_tong_hop(nhom, muc, k, rong_toi_da, nen)
    return luu_out(img, f"tong_hop_{nhom}.png")


def anh_tong_hop(tieu_de: str, muc: Sequence[tuple], k: int = 4,
                 rong_toi_da: int = 1400, nen: Mau = NEN_TONG_HOP) -> Image.Image:
    f = phong_chu(14)
    ft = phong_chu(20, dam=True)
    le, khe, cao_chu = 16, 16, 20
    # Xếp hàng
    # mỗi mục: (tên, ảnh) hoặc (tên, ảnh, hệ số phóng riêng)
    muc = [(m[0], m[1], m[2] if len(m) > 2 else k) for m in muc]
    # mục rộng hơn tờ (vd. 16 hướng × 24 px × 4 = 1536 px) thì nới tờ, không cắt mất hướng cuối
    rong_toi_da = max([rong_toi_da] + [a.shape[1] * kk + 2 * le for _, a, kk in muc])
    vi_tri: list[tuple[int, int]] = []
    x, y, cao_hang = le, le + 34, 0
    for ten, a, kk in muc:
        w = max(a.shape[1] * kk, int(f.getlength(ten)) + 4)
        h = a.shape[0] * kk + cao_chu
        if x + w > rong_toi_da - le and x > le:
            x = le
            y += cao_hang + khe
            cao_hang = 0
        vi_tri.append((x, y))
        x += w + khe
        cao_hang = max(cao_hang, h)
    W = rong_toi_da
    H = y + cao_hang + le
    img = Image.new("RGBA", (W, H), nen)
    d = ImageDraw.Draw(img)
    d.text((le, le), tieu_de, font=ft, fill=(245, 240, 230, 255))
    for (ten, a, kk), (px, py) in zip(muc, vi_tri):
        big = Image.fromarray(phong_to(a, kk), "RGBA")
        # khung mảnh để thấy biên khung hình
        d.rectangle([px - 1, py - 1, px + big.width, py + big.height], outline=(90, 86, 82, 255))
        img.alpha_composite(big, (px, py))
        d.text((px, py + big.height + 2), ten, font=f, fill=(240, 236, 228, 255))
    return img


def tren_nen(a: np.ndarray, mau: Mau, le: int = 4) -> np.ndarray:
    """Đặt ảnh lên nền đặc (xem thử độ đọc được trên sàn thật)."""
    b = moi(a.shape[1] + 2 * le, a.shape[0] + 2 * le, mau)
    chong_pha(b, a, le, le)
    return b


def lat_tung_khung(to: np.ndarray, w: int, h: int) -> np.ndarray:
    """Lật ngang từng khung trong tờ lưới (giữ thứ tự khung)."""
    b = to.copy()
    for y in range(0, to.shape[0], h):
        for x in range(0, to.shape[1], w):
            b[y:y + h, x:x + w] = to[y:y + h, x:x + w][:, ::-1]
    return b


def ghep_doc(anh: Sequence[Image.Image], nen: Mau = NEN_TONG_HOP) -> Image.Image:
    W = max(i.width for i in anh)
    H = sum(i.height for i in anh)
    out = Image.new("RGBA", (W, H), nen)
    y = 0
    for i in anh:
        out.alpha_composite(i, (0, y))
        y += i.height
    return out


def goc(rad: float) -> tuple[float, float]:
    return math.cos(rad), math.sin(rad)
