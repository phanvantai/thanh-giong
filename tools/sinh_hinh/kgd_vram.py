#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""GIỮ CÁCH MÀU ĐẠN TRÊN BẢN NÉN VRAM của nền phòng (luồng D2; review chéo M2 mục 2, tồn M1 "nén VRAM nen_phong/*").

Vấn đề: `nen.png` là PNG bảng 256 màu đã qua `kgd_phong.bang_giu_cach_dan` (mọi màu bảng cách lõi đạn A/B ≥ 20,5 ΔE00, cả sau Ác Mộng).
Nhưng ETC2 / ASTC dịch màu khối: xám-lục mép nước (#72827D, a* < 0, b* ≈ 0 → góc màu ≈ 175°) bị lượng tử về G = B (#869797, góc
≈ 196°) — vượt chỗ GÃY của ΔE00 ở hiệu góc màu 180° so với lõi hồng A (góc 0,9°): ΔE00 nhảy từ 41 xuống 19. Kết quả 15/17 nền
phải giữ LOSSLESS (12 MB RGBA mỗi phòng trong VRAM, Pixel 3 PSS 432 MB > 250).

Cách làm (vòng kín, đo đúng bản chạy trên điện thoại): lưu bảng hiện tại → nén thử ASTC 4×4 + ETC2 bằng Godot headless
(`giai_vram.gd thu`, cùng etcpak / astcenc với trình nhập) → giải → `truot_px` (đúng luật `kiem_mau.kiem_tep`: luật 1 lõi A/B cả sau
Ác Mộng + luật 2 tách nền, ngưỡng 20) → mỗi màu bảng có điểm ảnh trượt: thử các dịch nhỏ trong Lab (ưu tiên dịch ít nhất), áp đúng
VECTƠ LỖI nén đã đo của màu đó lên màu thử, chọn dịch nhỏ nhất mà mọi biến thể (và chính màu) đều cách lõi ≥ 21 → lặp (≤ VONG lần).
Bước 0 (`sua_bang_vung`, không cần Godot): màu bảng nào mà một điểm trong lân cận Lab ±4 / ±4 / ±7 vi phạm → dịch Lab nhỏ nhất cho
cả lân cận đạt (thử 20/10: ASTC trượt chung_cho 1.404 → 37 px, c1_07 449 → 5, c1_11 97 → 9; dịch ≤ ≈ 6 ΔE76, mắt không thấy).
Đích: bản ASTC đạt (kg_import chọn ASTC, 8 bit/px). ETC2 chỉ đo (1 sắc độ cho mỗi khối 2 × 4 → mọi mép chàm/xám-lục trộn sắc vào dải
gãy; đạt thì kg_import chọn ETC2).
Tất định (Godot nén tất định, lưới thử cố định). Không có Godot → bỏ qua (giữ bảng `bang_giu_cach_dan`), kg_import sẽ chọn lossless.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import kiem_mau as KM  # noqa: E402
import kg_mau  # noqa: E402

GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
DIR_GODOT = os.path.dirname(os.path.dirname(DIR))   # gốc repo = project Godot
VONG = 7                 # số lượt nén thử tối đa
NGUONG_DICH = 21.0       # màu thử + mọi biến thể nén phải cách lõi ≥ này (kiem_mau đòi 20)
MAU_MAU = 192            # số vectơ lỗi lấy mẫu cho mỗi màu bảng


def truot_px(rgb: np.ndarray) -> np.ndarray:
    """(H, W, 3) uint8 → mặt nạ bool điểm ảnh trượt luật kiem_mau (luật 1 A/B thường + Ác Mộng, luật 2 tách nền; ngưỡng NGUONG)."""
    px = rgb.reshape(-1, 3).astype(np.uint32)
    goi, inv = np.unique(px[:, 0] << 16 | px[:, 1] << 8 | px[:, 2], return_inverse=True)
    u = np.stack([(goi >> 16) & 255, (goi >> 8) & 255, goi & 255], axis=-1).astype(np.uint8)
    return _xau(u, KM.NGUONG)[inv.reshape(-1)].reshape(rgb.shape[:2])


# Bộ thông số Ác Mộng [(giam_bao_hoa, nhan)] để kiểm màu sau shader. None = mặc định 06 §2 (chương 1 — giữ nguyên ảnh chương 1).
# kgd_phong đặt theo chương của phòng đang nướng (chương 2: mọi bộ của chuong.json, xem kiem_mau.ac_mong_theo_chuong).
BO_AC_MONG: list | None = None


def _xau(u: np.ndarray, nguong: float) -> np.ndarray:
    """Màu (N, 3) uint8 nào vi phạm (như kiem_mau.kiem_tep với nen=True)."""
    xau = np.zeros(len(u), bool)
    for g_, n_ in (BO_AC_MONG or [(None, None)]):
        u_am = KM.ac_mong_nhieu(u, g_, n_)
        for goc in (kg_mau.DAN_A, kg_mau.DAN_B):
            for m in (u, u_am):
                xau |= KM.de_nhieu(KM.hex_rgb(goc), m) < nguong
        for m in (u, u_am):
            xau |= np.maximum(KM.de_nhieu(KM.hex_rgb(kg_mau.MUC), m), KM.de_nhieu(KM.hex_rgb(kg_mau.DAN_VIEN), m)) < nguong
    return xau


def lab_srgb(lab: np.ndarray) -> np.ndarray:
    """Nghịch của kiem_mau.srgb_lab (D65) → RGB float 0..255 (chưa làm tròn, đã kẹp)."""
    lab = np.asarray(lab, np.float64)
    fy = (lab[..., 0] + 16) / 116
    fx = fy + lab[..., 1] / 500
    fz = fy - lab[..., 2] / 200
    e, k = 216 / 24389, 24389 / 27
    f = np.stack([fx, fy, fz], axis=-1)
    xyz = np.where(f ** 3 > e, f ** 3, (116 * f - 16) / k)
    xyz = xyz * np.array([0.95047, 1.0, 1.08883])
    m = np.array([[3.2404542, -1.5371385, -0.4985314], [-0.9692660, 1.8760108, 0.0415560], [0.0556434, -0.2040259, 1.0572252]])
    c = np.clip(xyz @ m.T, 0, 1)
    c = np.where(c <= 0.0031308, 12.92 * c, 1.055 * c ** (1 / 2.4) - 0.055)
    return np.clip(c * 255, 0, 255)


def _luoi_dich() -> np.ndarray:
    """Các dịch Lab thử (N, 3), xếp theo độ dài tăng dần (tất định)."""
    d = np.array([(l, a, b) for l in range(-12, 13, 2) for a in range(-8, 9, 2) for b in range(-8, 11, 2)], np.float64)
    n = np.linalg.norm(d * np.array([0.7, 1.0, 1.0]), axis=1)    # dịch sáng tối "rẻ" hơn dịch sắc
    o = np.lexsort((d[:, 2], d[:, 1], d[:, 0], n))
    return d[o]


LUOI = _luoi_dich()


def _sua_mau(goc: np.ndarray, loi: np.ndarray, gioi_han: float | None, nguong: float = NGUONG_DICH) -> np.ndarray | None:
    """Màu bảng `goc` (3,) float RGB + vectơ lỗi nén (M, 3) → màu mới gần nhất mà màu + mọi biến thể (màu + lỗi) cách lõi ≥ NGUONG_DICH.
    None nếu không có trong lưới (hoặc vượt `gioi_han` ΔE76)."""
    lab0 = KM.srgb_lab(goc[None, :])[0]
    for i in range(0, len(LUOI), 96):
        d = LUOI[i:i + 96]
        if gioi_han is not None and np.linalg.norm(d[0]) > gioi_han:
            return None
        ung = np.round(lab_srgb(lab0[None, :] + d))                              # (n, 3)
        bien = np.clip(np.round(ung[:, None, :] + loi[None, :, :]), 0, 255)      # (n, M, 3)
        tat_ca = np.concatenate([ung[:, None, :], bien], axis=1).astype(np.uint8)  # (n, M+1, 3)
        xau = _xau(tat_ca.reshape(-1, 3), nguong).reshape(tat_ca.shape[:2]).any(axis=1)
        ok = np.nonzero(~xau)[0]
        if len(ok):
            j = int(ok[0])
            if gioi_han is not None and np.linalg.norm(d[j]) > gioi_han:
                return None
            return ung[j]
    return None


# Lân cận Lab mà một màu bảng phải "đạt" cả vùng (mô phỏng sai số nén khối ASTC ở mép màu): ±4 sáng, ±4 a*, ±7 b*.
LAN_CAN = np.array([(l, a, b) for l in (-4, 0, 4) for a in (-4, -2, 0, 2, 4) for b in (-7, -5, -3, -1, 0, 1, 3, 5, 7)], np.float64)


def xau_vung(rgb: np.ndarray, nguong: float = 20.5) -> np.ndarray:
    """Màu (N, 3) nào có một điểm trong lân cận Lab `LAN_CAN` vi phạm luật màu đạn (ngưỡng `nguong`). Chỗ gãy ΔE00 (dải b* ≈ −4…0,
    a* ≈ −10…+1, L 40–80: ΔE00 tới lõi A chỉ 18–23 dù mắt thấy xám-lục ≠ hồng) chỉ rộng vài đơn vị — màu bảng nằm SÁT dải
    (#72827D, b* = +0,7) thì mép khối nén nào trộn chút chàm cũng rơi vào."""
    lab = KM.srgb_lab(np.asarray(rgb, np.float64))
    v = lab[:, None, :] + LAN_CAN[None, :, :]
    u = np.round(lab_srgb(v.reshape(-1, 3))).astype(np.uint8)
    return _xau(u, nguong).reshape(len(lab), len(LAN_CAN)).any(axis=1)


def sua_bang_vung(bang: np.ndarray, nguong: float = 20.5) -> int:
    """Sửa TẠI CHỖ bảng (N, 3) float: màu `xau_vung` → dịch Lab nhỏ nhất (lưới LUOI) mà cả lân cận đạt; không có thì giữ (bang_giu_cach_dan
    đã lo luật gốc). Trả số màu đã dịch."""
    xau = xau_vung(np.round(bang), nguong)
    sua = 0
    for i in np.nonzero(xau)[0]:
        lab0 = KM.srgb_lab(np.round(bang[i])[None, :])[0]
        for j in range(0, len(LUOI), 128):
            ung = np.round(lab_srgb(lab0[None, :] + LUOI[j:j + 128]))
            ok = np.nonzero(~xau_vung(ung, nguong))[0]
            if len(ok):
                bang[i] = ung[int(ok[0])]
                sua += 1
                break
    return sua


def _thu_nen(png: str, ra: str) -> dict[str, np.ndarray]:
    """Nén thử ASTC + ETC2 một PNG → {kieu: RGB đã giải}. Lỗi → {}."""
    lenh = [GODOT, "--headless", "--path", DIR_GODOT, "-s", os.path.join(DIR, "giai_vram.gd"), "--", "thu", ra, "astc,etc2", png]
    try:
        subprocess.run(lenh, check=False, capture_output=True, timeout=600)
    except (OSError, subprocess.TimeoutExpired):
        return {}
    kq = {}
    for k in ("astc", "etc2"):
        p = os.path.join(ra, k, os.path.basename(png))
        if os.path.exists(p):
            kq[k] = np.asarray(Image.open(p).convert("RGB"))
    return kq


def giu_cach_vram(q: Image.Image, bang: np.ndarray, vong: int = VONG, in_ra: bool = False) -> dict:
    """Sửa TẠI CHỖ `bang` (256, 3) float của ảnh bảng màu `q` (mode P) cho tới khi bản ASTC đã giải đạt.
    Trả {astc: px trượt cuối, etc2: (chỉ đo), lan, so_mau_sua, dich_max} (hoặc {"bo_qua": lý do})."""
    if not os.path.exists(GODOT):
        return {"bo_qua": f"không có Godot ({GODOT})"}
    idx = np.asarray(q).reshape(-1)
    goc = bang.copy()
    ra = tempfile.mkdtemp(prefix="kgd_vram_")
    tt: dict = {"lan": 0}
    lap = np.zeros(len(bang), int)     # số lượt màu này đã trượt — trượt lại thì đòi cách xa hơn (21 → 22,5 → 24 …)
    try:
        for lan in range(1, vong + 1):
            p = os.path.join(ra, "nen.png")
            q2 = q.copy()
            q2.putpalette(np.clip(np.round(bang), 0, 255).astype(np.uint8).reshape(-1).tolist())
            q2.convert("RGB").save(p)
            src = np.asarray(Image.open(p).convert("RGB")).reshape(-1, 3).astype(np.int16)
            dec = _thu_nen(p, os.path.join(ra, f"l{lan}"))
            if not dec:
                tt["bo_qua"] = "Godot nén thử lỗi"
                break
            tt["lan"] = lan
            truot = {k: truot_px(v).reshape(-1) for k, v in dec.items()}
            tt.update({k: int(v.sum()) for k, v in truot.items()})
            if in_ra:
                print(f"      vram lượt {lan}: ASTC {tt.get('astc')} px, ETC2 {tt.get('etc2')} px trượt")
            if tt.get("astc", 1) == 0:
                break
            sua = 0
            for kieu in ("astc",):            # ETC2 (1 sắc độ / khối 2 × 4) trộn sắc mọi mép → sửa theo ETC2 làm hỏng ASTC (thử 20/10)
                m = truot.get(kieu)
                if m is None or not m.any():
                    continue
                d = dec[kieu].reshape(-1, 3).astype(np.int16)
                for i in np.unique(idx[m]):
                    lap[i] += 1
                    sel = np.nonzero(idx == i)[0]
                    xs = np.nonzero(m[sel])[0]
                    # vectơ lỗi: mọi điểm trượt (mẫu) + mẫu đều của cả màu (để dịch không làm trượt chỗ đang đạt)
                    lay = np.concatenate([sel[xs[np.linspace(0, len(xs) - 1, min(len(xs), MAU_MAU)).astype(int)]],
                                          sel[np.linspace(0, len(sel) - 1, min(len(sel), MAU_MAU)).astype(int)]])
                    loi = np.unique((d[lay] - src[lay]).astype(np.float64), axis=0)
                    moi = _sua_mau(np.round(bang[i]), loi, None, NGUONG_DICH + 1.5 * (lap[i] - 1))
                    if moi is None:
                        if kieu == "astc":     # hết lưới: in đậm về mực (như bang_giu_cach_dan)
                            bang[i] = bang[i] * 0.75 + np.array(KM.hex_rgb(kg_mau.MUC), np.float64) * 0.25
                            sua += 1
                        continue
                    if np.any(np.round(bang[i]) != moi):
                        bang[i] = moi
                        sua += 1
            if not sua:
                break
    finally:
        shutil.rmtree(ra, ignore_errors=True)
    doi = np.any(np.round(goc) != np.round(bang), axis=1)
    tt["so_mau_sua"] = int(doi.sum())
    tt["dich_max"] = round(float(np.max(np.linalg.norm(KM.srgb_lab(np.round(goc[doi])) - KM.srgb_lab(np.round(bang[doi])), axis=1))) if doi.any() else 0.0, 1)
    return tt


def main(argv) -> int:
    """Thử trên nen.png đã có (không ghi đè): python3 kgd_vram.py <id phòng> ..."""
    for id_ in argv:
        p = os.path.join(DIR_GODOT, "assets", "nen_phong", id_, "nen.png")
        q = Image.open(p)
        bang = np.array(q.getpalette()[:768], np.float64).reshape(-1, 3)
        n0 = sua_bang_vung(bang)
        print(id_, f"bước 0: {n0} màu", giu_cach_vram(q, bang, vong=4, in_ra=True))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
