"""mockup_the.png 1080x1920 — chọn 1 trong 3 kỹ năng (thẻ in khắc gỗ, bậc Thường/Quý/Thần, hệ Ngũ hành).
Cũng xuất bang_bieu_tuong.png: đủ 30 kỹ năng + 5 Song Kỹ + 6 ký hiệu hành sinh cùng một luật."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from khac import Tranh, muot, run, PHONG_DAM, PHONG_THUONG, sao_poly
from mau import *
import canh as C
import fx as F
from fx import chu_vien
from bieu_tuong import bieu_tuong, DANH_SACH, SONG_KY, TEN_HANH, _in_glyph, Glyph, ky_hieu_hanh
from giao_dien import hud_tran
from nhan_vat import long_quan, vong_nguoi_choi
from mockup_tran import nen_phong
from canh import chim_lac
from hinh import Hinh
from khac import Bien

OUT = os.path.join(os.path.dirname(__file__), "..")


def the_ky_nang(tr, x, y, w, h, bac, id_, hanh, ten, mo_ta, lan=None, song_ky=None, hanh2=None):
    # bóng thẻ
    m, x0, y0 = tr.mat_na(lambda v: v.poly(run([(x + 14, y + 18), (x + w + 14, y + 18), (x + w + 14, y + h + 18), (x + 14, y + h + 18)], 1.5, 8, 1)), (x, y, x + w + 30, y + h + 30))
    tr.nhan(m, x0, y0, MUC, 0.6)
    if bac == "than":
        tr.quang(x + w / 2, y + h / 2, w * 0.62, NGHE, a=0.55, kieu="cong", mu=1.8)
    box = run([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], 1.6, 9, 3)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(box), (x - 10, y - 10, x + w + 10, y + h + 10))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.4)
    inner = run([(x + 10, y + 10), (x + w - 10, y + 10), (x + w - 10, y + h - 10), (x + 10, y + h - 10)], 1.0, 9, 4)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(inner), (x - 10, y - 10, x + w + 10, y + h + 10))
    vien_mau = {"thuong": "#9C8A62", "quy": "#4F86A0", "than": NGHE}[bac]
    tr.phu(m, x0, y0, vien_mau, 1.0)
    inner2 = run([(x + 22, y + 22), (x + w - 22, y + 22), (x + w - 22, y + h - 22), (x + 22, y + h - 22)], 1.0, 9, 5)
    m, x0, y0 = tr.mat_na(lambda v: v.poly(inner2), (x - 10, y - 10, x + w + 10, y + h + 10))
    tr.phu(m, x0, y0, MUC, 1.0)
    inner3 = [(x + 27, y + 27), (x + w - 27, y + 27), (x + w - 27, y + h - 27), (x + 27, y + h - 27)]
    m, x0, y0 = tr.mat_na(lambda v: v.poly(inner3), (x - 10, y - 10, x + w + 10, y + h + 10))
    tr.phu(m, x0, y0, GIAY, 1.0)
    tr.nhan(m, x0, y0, "#CDB98C", 0.35, van=1.0)
    # trang trí viền theo bậc
    def trang_tri(v):
        if bac == "than":
            for yy, up in ((y + 16, False), (y + h - 16, True)):
                xx = x + 40
                while xx < x + w - 40:
                    v.poly([(xx, yy), (xx + 22, yy), (xx + 11, yy + (-9 if up else 9))])
                    xx += 30
        if bac in ("quy", "than"):
            for cx_, cy_ in ((x + 16, y + 16), (x + w - 16, y + 16), (x + 16, y + h - 16), (x + w - 16, y + h - 16)):
                v.tron(cx_, cy_, 13)
                v.tron(cx_, cy_, 7, 0)
                v.tron(cx_, cy_, 3)
    m, x0, y0 = tr.mat_na(trang_tri, (x - 10, y - 10, x + w + 10, y + h + 10))
    tr.phu(m, x0, y0, MUC, 1.0)
    # biểu tượng
    bieu_tuong(tr, id_, hanh, bac, x + 160, y + h / 2, 98, hanh2=hanh2)
    # chữ
    chu_vien(tr, ten, x + 290, y + 78, 54, mau=MUC, vien=None, neo="lm")
    for i, line in enumerate(mo_ta):
        chu_vien(tr, line, x + 292, y + 136 + i * 40, 28, mau="#3A3127", vien=None, neo="lm", phong=PHONG_THUONG)
    # nhãn bậc (mộc nhỏ)
    nhan = {"thuong": "THƯỜNG", "quy": "QUÝ", "than": "THẦN"}[bac]
    mau_nhan = {"thuong": "#6D5F45", "quy": CHAM, "than": SON}[bac]
    tw = 30 * len(nhan) * 0.62 + 34
    px, py = x + w - 46 - tw, y - 18
    m, x0, y0 = tr.mat_na(lambda v: v.poly(run([(px, py), (px + tw, py - 2), (px + tw + 2, py + 46), (px - 2, py + 48)], 1.2, 6, 7)), (px - 10, py - 10, px + tw + 10, py + 60))
    tr.phu(m, x0, y0, mau_nhan, 1.0, mep=0.5)
    chu_vien(tr, nhan, px + tw / 2, py + 23, 26, mau=GIAY, vien=None)
    # hàng dưới: ký hiệu hành + tên hành
    hx, hy = x + 316, y + h - 58
    hc = HANH[hanh]
    m, x0, y0 = tr.mat_na(lambda v: v.tron(hx, hy, 24), (hx - 30, hy - 30, hx + 30, hy + 30))
    tr.phu(m, x0, y0, MUC, 1.0)
    m, x0, y0 = tr.mat_na(lambda v: v.tron(hx, hy, 19), (hx - 30, hy - 30, hx + 30, hy + 30))
    tr.phu(m, x0, y0, hc, 1.0)
    if hanh2:
        m, x0, y0 = tr.mat_na(lambda v: v.poly([(hx + math.cos(a) * 19, hy + math.sin(a) * 19) for a in [math.pi * 0.25 + i / 20 * math.pi for i in range(21)]]), (hx - 30, hy - 30, hx + 30, hy + 30))
        tr.phu(m, x0, y0, HANH[hanh2], 1.0)
    G = Glyph()
    ky_hieu_hanh(G, hanh if not hanh2 else "tr", 0, 0, 1.0)
    _in_glyph(tr, G, hx, hy, 11.5, vien=0.12)
    ten_h = "Hành " + TEN_HANH[hanh] + (" + " + TEN_HANH[hanh2] + " · Song Kỹ" if hanh2 else "")
    chu_vien(tr, ten_h, hx + 36, hy, 26, mau="#4A3F31", vien=None, neo="lm", phong=PHONG_DAM)
    if lan:
        chu_vien(tr, lan, x + w - 50, hy, 26, mau="#6D5F45", vien=None, neo="rm")
    if song_ky:
        chu_vien(tr, song_ky, x + w - 50, hy, 26, mau=SON, vien=None, neo="rm")


def mockup(path):
    tr = Tranh(1080, 1920, ss=3, seed=7)
    nen_phong(tr)
    for (x, y, g) in ((640, 1120, 0.4), (668, 1074, -0.5), (614, 1150, 1.1), (300, 1300, 0.2), (820, 1400, -0.3)):
        C.vo_so(tr, x, y, 4.0, g)
    vong_nguoi_choi(tr, 540, 1590, 4.7)
    long_quan(tr, 540, 1590, 4.7, "dung")
    # phủ tối 62% (trận đứng yên)
    import numpy as np
    full = np.ones((1920, 1080), np.float32)
    tr.nhan(full, 0, 0, "#0E0C0A", 0.68)
    tr.quang(540, 440, 520, "#0E0C0A", a=0.5, mu=1.0)

    def tia(v):
        cx, cy = 540, 1434
        for i in range(28):
            a0 = i / 28 * 6.2832
            v.poly([(cx, cy), (cx + math.cos(a0) * 900, cy + math.sin(a0) * 900), (cx + math.cos(a0 + 0.08) * 900, cy + math.sin(a0 + 0.08) * 900)])
    m, x0, y0 = tr.mat_na(tia, (0, 900, 1080, 1920))
    tr.cong(m, x0, y0, NGHE, 0.16)
    # tiêu đề
    def chim_bay(x, y, lat):
        T = Bien(x, y, 3.4, lat)
        H = Hinh(T, 0.0)
        chim_lac(H, 0, 0, 1.6, False)
        H.in_len(tr, nen_giay=True, giay=NGHE)
    sao = sao_poly(540, 330 + 64, 14, 70, 26)
    chu_vien(tr, "Chọn kỹ năng", 540, 418, 80, mau=GIAY, vien=None)
    chu_vien(tr, "Phòng 7 đã sạch · lấy một phép cho lượt này", 540, 492, 30, mau=NGHE, vien=None, phong=PHONG_THUONG)
    for i, xx in enumerate((150, 930)):
        def ln(v, xx=xx):
            v.net([(xx - 90, 418), (xx + 90, 418)], 0, wfn=lambda t: 5 * math.sin(math.pi * t) ** 0.4)
            v.poly([(xx - 12, 418), (xx, 406), (xx + 12, 418), (xx, 430)])
        m, x0, y0 = tr.mat_na(ln, (xx - 100, 395, xx + 100, 440))
        tr.phu(m, x0, y0, NGHE, 1.0)
    the_ky_nang(tr, 100, 590, 880, 288, "thuong", "kim_da_tia", "kim", "Đa Tia",
                ["Thêm 1 tia lao song song phía trước,", "mỗi tia gây ×0,85 sát thương."], lan="Lần 2/3")
    the_ky_nang(tr, 100, 940, 880, 288, "quy", "hoa_lua_lan", "hoa", "Lửa Lan",
                ["Quái đang Cháy chết thì nổ 80% công,", "lan Cháy sang quái trong 24 px."], song_ky="» đủ cặp Dung Nham")
    the_ky_nang(tr, 100, 1290, 880, 288, "than", "sk_thuy_moc", "thuy", "Rừng Ngập Mặn",
                ["Quái đang Chậm trúng đòn bị Trói 0,5 s;", "quái bị Trói nhận thêm 25% sát thương."], hanh2="moc")
    # nút Đổi
    bx, by, bw, bh = 340, 1660, 400, 110
    m, x0, y0 = tr.mat_na(lambda v: v.poly(run([(bx, by), (bx + bw, by), (bx + bw, by + bh), (bx, by + bh)], 1.6, 8, 9)), (bx - 10, by - 10, bx + bw + 30, by + bh + 30))
    tr.phu(m, x0, y0, MUC, 1.0, mep=0.4)
    m, x0, y0 = tr.mat_na(lambda v: v.poly([(bx + 10, by + 10), (bx + bw - 10, by + 10), (bx + bw - 10, by + bh - 10), (bx + 10, by + bh - 10)]), (bx - 10, by - 10, bx + bw + 30, by + bh + 30))
    tr.phu(m, x0, y0, GIAY, 1.0)
    tr.nhan(m, x0, y0, "#CDB98C", 0.35, van=1.0)

    def quay(v):
        from khac import cung, net_poly
        cx, cy = bx + 80, by + bh / 2
        v.net(cung(cx, cy, 24, 0.6, 5.4, 20), 8, 8)
        v.poly([(cx + 24 * math.cos(5.4) - 12, cy + 24 * math.sin(5.4) - 6), (cx + 24 * math.cos(5.4) + 14, cy + 24 * math.sin(5.4) - 14), (cx + 24 * math.cos(5.4) + 6, cy + 24 * math.sin(5.4) + 12)])
    tr.muc(quay, (bx, by, bx + 160, by + bh), a=1.0)
    chu_vien(tr, "Đổi thẻ", bx + 130, by + bh / 2 - 14, 40, mau=MUC, vien=None, neo="lm")
    chu_vien(tr, "còn 1 lượt miễn phí", bx + 130, by + bh / 2 + 26, 24, mau="#6D5F45", vien=None, neo="lm", phong=PHONG_THUONG)
    hud_tran(tr)
    return tr.luu(path)


def bang_bieu_tuong(path):
    cols = 6
    r = 70
    cw, ch = 240, 230
    rows = 6 + 1
    W = 120 + cols * cw
    H = 230 + rows * ch
    tr = Tranh(W, H, ss=3, seed=3)
    chu_vien(tr, "Biểu tượng kỹ năng — sinh bằng luật (khắc gỗ & mực)", 60, 70, 46, mau=MUC, vien=None, neo="lm")
    chu_vien(tr, "đĩa màu hành · chỉ giấy · hình khắc trắng viền mực · vành theo bậc (Thường mực / Quý chàm / Thần nghệ + răng cưa)", 60, 130, 26, mau="#5A4E3C", vien=None, neo="lm", phong=PHONG_THUONG)
    items = list(DANH_SACH) + [(i, h1, "than", t) for (i, h1, h2, t) in SONG_KY]
    h2map = {i: h2 for (i, h1, h2, t) in SONG_KY}
    for n, (id_, hanh, bac, ten) in enumerate(items):
        c, rr = n % cols, n // cols
        cx = 60 + c * cw + cw / 2
        cy = 220 + rr * ch + 90
        bieu_tuong(tr, id_, hanh, bac, cx, cy, r, hanh2=h2map.get(id_))
        chu_vien(tr, ten, cx, cy + r + 46, 26, mau=MUC, vien=None, phong=PHONG_DAM)
    # hàng ký hiệu hành
    rr = rows - 1
    for c, h in enumerate(("kim", "thuy", "moc", "hoa", "tho", "tr")):
        cx = 60 + c * cw + cw / 2
        cy = 220 + rr * ch + 90
        bieu_tuong(tr, h, h, "thuong", cx, cy, r * 0.75)
        chu_vien(tr, TEN_HANH[h], cx, cy + r + 30, 28, mau=MUC, vien=None)
    return tr.luu(path)


if __name__ == "__main__":
    p = os.path.join(OUT, "mockup_the.png")
    im = mockup(p)
    im.resize((360, 640), 1).save(os.path.join(OUT, "xem_nho", "mockup_the_33.png"))
    bang_bieu_tuong(os.path.join(OUT, "bang_bieu_tuong.png"))
    print(p)
