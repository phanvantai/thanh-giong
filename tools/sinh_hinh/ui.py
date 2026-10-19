#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hình giao diện (06 §3.6).

ui/num_can.png  10 × 10   Núm cần điều khiển (vòng gốc vẽ bằng draw_arc theo R, không sprite).
ui/khung_9.png  3 ô 24 × 24 ngang (đồng, xanh ngọc, vàng) — 9-slice lề 8 px mỗi phía,
                cạnh có hoa văn chu kỳ 8 px: dùng NinePatchRect axis_stretch = TILE.
M1 (màn chọn thẻ 05 §4.5, 02 §12):
ui/the_ky_nang.png   220 × 72 × 3 (xếp dọc: Thường đồng, Quý xanh ngọc, Thần vàng) — thẻ kỹ năng đúng cỡ 05 §4.5,
                     có ổ tròn bên trái cho biểu tượng 32 × 32, góc phải-trên cho biểu tượng hành 12 × 12.
                     Vẽ đúng cỡ (không cần giãn); nếu cần giãn: 9-slice lề trái 52, phải/trên/dưới 10, TILE.
ui/bang_tieu_de.png  96 × 24 — dải tiêu đề "Chọn kỹ năng" (9-slice lề trái/phải 16, trên/dưới 8, giữa TILE).
Biểu tượng (kỹ năng, hành, tiền, HUD, nút nhỏ): ui_icon.py.
"""
from __future__ import annotations

import numpy as np

import chung
import hoa_van
from bang_mau import M


def tao_num_can() -> np.ndarray:
    a = chung.moi(10, 10)
    than = chung.hinh_tron_mask(10, 10, 5, 5, 4.0)
    a[than] = M("dong_sang")
    toi = than & ~chung.hinh_tron_mask(10, 10, 4.4, 4.4, 3.6)
    a[toi] = M("dong_xin")
    sang = chung.hinh_tron_mask(10, 10, 3.6, 3.6, 1.5)
    a[sang & than] = M("dong_bong")
    # sao nhỏ giữa núm (mặt trống)
    for x, y in ((5, 4), (4, 5), (5, 5), (4, 4)):
        chung.dat(a, x, y, M("dong_bong"))
    for x, y in ((4, 3), (3, 4), (6, 4), (4, 6), (5, 3), (3, 5), (6, 5), (5, 6)):
        chung.dat(a, x, y, M("dong_xin"))
    return chung.vien(a)


BIEN_THE_KHUNG = {
    # (tối, giữa, sáng, bóng[, răng cưa + vòng góc]) — răng/vòng mặc định = sáng.
    "dong": ("dong_toi", "dong_xin", "dong_sang", "dong_bong"),
    "xanh_ngoc": ("bien_sau", "bien", "ngoc", "bot"),
    # Vàng (Thần, nút được nhấn): "sơn son thếp vàng" — răng cưa + vòng góc vàng hoa hòe trên nền đỏ son,
    # mép sáng trắng ngà. Nền đỏ (đồng: nâu tối) → phân biệt với khung đồng ngay ở cỡ thẻ (báo cáo M0b).
    "vang": ("do_son", "dong_bong", "dong_bong", "trang_nga", "vang_hoa_hoe"),
}


def _khung_9(toi: str, giua: str, sang: str, bong: str, rang: str | None = None) -> np.ndarray:
    rang = rang or sang
    S, L = 24, 8
    a = chung.moi(S, S)
    # lòng khung: tối trong suốt nhẹ (đè lên trận / màn hình)
    r, g, b, _ = M("den_than")
    a[L - 1:S - L + 1, L - 1:S - L + 1] = (r, g, b, 225)
    # dải viền: vẽ cạnh trên rồi xoay cho 4 cạnh
    canh = chung.moi(S, L)
    canh[0, :] = M("den_than")
    canh[1, :] = M(bong)
    canh[2, :] = M(sang)
    canh[3:6, :] = M(toi)
    rc = hoa_van.rang_cua(S, 3, 8)           # răng cưa chu kỳ 8 px = phần giữa → lặp liền khi TILE
    canh[3:6][rc] = M(rang)
    canh[6, :] = M(giua)
    canh[7, :] = M("den_than")
    for k in range(4):
        tam = np.rot90(np.pad(canh, ((0, S - L), (0, 0), (0, 0))), k=-k).copy()
        m = tam[:, :, 3] > 0
        a[m] = tam[m]
    # 4 góc: ô 8 × 8 vòng tròn đồng tâm (hoa văn vòng tròn tiếp tuyến)
    goc = chung.moi(L, L, M(toi))
    goc[0, :] = goc[:, 0] = M("den_than")
    vong = hoa_van.vong_tiep_tuyen(3, 1, khoang=0)
    goc[1:8, 1:8][vong] = M(rang)
    chung.dat(goc, 4, 4, M(bong))
    for k, (x, y) in enumerate(((0, 0), (S - L, 0), (S - L, S - L), (0, S - L))):
        o = np.rot90(goc, k=-k).copy()
        a[y:y + L, x:x + L] = o
    return a


def tao_khung_9() -> np.ndarray:
    return chung.luoi([_khung_9(*v) for v in BIEN_THE_KHUNG.values()], 3)


# ---------------------------------------------------------------------------------------------
# Thẻ kỹ năng 220 × 72 (05 §4.5)
# ---------------------------------------------------------------------------------------------
THE_W, THE_H = 220, 72
O_BIEU_TUONG = (10, 20)        # góc trên-trái ô biểu tượng 32 × 32 trong thẻ
O_HANH = (198, 8)              # góc trên-trái biểu tượng hành 12 × 12
VUNG_CHU = (52, 9, 144, 54)    # x, y, rộng, cao — vùng tên + mô tả (không đè ổ biểu tượng, không đè hành)
BAC_THE = {
    # (tối, giữa, sáng, bóng, nền răng cưa, răng cưa)
    "thuong": ("dong_toi", "dong_xin", "dong_sang", "dong_bong", "dong_toi", "dong_sang"),
    "quy": ("bien_sau", "bien", "ngoc", "bot", "bien_sau", "ngoc"),
    "than": ("nhua_cay", "do_son", "vang_hoa_hoe", "trang_nga", "do_son", "vang_hoa_hoe"),
}


def _the(bac: str) -> np.ndarray:
    toi, giua, sang, bong, nen_rc, rc_mau = BAC_THE[bac]
    W, H = THE_W, THE_H
    a = chung.moi(W, H)
    r, g, b, _ = M("den_than")
    # lòng thẻ: sơn then (đen than đục 92%) — chữ đọc rõ trên mọi nền trận
    a[5:H - 5, 5:W - 5] = (r, g, b, 235)
    # dải viền ngoài 5 px: tối | bóng | sáng | răng cưa trên nền | tối
    a[0, :] = a[H - 1, :] = a[:, 0] = a[:, W - 1] = M("den_than")
    for k, ten in ((1, bong), (2, sang), (3, nen_rc), (4, toi)):
        a[k, k:W - k] = M(ten)
        a[H - 1 - k, k:W - k] = M(ten if k != 1 else giua)
        a[k:H - k, k] = M(ten)
        a[k:H - k, W - 1 - k] = M(ten if k != 1 else giua)
    # răng cưa 2 px ở hàng 3 (trên/dưới), chu kỳ 8 px — hoa văn Đông Sơn
    rc = hoa_van.rang_cua(W, 2, 8)
    for y, m in ((2, rc), (H - 4, rc[::-1])):
        a[y:y + 2][m] = M(rc_mau)
    # vạch trong 1 px sát lòng (đường chỉ vàng/đồng mảnh)
    a[6, 8:W - 8] = M(giua)
    a[H - 7, 8:W - 8] = M(giua)
    # ổ biểu tượng: vòng tròn bán kính 19 quanh tâm (26, 36), vành 3 bậc + vòng tiếp tuyến nhỏ
    cx, cy = O_BIEU_TUONG[0] + 16, O_BIEU_TUONG[1] + 16
    vanh = chung.hinh_tron_mask(W, H, cx, cy, 19.5) & ~chung.hinh_tron_mask(W, H, cx, cy, 16.5)
    o = chung.moi(W, H)
    chung.to_khoi(o, vanh, M(toi), M(giua), M(sang), sigma=1.2, nguong=0.3)
    a[vanh] = o[vanh]
    a[chung.hinh_tron_mask(W, H, cx, cy, 16.5) & ~chung.hinh_tron_mask(W, H, cx, cy, 15.7)] = M("den_than")
    a[chung.hinh_tron_mask(W, H, cx, cy, 20.5) & ~chung.hinh_tron_mask(W, H, cx, cy, 19.5)] = M("den_than")
    # vạch ngăn dọc mảnh giữa ổ và vùng chữ
    a[12:H - 12, 48] = M(toi)
    # góc: vòng tròn tiếp tuyến 9 × 9 trên nền tối
    goc = chung.moi(9, 9, M(toi))
    goc[0, :] = goc[:, 0] = M("den_than")
    vong = hoa_van.vong_tiep_tuyen(3, 1, khoang=0)
    goc[1:8, 1:8][vong] = M(sang)
    chung.dat(goc, 4, 4, M(bong))
    for k, (x, y) in enumerate(((0, 0), (W - 9, 0), (W - 9, H - 9), (0, H - 9))):
        a[y:y + 9, x:x + 9] = np.rot90(goc, k=-k)
    if bac == "than":
        # Thần: sao 8 cánh vàng giữa cạnh trên + cạnh dưới, và hai chim Lạc nhỏ hai bên vùng chữ (chữ ký Đông Sơn)
        sao = hoa_van.sao(8, 1.6, 4.0)            # 9 × 9: nằm gọn trong dải viền + lề trên/dưới, không chạm vung_chu
        for yy in (0, H - sao.shape[0]):
            x0 = W // 2 - sao.shape[1] // 2
            ve = chung.moi(sao.shape[1], sao.shape[0])
            ve[sao] = M("vang_hoa_hoe")
            ve = chung.vien(ve)
            chung.chong(a, ve, x0, yy)
            chung.dat(a, W // 2, yy + sao.shape[0] // 2, M("trang_nga"))
        # chim Lạc đỏ son bay ở lề phải lòng thẻ, dưới ô hành — NGOÀI vung_chu (chữ 10 px không đè hoa văn)
        chim = hoa_van.chim_lac(14, 0.0, day=1.2)
        ys, xs = np.nonzero(chim)
        chim = chim[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        o2 = chung.moi(chim.shape[1], chim.shape[0])
        o2[chim] = M("do_son")
        x_le = VUNG_CHU[0] + VUNG_CHU[2] + 1          # cột đầu tiên sau vùng chữ (+1 px thở)
        assert x_le + chim.shape[1] <= W - 5, "chim Lạc tràn viền thẻ"
        chung.chong(a, o2, x_le, H - 10 - chim.shape[0])
    return a


def tao_the_ky_nang() -> np.ndarray:
    the = [_the(b) for b in ("thuong", "quy", "than")]
    return np.concatenate(the, axis=0)


def tao_bang_tieu_de() -> np.ndarray:
    """Dải tiêu đề 96 × 24: thân sơn then viền đồng, hai đầu đuôi én có vòng tròn đồng."""
    W, H = 96, 24
    a = chung.moi(W, H)
    than = chung.da_giac_mask(W, H, [(10, 3), (W - 10, 3), (W - 2, 12), (W - 10, 21), (10, 21), (2, 12)])
    a[than] = M("den_than")
    vien_m = than & ~chung.da_giac_mask(W, H, [(12, 5), (W - 12, 5), (W - 5, 12), (W - 12, 19), (12, 19), (5, 12)])
    o = chung.moi(W, H)
    chung.to_khoi(o, vien_m, M("dong_toi"), M("dong_xin"), M("dong_sang"), sigma=1.0, nguong=0.3)
    a[vien_m] = o[vien_m]
    rc = hoa_van.rang_cua(W - 32, 2, 8)
    a[5:7, 16:W - 16][rc] = M("dong_xin")
    a[17:19, 16:W - 16][rc[::-1]] = M("dong_xin")
    for cx in (9, W - 9):
        m = chung.hinh_tron_mask(W, H, cx, 12, 3.0)
        a[m] = M("dong_sang")
        a[chung.hinh_tron_mask(W, H, cx, 12, 1.4)] = M("dong_toi")
    return chung.vien(a)


def _xem_man_chon_the(the: np.ndarray, tieu_de: np.ndarray) -> np.ndarray:
    """Dựng thử màn chọn thẻ 270 × 300 (khung gốc 270 × 480, phần giữa): nền trận tối 60% + 3 thẻ + biểu tượng."""
    import os
    from PIL import Image
    import ui_icon
    W, H = 270, 300
    nen = chung.moi(W, H, M("cat"))
    p = os.path.join(chung.DIR_OUT, "xem_phong_c1.png")
    if os.path.exists(p):
        ph = np.array(Image.open(p).convert("RGBA"))
        chung.chong(nen, ph[100:100 + H, 0:W], 7, 0)
    toi = chung.moi(W, H, (0, 0, 0, 153))
    chung.chong_pha(nen, toi)
    td = _gian_ngang(tieu_de, 150, 16)
    chung.chong_pha(nen, td, (W - td.shape[1]) // 2, 10)
    ic, _ = ui_icon.tao_bieu_tuong_ky_nang()
    hanh = ui_icon.tao_bieu_tuong_hanh()
    vi = [("kim_ban_cheo", 0, 0), ("thuy_ran_nuoc", 1, 1), ("tk_trong_dong", 2, 3)]
    chi = {k: i for i, k in enumerate(ui_icon.THU_TU)}
    for k, (id_, bac, hanh_i) in enumerate(vi):
        y = 46 + k * 82
        x = (W - THE_W) // 2
        chung.chong_pha(nen, the[bac * THE_H:(bac + 1) * THE_H], x, y)
        i = chi[id_]
        chung.chong(nen, ic[(i // 8) * 32:(i // 8 + 1) * 32, (i % 8) * 32:(i % 8 + 1) * 32],
                    x + O_BIEU_TUONG[0], y + O_BIEU_TUONG[1])
        if id_.startswith("tk"):
            continue
        chung.chong(nen, hanh[:, hanh_i * 12:(hanh_i + 1) * 12], x + O_HANH[0], y + O_HANH[1])
    return nen


def _gian_ngang(a: np.ndarray, w: int, L: int) -> np.ndarray:
    """Giãn ngang 3-slice (lề L mỗi bên, giữa lặp) để xem."""
    S = a.shape[1]
    out = chung.moi(w, a.shape[0])
    for x in range(w):
        sx = x if x < L else (S - (w - x) if x >= w - L else L + (x - L) % (S - 2 * L))
        out[:, x] = a[:, sx]
    return out


def sinh() -> list[tuple]:
    nc = tao_num_can()
    chung.luu(nc, "ui/num_can.png")
    chung.dang_ky("ui/num_can.png", khung=[10, 10], cot=1, hang=1, tam=[5, 5],
                  ghi_chu="alpha 0,45 khi vẽ (05 §3); vòng gốc R vẽ bằng draw_arc")
    k9 = tao_khung_9()
    chung.luu(k9, "ui/khung_9.png")
    chung.dang_ky("ui/khung_9.png", khung=[24, 24], cot=3, hang=1, le_9_slice=8,
                  bien_the=list(BIEN_THE_KHUNG.keys()), axis_stretch="TILE",
                  ghi_chu="ô i = biến thể i; NinePatchRect patch_margin 8 mọi phía, region_rect = ô")
    # xem thử khung giãn 120 × 56 (lặp cạnh)
    xem = []
    for i in range(3):
        o = k9[:, i * 24:(i + 1) * 24]
        xem.append(_gian_9(o, 120, 56))
    the = tao_the_ky_nang()
    chung.luu(the, "ui/the_ky_nang.png")
    chung.dang_ky("ui/the_ky_nang.png", khung=[THE_W, THE_H], cot=1, hang=3,
                  bien_the=["thuong", "quy", "than"],
                  o_bieu_tuong=[O_BIEU_TUONG[0], O_BIEU_TUONG[1], 32, 32],
                  o_hanh=[O_HANH[0], O_HANH[1], 12, 12],
                  vung_chu=list(VUNG_CHU),
                  le_9_slice={"trai": 52, "phai": 10, "tren": 10, "duoi": 10}, axis_stretch="TILE",
                  ghi_chu="hàng i = bậc bien_the[i]; vẽ đúng cỡ thẻ 220 × 72 (05 §4.5) — TextureRect/NinePatchRect region = hàng; "
                          "biểu tượng kỹ năng đặt tại o_bieu_tuong, hành tại o_hanh, chữ trong vung_chu")
    td = tao_bang_tieu_de()
    chung.luu(td, "ui/bang_tieu_de.png")
    chung.dang_ky("ui/bang_tieu_de.png", khung=[96, 24], cot=1, hang=1,
                  le_9_slice={"trai": 16, "phai": 16, "tren": 8, "duoi": 8}, axis_stretch="TILE",
                  ghi_chu="dải tiêu đề màn chọn thẻ (chữ 16 px đồng bóng ở giữa); NinePatchRect giãn ngang")
    import ui_icon
    muc = [("num_can.png", nc, 8), ("khung_9.png (3 biến thể)", k9, 6),
           ("khung_9 giãn 120×56 ×2", np.concatenate(xem, axis=1), 2),
           ("the_ky_nang.png (Thường / Quý / Thần)", the, 2), ("bang_tieu_de.png", td, 4),
           ("màn chọn thẻ dựng thử (cỡ thật)", _xem_man_chon_the(the, td), 1),
           ("màn chọn thẻ ×2", _xem_man_chon_the(the, td), 2)]
    return muc + ui_icon.sinh()


def _gian_9(o: np.ndarray, w: int, h: int, L: int = 8) -> np.ndarray:
    """Mô phỏng NinePatchRect TILE để xem."""
    S = o.shape[0]
    out = chung.moi(w, h)
    for y in range(h):
        for x in range(w):
            sx = x if x < L else (S - (w - x) if x >= w - L else L + (x - L) % (S - 2 * L))
            sy = y if y < L else (S - (h - y) if y >= h - L else L + (y - L) % (S - 2 * L))
            out[y, x] = o[sy, sx]
    return out


if __name__ == "__main__":
    m = sinh()
    chung.ghi_khung_json()
    print(chung.tong_hop("ui", m))
