#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""BỘ NƯỚNG PHÒNG Khắc gỗ & Mực HD (luồng D2; docs/06 §0.3, HUONG.md §8, THIET_KE_MAN.md §3.5).

Đọc sơ đồ `assets/data/phong/*.json` (lưới 16 × 26, cùng lược đồ `bao-cao/phong-cach/thiet-ke-man/mau_phong_c1.json`:
`luoi`, tùy chọn `diem_nhan`, `san`, `toi`, `chuong`, `loai`) → mỗi sơ đồ ra thư mục `assets/nen_phong/<id>/`:

  nen.png      lớp NỀN đặc (PNG bảng 256 màu đã giữ cách màu đạn) (sàn, nước, bọt, đá, vách, đạo cụ thấp, bóng, ánh sáng) — 1216 × 2496 px = 304 × 624 px logic
               (phòng 256 × 416 + lề 24 trái/phải, 64 trên, 144 dưới làm phông cảnh), ×4.
  dao_cu.png   tờ ghép các MẢNH đạo cụ cao cần XẾP THEO Y với nhân vật (đỉnh đá, vách, cọc, thuyền...). Mảnh = phần của
               lớp nền (đúng từng pixel) nằm gần chỗ nhân vật đứng được; vẽ đè lên nền, chen giữa nhân vật theo `y_sap`.
  truoc.png    lớp TRƯỚC luôn trên cùng (lá dừa che góc) — chỉ ở ngoài vùng chơi, không bao giờ che đạn.
  trieu.png    (nếu có ô `t`) lớp bãi triều ngập: pha alpha 0..1 theo pha triều; trieu_bot.png = vạch bọt báo trước.
  phong.json   số liệu cho view: vị trí lớp, danh sách mảnh, điểm lửa động, điểm nhấn động.

Đơn vị trong phong.json: px LOGIC tính từ góc trên-trái của PHÒNG (ô (0,0)); texture ×4 nên view đặt scale = `ti_le` (0,25).
Chạy:  python3 tools/sinh_hinh/kgd_phong.py [id ...] [--mau] [--nhanh]
       --ep: nướng lại cả sơ đồ không đổi (mặc định bỏ qua sơ đồ có `bam_nguon` trùng).
       --kiem-tat-dinh [id]: nướng lại một sơ đồ (mặc định c1_06) vào thư mục tạm, so md5 với assets (không ghi gì).
       --mau: nướng thêm 8 sơ đồ mẫu thiết kế màn (mau_phong_c1.json) vào tools/out/nen_phong_mau/ (xem thử, không vào game).
Tất định (seed theo id).
"""
from __future__ import annotations

import glob
import json
import math
import os
import random
import sys
import time
import zlib

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

sys.path.insert(0, os.path.dirname(DIR))   # tools/ (kiem_mau — luật màu đạn dùng chung)

import kg_khung as KK  # noqa: E402
import kgd_canh as C  # noqa: E402
import kgd_dao_cu as D  # noqa: E402
import kgd_dao_cu_c2 as D2  # noqa: E402
import kgd_dao_cu_c3 as D3  # noqa: E402
import kgd_vram as KV  # noqa: E402
from kg_hinh import Hinh  # noqa: E402
from kg_khac import Bien, Tranh, khoi_tron, muot, nhieu_muot, run, tron  # noqa: E402
from kg_mau import CHAM, CHAM_NHAT, GIAY, GIAY_TOI, GO, GO_SANG, MUC, NGHE, NGHE_NHAT, REU, SON, SON_NHAT, TRANG  # noqa: E402

DIR_GAME = os.path.dirname(os.path.dirname(DIR))
DIR_PHONG = os.path.join(DIR_GAME, "assets", "data", "phong")
DIR_RA = os.path.join(DIR_GAME, "assets", "nen_phong")
DIR_OUT = os.path.join(os.path.dirname(DIR), "out")
FILE_MAU = os.path.join(DIR_GAME, "bao-cao", "phong-cach", "thiet-ke-man", "mau_phong_c1.json")

K = 4                      # px texture / px logic
O = 16 * K                 # px texture / ô
GW, GH = 16, 26            # lưới
MX, MT, MB = 24, 64, 144   # lề logic quanh phòng (trái/phải, trên, dưới)
EX, ET, EB = 2, 4, 9       # lề tính theo ô của lưới mở rộng (EX*16 ≥ MX)
W = (GW * 16 + 2 * MX) * K
H = (GH * 16 + MT + MB) * K
OX, OY = MX * K, MT * K    # gốc phòng trong tờ (px)
CAT_X = EX * O - OX        # cột px của lưới mở rộng bị cắt bỏ bên trái

DUNG_DUOC = set(".sbPhB,tn^LTMCzox|")   # ô không phải vách / nước sâu (người, quái đi bộ tới gần được)
LOAI_DONG = set("oxzn=k")               # vật tương tác vẽ bằng sprite động (F), nền ở dưới là sàn
# điểm nhấn đè lên ô `#` được vẽ thành khối riêng (tách khỏi vách mép nếu dính vách)
DN_KHOI = {"mo_neo", "san_ho_vong", "ghenh_ha_bam", "da_hinh_ran", "cot_da", "cot_da_lon", "ghe_lat_up", "thach_nhu",
           "than_thuyen", "mui_thuyen_gay", "lo_ren", "de_ren", "ghenh", "dong_xi", "kien_hang",
           # chương 2 (story-005): khối có hình riêng (kgd_dao_cu_c2) — tên chỉ có trong sơ đồ c2_*, sơ đồ chương 1 không đổi
           "cong_lang_tre", "bui_tre_gia", "goc_da", "lo_gach", "mom_da", "nhu_da_lon", "vach_eo", "tuong_dinh", "mai_ngoi_vo",
           "o_rom", "lua_cao_cot",
           # chương 3 (story-006): khối có hình riêng (kgd_dao_cu_c3) — tên chỉ có trong sơ đồ c3_*
           "goc_set_danh", "bui_duong_xi", "re_cai", "tang_da_rung", "gom_nam", "than_cay_do", "goc_cay_to", "bui_cay_ram", "choi_canh",
           "bo_ruong_c3", "vong_cay_co", "tang_da_am", "re_xoan", "tang_da", "re_cay_quy"}
DN_THUYEN = {"than_thuyen", "mui_thuyen_gay"}
DN_PHANG = {"cau_tau", "cau_da", "bong_ngu_tinh", "xoay_nuoc", "vung_sao_bien", "song_lon", "sap_cho", "tia_sang", "vet_rang",
            "ao_trang", "ruong_trang", "dam_trang", "suong_dam", "cau_tre", "cau_day_dut", "vuc_sau", "dam_lau", "bu_nhin", "mang_da",
            "vach_cao_cao", "be_ho_tinh"}
# Chương 2 (đêm Long Biên, THIET_KE_MAN §4.3): cụm `#` KHÔNG có điểm nhấn phủ → hình theo phòng (bờ rào tre, bụi tre, bờ ruộng, tường
# gạch đổ, tường đình); phòng không ghi → mặc định (hang: thạch nhũ / ghềnh; ngoài trời: ghềnh / cột đá — không bao giờ thân thuyền).
KHOI_C2 = {"c2_01": "rao_bo", "c2_02": "bui_tre", "c2_03": "bo_ruong", "c2_08": "tuong_gach", "c2_11": "tuong_dinh"}
CHU_DE_SAN_C2 = ("vet_cao", "la_tre", "rom", "soi", "gach_vun")
# Chương 3 (Rừng Thiêng, THIET_KE_MAN §4.4): cụm `#` không có điểm nhấn phủ → hình theo phòng (trúc 1 ô ở Rừng Trúc, bờ ruộng ở Ruộng Bậc
# Thang, tảng đá ở Hang Rết / Thác Nhỏ); còn lại gốc cây cổ khoét trong. Chủ đề lớp trang trí sàn dày: lá rụng, cành khô, rêu, sỏi, hạt.
KHOI_C3 = {"c3_07": "bo_ruong_c3", "c3_08": "bui_truc", "c3_phu": "tang_da", "c3_11": "tang_da", "c3_tru": "re_cay_quy",
           "c3_02": "re_cai", "c3_12": "re_xoan"}
# phòng chương 3 có vách mép NHÔ vào phòng là vật riêng (bờ ruộng bậc thang, rễ cái uốn, hành lang rễ ziczac) → tách khỏi vách thành khối
TACH_VACH_C3 = {"c3_02", "c3_07", "c3_12"}
CHU_DE_SAN_C3 = ("la_rung", "canh_kho", "reu", "soi_c3", "hat_rung")
# Chương 3 "giấy lục" (06 §0.2): sau khi nhân sắc giấy chương, tông KHÔNG MÀU (giấy, mực, đá, đất) ánh xạ theo độ sáng Y sang thang
# rêu – lục giấy (mực giữ đậm, giấy thành lục ngà nhạt); màu in có sắc (gỗ, rêu, son, nghệ, chàm nước) giữ nguyên.
LUC_C3_Y = (0.00, 0.10, 0.20, 0.30, 0.40, 0.50, 0.62, 0.75, 0.88, 1.00)
LUC_C3_MAU = ("#10160F", "#1B2719", "#283A25", "#3A5033", "#4D6544", "#627A57", "#7E9472", "#9DAE8E", "#C0CAA9", "#E3E7CB")
# khung cửa trống đồng (px logic phòng, quanh giữa 3 ô D): phần đặc của vat_the/cua_trong.png (kgd_vat_the.ve_cua: trụ ±29,
# đà ±31 ở y −22..−15, mặt trống + vòng sáng tới y +23,7) + lề 1–2 px. Không mảnh xếp theo y nào có alpha trong vùng này.
CUA_NUA_W, CUA_Y0, CUA_Y1 = 32, -23, 24
CUA_Y_SAP = 17             # cửa vẽ TRÊN mảnh hàng 0 (y_sap 16) — F và kgd_xem dùng chung luật này (phong.json › cua.y_sap)
# Tồn M1 (Pixel 3: p99 khung 32,9 ms, PSS 432 MB — chơi thử 3 lượt 4 "nướng lớp đế giấy và lỗ nhạt lá dừa vào nền phòng để bớt lớp vẽ"):
# lá dừa (lớp trước) in THẲNG vào nen.png — lá chỉ nằm ngoài vùng chơi (+6 px) nên nhân vật không bao giờ đi dưới lá, khỏi cần lớp
# Front + shader lỗ nhạt quanh Long Quân; sắc giấy chương của PaperOverlay nhân sẵn vào nền (F tắt lượt nhân giấy toàn màn trên vùng
# phòng khi phong.json › giay_da_nuong). Đặt False để quay về truoc.png riêng.
NUONG_TRUOC = True
GIAY_CHUONG_NHAN = {1: (1.0, 0.985, 0.955), 2: (0.62, 0.62, 0.74), 3: (0.97, 0.99, 0.93)}   # = PaperOverlay.TINTS (F)
# Chương 2 "giấy nhuộm chàm" (06 §0.2; duyệt mỹ thuật 28/10 mục 2): sau khi nhân sắc giấy đêm, tông KHÔNG MÀU (giấy, mực, đá, tre) được
# ánh xạ theo độ sáng Y sang thang chàm–tím than (mực giữ đậm, giấy sáng lên một bậc); màu in có sắc (son, nghệ, chàm nước) giữ nguyên.
CHAM_C2_Y = (0.00, 0.10, 0.20, 0.28, 0.33, 0.40, 0.50, 0.62, 0.80, 1.00)
CHAM_C2_MAU = ("#14111D", "#221C33", "#332B4C", "#463F64", "#555275", "#6E6C8E", "#8D8BAA", "#ADAAC4", "#CFCCDD", "#EDEAF2")
VRAM_VONG = 8              # lượt nén thử ASTC tối đa mỗi phòng (kgd_vram.giu_cach_vram, ~5 s / lượt)
MIEU_TI = 1.6              # am đá Miếu (chơi thử lượt 2: "bàn thờ ~3 ô" → ~4 ô, vừa giữa hai cột đèn; đứng trên mặt trống đồng ~7 ô)


def _seed(s: str) -> int:
    return zlib.crc32(s.encode("utf-8")) & 0x7FFFFFFF


# ---------------------------------------------------------------- lưới

class Luoi:
    def __init__(self, d: dict):
        self.d = d
        self.id = d["id"]
        self.luoi = [list(r) for r in d["luoi"]]
        diem = "bBsh"
        doi = []
        for y in range(GH):
            for x in range(GW):
                if self.luoi[y][x] in "bB":
                    nuoc, ok = 0, True
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if not (0 <= xx < GW and 0 <= yy < GH):
                            ok = False
                            break
                        c = self.luoi[yy][xx]
                        if c == "~":
                            nuoc += 1
                        elif c not in diem:
                            ok = False
                            break
                    if ok and nuoc > 0:
                        doi.append((x, y))
        for (x, y) in doi:
            self.luoi[y][x] = "~"
        self.loai = d.get("loai", "chien_dau")
        self.chuong = int(d.get("chuong", 1))
        self.san = d.get("san", "san_mieu" if self.loai == "mieu" else "cat")
        if self.san == "da_ghenh":
            self.san = "san_mieu"
        self.toi = float(d.get("toi", 1.0))
        self.diem_nhan = list(d.get("diem_nhan", []))
        # lưới mở rộng: lề trái/phải lặp ô biên, lề trên = biển (chương 1), lề dưới = bãi (phông cảnh)
        hang = []
        for y in range(-ET, GH + EB):
            row = []
            for x in range(-EX, GW + EX):
                row.append(self._o_mo_rong(x, y))
            hang.append(row)
        self.mr = hang

    def o(self, x: int, y: int) -> str:
        if 0 <= x < GW and 0 <= y < GH:
            return self.luoi[y][x]
        return self.mr[y + ET][x + EX]

    def _o_mo_rong(self, x, y):
        if 0 <= x < GW and 0 <= y < GH:
            return self.luoi[y][x]
        hang = self.san == "hang"
        if y < 0:
            if hang or self.chuong in (2, 3):
                return "#"      # chương 2 / 3: lề trên là bờ đất / vách / rừng (không có biển)
            return "~"
        if y >= GH:
            # lề dưới: giữa là bãi cát phông cảnh ('_'), hai bên lặp vách
            xx = min(GW - 1, max(0, x))
            if 1 <= x <= GW - 2 and not hang:
                return "_"
            return "#" if self.luoi[GH - 1][xx] != "~" else "~"
        xx = 0 if x < 0 else GW - 1
        c = self.luoi[y][xx]
        if self.loai == "mieu" and c == "#":
            return "~"   # Miếu Bà ven biển: sóng vỗ hai bên (THIET_KE_MAN §3.8)
        return "~" if c == "~" else "#"

    def mat_na_o(self, pred) -> np.ndarray:
        """Mặt nạ cứng theo ô (cỡ tờ) cho các ô thoả pred(ký tự)."""
        a = np.array([[1.0 if pred(c) else 0.0 for c in row] for row in self.mr], np.float32)
        big = np.kron(a, np.ones((O, O), np.float32))
        return np.ascontiguousarray(big[:, CAT_X:CAT_X + W])

    def o_px(self, x: float, y: float) -> tuple[float, float]:
        return (OX + x * O, OY + y * O)


def cum(mask_o: np.ndarray):
    """Thành phần liên thông 4 hướng trên lưới ô (mảng bool cỡ lưới mở rộng)."""
    lab, n = ndimage.label(mask_o)
    return lab, n


# ---------------------------------------------------------------- bộ nướng

class Nuong:
    def __init__(self, d: dict, nhanh: bool = False):
        self.L = Luoi(d)
        self.id = self.L.id
        self.seed = _seed(self.id)
        self.rnd = random.Random(self.seed)
        self.nhanh = nhanh
        from kg_mau import CHUONG
        giay = CHUONG.get(self.L.chuong, CHUONG[1])["giay"]
        self.tr = Tranh(W, H, ss=2, seed=self.seed % 997 + 3, giay=giay, toi_mep=0.12)
        self.n_lo = nhieu_muot(H, W, 24, self.seed + 1)
        # lớp xếp theo y: nhãn hàng + độ phủ
        self.hang = np.full((H, W), -99, np.int16)
        self.phu = np.zeros((H, W), np.float32)
        self.sang = np.zeros((H, W), np.float32)   # vùng được chiếu sáng (cho phòng tối)
        self.lua: list[dict] = []
        self.dong: list[dict] = []
        self.truoc = Tranh(W, H, ss=2, seed=self.seed % 991 + 5, giay=None, toi_mep=0.0)
        self.ghi_chu: list[str] = []
        self.den_c2: list[tuple] = []      # chương 2: nguồn sáng (x, y, r, màu) in thành vòng đồng tâm (_vong_in_c2)
        self.dn_tu_sinh = self._tu_diem_nhan()

    def _tu_diem_nhan(self) -> list[dict]:
        """Sơ đồ chưa có điểm nhấn chính (vd. c0_huong_dan) → sinh theo seed (06 §0.3 'mỗi phòng một điểm nhấn lớn'):
        cụm `#` trong lòng phòng lớn nhất → cột đá biển lớn khắc sóng Đông Sơn; thêm vết răng Ngư Tinh cày trên cát ở
        vùng sàn trống rộng nhất nửa trên (trang trí thấp, không viền). Ghi vào phong.json › diem_nhan_tu_sinh."""
        L = self.L
        if any(d.get("chinh") for d in L.diem_nhan) or L.loai == "mieu":
            return []
        them: list[dict] = []
        arr = np.array([[c == "#" for c in row] for row in L.luoi])
        lab, n = ndimage.label(arr)
        bien = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        tot = None
        for k in range(1, n + 1):
            if k in bien:
                continue
            ys, xs = np.nonzero(lab == k)
            if len(xs) >= 2 and (tot is None or len(xs) > tot[0]):
                tot = (len(xs), int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1))
        if tot is not None:
            them.append({"loai": "cot_da_lon", "x": tot[1], "y": tot[2], "w": tot[3], "h": tot[4], "chinh": True, "tu_sinh": True})
        if L.san in ("cat", "san_mieu"):
            rnd = random.Random(self.seed + 7)
            ung = []
            for y in range(2, 11):
                for x in range(1, GW - 4):
                    if all(L.luoi[yy][xx] in ".sb" for yy in range(y, y + 3) for xx in range(x, x + 4)):
                        ung.append((x, y))
            if ung:
                x, y = rnd.choice(ung)
                them.append({"loai": "vet_rang", "x": x, "y": y, "w": 4, "h": 3, "tu_sinh": True})
        L.diem_nhan = L.diem_nhan + them
        if them:
            self.ghi_chu.append("điểm nhấn tự sinh: " + ", ".join(f"{d['loai']} ({d['x']},{d['y']} {d['w']}×{d['h']})" for d in them))
        return them

    # ---- tiện ích toạ độ
    def P(self, x, y):
        return self.L.o_px(x, y)

    def mem_o(self, pred, sigma=10.0, bien=0.25, muc=0.5):
        return C.mem(self.L.mat_na_o(pred), sigma, self.n_lo, bien, muc)

    # ---- nhãn xếp theo y cho một khối có chân là tập ô `cells` (toạ độ phòng)
    def gan_hang(self, S: np.ndarray, cells: list[tuple[int, int]], nang: int):
        if not cells:
            return
        cols: dict[int, list[int]] = {}
        for (x, y) in cells:
            cols.setdefault(x, []).append(y)
        ks = sorted(cols)
        ys, xs = np.nonzero(S > 0.02)
        if len(xs) == 0:
            return
        cx = np.floor((xs - OX) / O).astype(int)
        # cột không có ô → cột gần nhất có ô
        arr = np.array(ks)
        idx = np.searchsorted(arr, cx)
        idx = np.clip(idx, 0, len(arr) - 1)
        alt = np.clip(idx - 1, 0, len(arr) - 1)
        pick = np.where(np.abs(arr[alt] - cx) < np.abs(arr[idx] - cx), arr[alt], arr[idx])
        r_est = np.floor((ys + nang - OY) / O).astype(int)
        lab = np.empty_like(r_est)
        for c in ks:
            rows = np.array(sorted(cols[c]))
            sel = pick == c
            if not sel.any():
                continue
            re = r_est[sel]
            j = np.searchsorted(rows, re, side="right") - 1
            lab[sel] = np.where(j >= 0, rows[np.clip(j, 0, len(rows) - 1)], rows[0])
        self.hang[ys, xs] = lab
        self.phu[ys, xs] = np.maximum(self.phu[ys, xs], np.clip(S[ys, xs], 0, 1))

    def gan_hang_mot(self, S: np.ndarray, hang: int):
        sel = S > 0.02
        self.hang[sel] = hang
        self.phu[sel] = np.maximum(self.phu[sel], np.clip(S[sel], 0, 1))

    def ve_lop(self, fn, hang=None, cells=None, nang=0, bong=True, bong_dx=18, bong_dy=12):
        """Vẽ đạo cụ vector lên lớp trong suốt riêng → bóng gạch → ghép lên nền → gán nhãn xếp theo y."""
        lop = getattr(self, "_lop", None)
        if lop is None:
            lop = self._lop = Tranh(W, H, ss=2, seed=self.seed % 89 + 7, giay=None, toi_mep=0.0)
        lop.img[:] = 0
        lop.a[:] = 0
        fn(lop)
        a = lop.a.copy()
        if a.max() <= 0:
            return a
        if bong:
            sh = np.clip(C.dich(a, bong_dx, bong_dy, lap=False) - a, 0, 1)
            C.in_vung(self.tr, C.mem(sh, 2.0) * C.van_gach(H, W, 7.0, 2.4, seed=3), MUC, 0.6, mep=0.3, lo=0.3)
        al = a[..., None]
        self.tr.img = self.tr.img * (1 - al) + lop.img * al
        if hang is not None:
            self.gan_hang_mot(a, hang)
        elif cells is not None:
            self.gan_hang(a, cells, nang)
        return a

    # ------------------------------------------------------------ các bước
    def nuong(self):
        t0 = time.time()
        L = self.L
        san = L.san
        # mặt nạ cơ bản
        m_vach_o = L.mat_na_o(lambda c: c in "#D")
        # mép nước HỮU CƠ (bờ lượn theo seed, không chữ nhật bo góc — review GĐMT lượt 1 C1/C4)
        m_sau = C.huu_co(L.mat_na_o(lambda c: c == "~"), self.seed + 501, 34.0, 22.0, 6.0)
        # nước nông: vũng HỮU CƠ (chơi thử lượt 1: "ô xanh nhạt bậc thang, lỗ hổng một ô, viền bóng mờ") — lấp lỗ một ô (đạo cụ đứng
        # giữa vũng: vẽ như đứng trong nước), bo tròn mạnh theo bậc thang ô rồi mới đẩy mép theo nhiễu
        m_nong = C.huu_co(self._mat_na_nong(), self.seed + 502, 30.0, 12.0, 4.0)
        m_trieu = C.huu_co(L.mat_na_o(lambda c: c == "t"), self.seed + 503, 18.0, 12.0, 4.0)
        if L.chuong == 3:
            m_trieu = np.zeros_like(m_trieu)       # chương 3: `t` là ĐẤT RỄ (rễ trồi — sprite vat_the/c3_re_troi.png), không phải bãi triều
        m_san = np.clip(1 - m_sau, 0, 1)
        self.m_sau, self.m_nong, self.m_trieu = m_sau, m_nong, m_trieu
        # 1. sàn
        if L.chuong == 3:
            self._san_c3(m_san)
        elif san in ("cat",):
            C.in_cat(self.tr, m_san, self.seed + 2)
        elif san == "hang":
            C.in_vung(self.tr, m_san, GIAY_TOI, 0.9, van=0.5)
            C.in_san_da(self.tr, m_san, self.seed + 2, 130.0, toi=True)
        elif san == "tro":
            C.in_vung(self.tr, m_san, GIAY_TOI, 0.85, van=0.5)
            C.in_vung(self.tr, m_san, MUC, 0.08, van=0.5)
            # Review chéo M2 (c1_12, phòng tinh anh nhiều đạn): đá cuội viền mực dày chỉ giữ quanh vách / lò / đe / xỉ; vùng đi lại là
            # bản nhạt (khe giấy tối, ít phiến) — THIET_KE_MAN §3.5 "60% sàn sáng vừa, tương phản thấp để đạn nổi".
            gan = L.mat_na_o(lambda c: c in "#D")
            for d in L.diem_nhan:
                if d.get("loai") in ("lo_ren", "de_ren", "dong_xi"):
                    a_, b_ = self.P(d["x"], d["y"])
                    gan[int(b_):int(b_ + d.get("h", 1) * O), int(a_):int(a_ + d.get("w", 1) * O)] = 1.0
            gan = np.clip(ndimage.distance_transform_edt(gan < 0.5) < 0.9 * O, 0, 1).astype(np.float32)
            gan = C.mem(gan, 12.0, self.n_lo, 0.5)
            C.in_san_da(self.tr, m_san * gan, self.seed + 2, 120.0)
            C.in_san_da(self.tr, m_san * (1 - gan), self.seed + 2, 120.0, nhat=True)
        elif san in ("san_mieu", "mieu"):
            C.in_cat(self.tr, m_san, self.seed + 2, 0.5)
            self._san_mieu()
        else:
            C.in_cat(self.tr, m_san, self.seed + 2)
        if L.chuong == 2:
            self._san_c2(m_san)
        # bãi triều khô: cát ướt + gợn
        if m_trieu.max() > 0:
            # bãi triều khô: mảng giấy ố mép cứng + chấm in (không vân loang mép mờ — review M1)
            mt = np.clip((m_trieu - 0.5) * 4 + 0.5, 0, 1)
            C.in_vung(self.tr, mt, GIAY_TOI, 0.45)
            C.in_vung(self.tr, C.cham_in(self.tr, mt, self.seed + 23, 12.0, 1.1, 2.0), MUC, 0.32, lo=0.25)
            self._gon_trieu(m_trieu)
        # lề dưới: bãi phông cảnh
        self._le_duoi()
        # 2. nước
        if m_nong.max() > 0:
            C.in_nuoc_nong(self.tr, m_nong, self.seed + 4, bo=True)
        if m_sau.max() > 0 and self._la_vuc():
            self._vuc(m_sau)
        elif m_sau.max() > 0:
            C.in_nuoc(self.tr, m_sau, self.seed + 5, sau=True, xa_tren=(0, OY + 2 * O))
            self._duoi_nuoc(m_sau)
        # 3. trang trí sàn thấp (không viền, tương phản thấp)
        self._trang_tri_san()
        # 4. nhím biển / than hồng `^`
        for (x, y) in self._cac_o("^"):
            cx, cy = self.P(x + 0.5, y + 0.55)
            if san == "tro":
                D.than_hong(self.tr, cx, cy, K, self.seed + x * 31 + y)
            elif L.chuong == 3:
                D3.bui_gai(self.tr, cx, cy + 0.3 * O, K, self.seed + x * 31 + y)      # chương 3: bụi gai móc (THIET_KE_MAN §4.1)
            elif L.chuong == 2:
                # chương 2: `^` = cỏ lau gai (ngoài trời) / măng đá nhọn (hang) — THIET_KE_MAN §4.1
                (D2.mang_da if san == "hang" else D2.bui_lau)(self.tr, cx, cy + 0.3 * O, K, self.seed + x * 31 + y)
            else:
                D.nhim_bien(self.tr, cx, cy, K, self.seed + x * 31 + y)
        # 5. điểm nhấn thấp (cầu đá, cầu tàu, thuyền thúng, ngọc trai)
        self._diem_nhan_thap()
        # 5b. bờ đá quanh hồ trong phòng (đá dẹt nửa chìm phía NƯỚC — không thành vật cản giả trên cát)
        self._bo_da_ho()
        # 5c. điểm nhấn sàn lớn tự sinh + đạo cụ rải theo seed (06 §0.3; review lượt 1: phòng trống, đạo cụ nhỏ)
        self._diem_nhan_san()
        self._dao_cu_rai()
        self._xac_ben_ho()
        self._trang_tri_day(getattr(self, "_o_san", []))   # sau điểm nhấn sàn tự sinh để tránh đúng chỗ của nó
        # 6. bọt bờ (sau nước + cầu); nước nông đã có mép bọt mảnh riêng (in_nuoc_nong)
        if m_sau.max() > 0 and self._la_vuc():
            pass
        elif m_sau.max() > 0 and L.chuong in (2, 3):
            # bờ ao / ruộng / đầm đêm: dải bùn ướt hẹp + bọt mảnh (không phải sóng biển vỗ)
            C.in_bot_bo(self.tr, m_sau, self.seed + 6, day=12.0, ink=0.8)
        elif m_sau.max() > 0:
            C.in_bot_bo(self.tr, m_sau, self.seed + 6)
        # 7. vách mép phòng và khối trong phòng
        self._vach(m_vach_o)
        for d in self._dn("vach_da_lo"):
            self._vach_lo(d)
        self._khoi_trong()
        if L.chuong == 2:
            self._sau_vach_c2()
        if L.chuong == 3:
            self._sau_vach_c3()
        self._mieu()
        self._dang_day()
        # 8. cọc đáy, đạo cụ cao khác
        self._coc_day()
        self._coc_luoi()
        self._dao_cu_le()
        # 9. ánh sáng
        self._anh_sang()
        # 10. lớp trước (lá dừa)
        self._lop_truoc()
        self.thoi_gian = time.time() - t0

    def _mat_na_nong(self) -> np.ndarray:
        """Ô `,` + ô đi được (không vách/nước sâu) bị nước nông bao ≥ 3 phía (lỗ một ô giữa vũng)."""
        L = self.L
        them = set()
        for y in range(GH):
            for x in range(GW):
                c = L.luoi[y][x]
                if c == "," or c in "#D~":
                    continue
                k = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                        if 0 <= x + dx < GW and 0 <= y + dy < GH and L.luoi[y + dy][x + dx] == ",")
                if k >= 3:
                    them.add((x, y))
        m = L.mat_na_o(lambda c: c == ",")
        for (x, y) in them:
            a, b = self.P(x, y)
            m[int(b):int(b + O), int(a):int(a + O)] = 1.0
        return m

    def _cac_o(self, ch: str):
        return [(x, y) for y in range(GH) for x in range(GW) if self.L.luoi[y][x] == ch]

    # ---- sàn đặc biệt
    def _san_mieu(self):
        """Sân Miếu: lát đá phiến quanh bàn thờ (khối M), cát ngoài rìa."""
        cells = self._cac_o("M")
        if not cells:
            return
        x0 = min(c[0] for c in cells) - 3
        x1 = max(c[0] for c in cells) + 4
        y0 = min(c[1] for c in cells) - 2
        y1 = max(c[1] for c in cells) + 6
        m = np.zeros((H, W), np.float32)
        a, b = self.P(x0, y0)
        c, d = self.P(x1, y1)
        m[int(b):int(d), int(a):int(c)] = 1
        m = C.mem(m, 14.0, self.n_lo, 0.4)
        C.in_san_da(self.tr, m, self.seed + 9, 90.0)
        # Chơi thử lượt 2 (GĐMT): "bàn thờ Miếu chỉ ~3 ô" → MẶT TRỐNG ĐỒNG lớn (≈ 7 ô đường kính) lát giữa sân làm tâm hòn đảo,
        # am đá đứng trên trống (cột đèn đá đứng trên vành trống). Nằm bẹp trên sàn: đi qua được, không thêm luật.
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        tx, ty = self.P((min(xs) + max(xs) + 1) / 2, (min(ys) + max(ys) + 1) / 2 + 0.2)
        D.mat_trong(self.tr, tx, ty, 3.5 * O, sang=0.25, quang=False)
        self.ghi_chu.append("Miếu: mặt trống đồng r 3,5 ô dưới bàn thờ")
        # lối đá dẫn từ P lên bàn thờ
        P = self._cac_o("P")
        if P:
            px, py = P[0]
            m2 = np.zeros((H, W), np.float32)
            a, b = self.P(px - 0.6, y1)
            c, d = self.P(px + 1.6, py + 0.6)
            m2[int(b):int(d), int(a):int(c)] = 1
            C.in_san_da(self.tr, C.mem(m2, 10.0, self.n_lo, 0.4), self.seed + 10, 70.0)

    def _gon_trieu(self, m):
        rnd = random.Random(self.seed + 21)
        ys, xs = np.nonzero(m > 0.6)

        def f(v):
            for _ in range(int(len(xs) / 2200)):
                i = rnd.randrange(len(xs))
                x, y = float(xs[i]), float(ys[i])
                L = rnd.uniform(30, 70)
                v.net([(x, y), (x + L * 0.5, y + rnd.uniform(-5, 5)), (x + L, y)], 0, wfn=lambda t: 2.4 * math.sin(math.pi * t))
        gm = C.ve_ca_to(self.tr, f, 2)
        C.in_vung(self.tr, gm * m, MUC, 0.35, mep=0.2)

    def _duoi_nuoc(self, m_sau):
        """Dưới nước (chỉ hình): đá ngầm mực mờ, san hô gần bờ, rong. Rải theo seed vào vùng nước xa mép."""
        rnd = random.Random(self.seed + 31)
        d_in = ndimage.distance_transform_edt(m_sau > 0.5)
        ys, xs = np.nonzero((d_in > 30) & (d_in < 160))
        if len(xs) == 0:
            return
        n = min(10, int(len(xs) / 60000) + 2)
        for i in range(n):
            j = rnd.randrange(len(xs))
            x, y = float(xs[j]), float(ys[j])
            if rnd.random() < 0.55 and self.L.chuong not in (2, 3):      # chương 2: ao / đầm đêm — chỉ đá ngầm, không san hô
                D.san_ho(self.tr, x, y, 3.2, self.seed + i, vien=0.6)
            else:
                P = khoi_tron(x, y, rnd.uniform(18, 34), rnd.uniform(10, 18), 9, 0.35, self.seed + i)
                self.tr.muc(lambda v, P=P: v.poly(P), D._bb(P, 6), a=0.35, lo=0.4)

    def _trang_tri_san(self):
        """Sao biển, vỏ ốc, rong, dấu chân: không viền, in mờ, dồn ra mép (sàn giữa giữ thưa)."""
        if self.L.chuong == 2:
            self._trang_tri_san_c2()
            return
        if self.L.chuong == 3:
            self._trang_tri_san_c3()
            return
        if self.L.san not in ("cat", "san_mieu", "mieu"):
            return
        rnd = random.Random(self.seed + 41)
        o_san = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if self.L.luoi[y][x] in ".sb"]
        if not o_san:
            return
        # ưu tiên ô sát vách / nước
        def sat_mep(c):
            x, y = c
            return any(self.L.o(x + dx, y + dy) in "#~" for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        mep = [c for c in o_san if sat_mep(c)]
        for i in range(12):
            x, y = rnd.choice(mep or o_san)
            cx, cy = self.P(x + rnd.uniform(0.2, 0.8), y + rnd.uniform(0.2, 0.8))
            r = rnd.random()
            if r < 0.45:
                D.sao_bien(self.tr, cx, cy, 3.4, rnd.uniform(-1, 1))
            elif r < 0.75:
                D.vo_oc(self.tr, cx, cy, 3.6, rnd.uniform(0, 6))
            else:
                D.rong_bien(self.tr, cx, cy, 3.4, self.seed + i)
        self._chi_tiet_san(rnd, o_san, mep)
        self._o_san = o_san
        P = self._cac_o("P")
        if P:
            px, py = P[0]
            pts = []
            for i in range(5):
                cx, cy = self.P(px + 0.5 + math.sin(i * 1.3) * 0.12, py + 1.6 - i * 0.75)
                pts.append((cx, cy))
            D.dau_chan(self.tr, pts, K)

    def _chi_tiet_san(self, rnd, o_san, mep):
        """Chi tiết sàn MẬT ĐỘ THẤP, TƯƠNG PHẢN THẤP (60% sàn sáng để đạn nổi — THIET_KE_MAN §3.5): mảnh vỏ sò, sỏi, vết chân
        chim, cỏ biển sát vách. Rải cách nhau ≥ 3 ô (không thành mảng), mực ≤ 0,3, không viền."""
        chon: list[tuple[int, int]] = []
        ung = o_san[:]
        rnd.shuffle(ung)
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 16:
                break

        def f(v):
            for i, (x, y) in enumerate(chon):
                cx, cy = self.P(x + rnd.uniform(0.2, 0.8), y + rnd.uniform(0.2, 0.8))
                k = i % 4
                if k == 0:      # mảnh vỏ sò quạt: 4 gân
                    g = rnd.uniform(0, 6.28)
                    for j in range(4):
                        a = g + (j - 1.5) * 0.32
                        v.net([(cx, cy), (cx + math.cos(a) * 13, cy + math.sin(a) * 13)], 2.6, 0.8)
                elif k == 1:    # cụm sỏi
                    for _ in range(rnd.randint(3, 5)):
                        v.elip(cx + rnd.uniform(-12, 12), cy + rnd.uniform(-6, 6), rnd.uniform(2.5, 4.5), rnd.uniform(1.8, 3.0))
                elif k == 2:    # vết chân chim (2–3 dấu ba ngón)
                    g = rnd.uniform(0, 6.28)
                    for j in range(3):
                        bx, by = cx + math.cos(g) * j * 18, cy + math.sin(g) * j * 18 + (j % 2) * 6
                        for d in (-0.5, 0.0, 0.5):
                            a = g + math.pi + d
                            v.net([(bx, by), (bx + math.cos(a) * 8, by + math.sin(a) * 8)], 1.8, 0.6)
                else:           # rãnh gió cát ngắn
                    L = rnd.uniform(26, 44)
                    v.net([(cx - L / 2, cy), (cx, cy - 3), (cx + L / 2, cy)], 0, wfn=lambda t: 1.8 * math.sin(math.pi * t) ** 0.7)
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.28, mep=0.2, lo=0.3)
        # cỏ biển sát vách (bụi 5 lá mực nhạt, chỉ ô sàn giáp vách)
        sat_vach = [c for c in mep if any(self.L.o(c[0] + dx, c[1]) == "#" for dx in (-1, 1))]
        rnd.shuffle(sat_vach)
        m = np.zeros((H, W), np.float32)
        for (x, y) in sat_vach[:6]:
            q = np.zeros((H, W), np.float32)
            cx0, cy0 = self.P(x + 0.5, y + 0.5)
            q[int(cy0) - 28:int(cy0) + 28, int(cx0) - 30:int(cx0) + 30] = 1
            m = np.maximum(m, q)
        if m.max() > 0:
            C.co_muc(self.tr, m, self.seed + 43, mat_do=3.0, a=0.32)

    # mỗi phòng một "câu" trên sàn (THIET_KE_MAN: mỗi phòng một câu) — mô-típ trội của lớp trang trí dày, chọn theo seed
    CHU_DE_SAN = ("vet_cua", "vo_vun", "rong_kho", "go_vun", "xuong_vun")

    def _trang_tri_day(self, o_san):
        """Lớp trang trí sàn MẬT ĐỘ CAO, TƯƠNG PHẢN THẤP (review M1: giữa phòng chỉ là cát trơn, các phòng giống nhau ở 33%):
        40–70 nét mực nhạt (≤ 0,3, như lớp chi tiết thưa) rải đều lưới so le trên ô sàn, mô-típ trội theo chủ đề phòng (vết cua bò, mảnh vỏ vụn,
        rong khô, dăm gỗ, xương cá nhỏ) + 1/3 mô-típ phụ. Không viền khép, không bóng ("có viền = có luật"). Tránh LÀN ĐẠN
        CHÍNH (cột P ±1 tới cửa) và 1 ô quanh P / điểm nhấn để đạn và nhân vật nổi; mực nhạt nên ΔE với lõi đạn giữ nguyên
        (bảng màu nền vẫn qua `bang_giu_cach_dan`)."""
        L = self.L
        if L.loai not in ("chien_dau", "phu") or not o_san:
            return
        rnd = random.Random(self.seed + 47)
        # sơ đồ ghi `chu_de_san` thì theo sơ đồ (G); không thì theo số thứ tự phòng (c1_01..c1_09 lần lượt khác nhau), cuối cùng theo seed
        so = "".join(ch for ch in self.id.rsplit("_", 1)[-1] if ch.isdigit())
        chu_de = str(L.d.get("chu_de_san", ""))
        ds_chu_de = CHU_DE_SAN_C2 if L.chuong == 2 else (CHU_DE_SAN_C3 if L.chuong == 3 else self.CHU_DE_SAN)
        if chu_de not in ds_chu_de:
            chu_de = ds_chu_de[(int(so) if so else self.seed) % len(ds_chu_de)]
        self.chu_de_san = chu_de
        cam = set(getattr(self, "_o_dn_san", set()))
        for d in L.diem_nhan:
            for yy in range(d["y"] - 1, d["y"] + d.get("h", 1) + 1):
                for xx in range(d["x"] - 1, d["x"] + d.get("w", 1) + 1):
                    cam.add((xx, yy))
        P = self._cac_o("P")
        lan = set()
        if P:
            px, py = P[0]
            for yy in range(0, GH):
                for xx in range(px - 1, px + 2):
                    lan.add((xx, yy))
            for yy in range(py - 1, py + 2):
                for xx in range(px - 1, px + 2):
                    cam.add((xx, yy))
        ung = [c for c in o_san if c not in cam and c not in lan and self.L.luoi[c[1]][c[0]] == "."]
        if not ung:
            return
        # lưới so le 2 ô: đều khắp phòng (không dồn mép như lớp chi tiết thưa)
        chon = [c for c in ung if (c[0] + 2 * (c[1] % 2)) % 3 == 0 and c[1] % 2 == 0] + \
               [c for c in ung if (c[0] + 1) % 3 == 0 and c[1] % 2 == 1]
        rnd.shuffle(chon)
        chon = chon[:70]
        loai = list(ds_chu_de)

        def mot(v, kind, cx, cy):
            g = rnd.uniform(0, 6.28)
            if kind in CHU_DE_SAN_C2:
                self._net_san_c2(v, rnd, kind, cx, cy, g)
            elif kind in CHU_DE_SAN_C3:
                self._net_san_c3(v, rnd, kind, cx, cy, g)
            elif kind == "vet_cua":      # vết cua bò: hai hàng chấm cặp đôi lượn
                L_ = rnd.uniform(40, 70)
                for j in range(7):
                    t = j / 6
                    x = cx + math.cos(g) * (t - 0.5) * L_
                    y = cy + math.sin(g) * (t - 0.5) * L_ + math.sin(t * 6) * 3
                    nx, ny = -math.sin(g), math.cos(g)
                    v.tron(x + nx * 5, y + ny * 5, 1.5)
                    v.tron(x - nx * 5, y - ny * 5, 1.5)
            elif kind == "vo_vun":     # mảnh vỏ vụn: 3–4 cung ngắn
                for _ in range(rnd.randint(3, 4)):
                    x, y, r = cx + rnd.uniform(-14, 14), cy + rnd.uniform(-8, 8), rnd.uniform(4, 6.5)
                    a0 = rnd.uniform(0, 6.28)
                    v.net([(x + math.cos(a0 + t * 2.2) * r, y + math.sin(a0 + t * 2.2) * r * 0.7) for t in (0, 0.25, 0.5, 0.75, 1.0)], 1.8, 1.0)
            elif kind == "rong_kho":   # rong khô: 2–3 sợi cong
                for _ in range(rnd.randint(2, 3)):
                    L_ = rnd.uniform(18, 32)
                    a = g + rnd.uniform(-0.5, 0.5)
                    x, y = cx + rnd.uniform(-6, 6), cy + rnd.uniform(-4, 4)
                    v.net([(x + math.cos(a) * L_ * t + math.sin(t * 5) * 3, y + math.sin(a) * L_ * t) for t in (0, 0.33, 0.66, 1.0)],
                          1.9, 0.5)
            elif kind == "go_vun":     # dăm gỗ: thanh mảnh + vân dọc
                L_ = rnd.uniform(22, 36)
                dx, dy = math.cos(g) * L_ / 2, math.sin(g) * L_ / 2
                v.net([(cx - dx, cy - dy), (cx + dx, cy + dy)], 3.0, 1.6)
                v.net([(cx - dx * 0.6 + 3, cy - dy * 0.6 + 3), (cx + dx * 0.5 + 3, cy + dy * 0.5 + 3)], 1.0, 1.0)
            else:                      # xương cá nhỏ: sống + 4 cặp gai
                L_ = rnd.uniform(26, 38)
                dx, dy = math.cos(g), math.sin(g)
                v.net([(cx - dx * L_ / 2, cy - dy * L_ / 2), (cx + dx * L_ / 2, cy + dy * L_ / 2)], 1.8, 1.2)
                for j in range(4):
                    t = (j + 0.5) / 4 - 0.5
                    bx, by = cx + dx * L_ * t, cy + dy * L_ * t
                    for sg in (-1, 1):
                        v.net([(bx, by), (bx - dx * 4 + sg * -dy * 7, by - dy * 4 + sg * dx * 7)], 1.3, 0.6)

        def f(v):
            for i, (x, y) in enumerate(chon):
                cx, cy = self.P(x + rnd.uniform(0.15, 0.85), y + rnd.uniform(0.15, 0.85))
                kind = chu_de if rnd.random() < 0.68 else rnd.choice(loai)
                mot(v, kind, cx, cy)
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.3, mep=0.2, lo=0.3)
        self.ghi_chu.append(f"chủ đề sàn: {chu_de} ({len(chon)} nét)")

    def _le_duoi(self):
        """Lề dưới (phông cảnh, không có luật): bãi cát tiếp phòng, vũng triều, đá, thuyền úp, rổ cá."""
        m = self.L.mat_na_o(lambda c: c == "_")
        if m.max() <= 0:
            return
        m = C.mem(m, 12.0, self.n_lo, 0.4)
        if self.L.chuong == 3:
            self._le_duoi_c3(m)
            return
        C.in_cat(self.tr, m, self.seed + 51, 0.8)
        if self.L.chuong == 2:
            self._le_duoi_c2(m)
            return
        rnd = random.Random(self.seed + 52)
        y0 = OY + (GH + 1.6) * O
        cx = OX + rnd.uniform(3, 6) * O if rnd.random() < 0.5 else OX + rnd.uniform(10, 13) * O
        D.vung_trieu(self.tr, cx, y0 + rnd.uniform(0.6, 1.4) * O, rnd.uniform(70, 100), rnd.uniform(34, 46), self.seed % 50)
        for i in range(3):
            x = OX + rnd.uniform(1, 15) * O
            y = OY + (GH + rnd.uniform(0.6, 4.5)) * O
            D.da_nho(self.tr, x, y, rnd.uniform(22, 40), rnd.uniform(14, 22), self.seed + 60 + i, cao=12)
        for i in range(3):
            x = OX + rnd.uniform(1, 15) * O
            y = OY + (GH + rnd.uniform(0.5, 4.0)) * O
            D.sao_bien(self.tr, x, y, 3.4, rnd.uniform(-1, 1))

    # ---- điểm nhấn
    def _dn(self, loai):
        return [d for d in self.L.diem_nhan if d.get("loai") == loai]

    def _diem_nhan_thap(self):
        L = self.L
        for d in self._dn("cau_da"):
            self._cau_da(d)
        for d in self._dn("cau_tau"):
            self._cau_tau(d)
        for d in self._dn("thuyen_thung"):
            cx, cy = self.P(d["x"] + d.get("w", 2) / 2, d["y"] + d.get("h", 2) / 2)
            D.thuyen_thung(self.tr, cx, cy, K * 1.1, self.seed + d["x"])
        co_so_z = bool(self._cac_o("z"))
        for d in self._dn("dam_ngoc_trai"):
            cx, cy = self.P(d["x"] + d.get("w", 2) / 2, d["y"] + d.get("h", 2) / 2 + 0.2)
            if co_so_z:
                # Review chéo M2 (c1_11 "Hai Hồ"): phòng đã có sò tai tượng tương tác (ô `z`, sprite của F) thì con trai ngọc vẽ
                # vào nền là con trai THỨ HAI và lặp c1_02 → đầm thành chỗ thuyền bị kéo chìm: mỏ neo gãy xích + san hô son.
                D.mo_neo(self.tr, cx, cy - 4 * K, K * 1.7, 0.5)
                rnd = random.Random(self.seed + 677)
                for i in range(3):
                    D.san_ho(self.tr, cx + rnd.uniform(-1.1, 1.1) * O, cy + rnd.uniform(0.4, 1.3) * O, 3.0, self.seed + 678 + i, vien=0.6)
                self.ghi_chu.append("đầm: mỏ neo chìm (phòng đã có sò tai tượng `z`)")
                continue
            D.ngoc_trai(self.tr, cx, cy, K * 1.25)
            self.dong.append({"loai": "lap_lanh_ngoc", "x": (cx - OX) / K, "y": (cy - OY) / K - 2})
        for d in self._dn("vung_sao_bien"):
            rnd = random.Random(self.seed + 201)
            for i in range(6):
                cx, cy = self.P(d["x"] + rnd.uniform(0.3, d.get("w", 3) - 0.3), d["y"] + rnd.uniform(0.3, d.get("h", 3) - 0.3))
                D.sao_bien(self.tr, cx, cy, 3.8, rnd.uniform(-1, 1), a=0.8)
        for d in self._dn("xoay_nuoc"):
            self._xoay_nuoc(d)
        for d in self._dn("vet_rang"):
            self._vet_rang(d)
        for d in self._dn("coc_day_gay"):
            self._coc_gay(d)
        for d in self._dn("luoi_rach"):
            self._luoi_rach(d)
        for d in self._dn("cot_khoi_huong"):
            self._khoi_huong(d)
        for d in self._dn("ngoc_trai"):
            cx, cy = self.P(d["x"] + d.get("w", 2) / 2, d["y"] + d.get("h", 2) / 2 + 0.3)
            D.ngoc_trai(self.tr, cx, cy, K * 1.05)
        for d in self._dn("bong_ngu_tinh"):
            self.dong.append({"loai": "bong_ngu_tinh", "vung": [d["x"] * 16, d["y"] * 16, d.get("w", 3) * 16, d.get("h", 3) * 16],
                              "anh": "vat_the/bong_ngu_tinh.png", "chu_ky_s": 20.0})
        for d in self._dn("tia_sang"):
            self._tia_sang(d)
        for d in self._dn("song_lon"):
            # Review chéo M2: hàng 1–8 là chỗ Ngư Tinh trồi lên → sóng đặt LÊN LỀ TRÊN (chân sóng ở hàng ≈ 0,4, đỉnh trong lề y < 0,
            # dưới thanh máu trùm), giữ bề ngang theo sơ đồ (G); vùng trùm hoạt động còn nước chàm phẳng có hoa văn nhạt.
            h_ = 2.4
            x0, y0 = self.P(d["x"] - 1.0, -h_ * 0.85 + 0.4)
            x1, y1 = self.P(d["x"] + d.get("w", 6) + 1.0, -h_ * 0.85 + 0.4 + h_)
            D.song_lon(self.tr, x0, y0, x1, y1, K, self.seed + 701)
        for d in self._dn("sap_cho"):
            # M2 lần 2: sạp là VẬT NỔI (ô `C` chặn) → mảnh xếp theo y như kiện hàng (bóng gạch, che người đứng sau sạp)
            x0, y0 = self.P(d["x"], d["y"])
            x1, y1 = self.P(d["x"] + d.get("w", 4), d["y"] + d.get("h", 2))
            o_c = [(x, y) for (x, y) in self._cac_o("C")
                   if d["x"] <= x < d["x"] + d.get("w", 4) and d["y"] <= y < d["y"] + d.get("h", 2)] or self._cac_o("C")
            self.ve_lop(lambda t: D.sap_cho(t, x0, y0, x1, y1, K, self.seed + 702), cells=o_c, nang=int(46 * K), bong=True,
                        bong_dx=20, bong_dy=14)
        if L.chuong == 2:
            self._diem_nhan_c2()
        if L.chuong == 3:
            self._diem_nhan_c3()
        if L.loai == "trum":
            {2: self._bai_trum_c2, 3: self._bai_trum_c3, 5: self._bai_trum_c5}.get(L.chuong, self._bai_trum)()

    def _bai_trum_c5(self):
        """Phòng trùm chương 5 (c5_tru Chân Núi Trâu Sơn, 1.2 docs/11 §2 #8, #11): bãi đất chân núi không vật chặn ngoài 4 bụi tre `T`
        (view vẽ bụi tre — B). Trang trí BẸP kể chuyện khói lửa binh đao: vệt cháy sém chấm in quanh sân, hai bếp tàn ở hai mép, không
        người, không ngựa, không xác (luật hình §2 #16); tương phản thấp (HUONG §6.6). Phần còn lại theo nền ban ngày chương 1."""
        L = self.L
        san = [(x, y) for y in range(GH) for x in range(GW) if L.o(x, y) == "."]
        if not san:
            return
        for (gx, gy, r0, r1) in ((4.0, 6.5, 30, 70), (12.0, 7.5, 26, 62), (8.0, 10.5, 34, 80), (3.5, 17.0, 26, 58),
                                 (12.5, 17.5, 28, 64), (8.0, 22.5, 24, 54)):
            cx, cy = self.P(gx, gy)
            self._vong_cham(cx, cy, r0, r1, MUC, a=0.28, seed=int(gx * 10 + gy))
        for (gx, gy) in ((2.2, 9.6), (13.8, 20.0)):
            cx, cy = self.P(gx, gy)
            D.bep_tan(self.tr, cx, cy, K * 1.2, seed=self.seed + int(gx * 7 + gy))
        self.ghi_chu.append("bãi trùm c5: vệt cháy sém chấm in, hai bếp tàn (khói lửa binh đao), bụi tre do view vẽ")

    def _bai_trum(self):
        """Phòng trùm (c1_tru): bãi rộng không vật chặn (luật trận trùm) — trang trí BẸP kể chuyện Ngư Tinh: xương cá khổng lồ vùi cát
        dọc mép trái, xác thuyền chài vỡ mép phải, vết răng cày, vệt cháy sém quanh hai lò; tương phản thấp (HUONG §6.6)."""
        L = self.L
        rnd = random.Random(self.seed + 801)
        san = [(x, y) for y in range(GH) for x in range(GW) if L.o(x, y) == "."]
        if not san:
            return
        ys = [y for _, y in san]
        y_tren = min(ys)
        cx, cy = self.P(4.2, y_tren + 4.2)
        D.xuong_ca_lon(self.tr, cx, cy, K * 1.2, goc=math.pi / 2 + 0.25, dai=1.25, seed=self.seed + 802)
        cx, cy = self.P(11.6, y_tren + 8.5)
        D.xac_thuyen(self.tr, cx, cy, K * 1.15, goc=-0.4, seed=self.seed + 803)
        self._vet_rang({"x": 6, "y": y_tren + 1, "w": 4, "h": 3})
        for (lx, ly) in self._cac_o("L"):
            cx, cy = self.P(lx + 0.5, ly + 0.6)
            D.bep_tan(self.tr, cx + (40 if lx < GW / 2 else -40), cy + 40, K * 1.3, seed=self.seed + lx)
        self.ghi_chu.append("bãi trùm: xương cá, xác thuyền, vết răng, bếp tàn cạnh lò")

    def _xoay_nuoc(self, d):
        """Xoáy nước giữa hồ: vòng xoắn đục trắng mảnh + vòng mực, tâm sâu (chỉ hình, hồ Thuồng Luồng)."""
        cx, cy = self.P(d["x"] + d.get("w", 4) / 2, d["y"] + d.get("h", 4) / 2)
        rx, ry = d.get("w", 4) * O * 0.42, d.get("h", 4) * O * 0.42
        rnd = random.Random(self.seed + 211)

        def f(v):
            for k in range(3):
                pts = []
                for i in range(140):
                    t = i / 139
                    a = k * 2.1 + t * 3.0 * math.pi
                    rr = 1 - t * 0.85
                    pts.append((cx + math.cos(a) * rx * rr, cy + math.sin(a) * ry * rr))
                v.net(pts, 1.8, 6.4)
        # review chéo M2 (c1_11): xoáy cũ (nét 1–3,6 px, trắng 0,55) gần như không thấy ở 33% → nét dày gấp đôi, đậm hơn
        m = C.ve_ca_to(self.tr, f, 2) * self.m_sau
        C.in_vung(self.tr, m, TRANG, 0.85, kieu="phu")
        C.in_vung(self.tr, C.no_ra(m, 4) - m, MUC, 0.6)
        # tâm xoáy: XOẮN MỰC đặc thuôn (mép sắc) + nét đục trắng chạy theo xoắn — không đốm mờ (06 §0.1, review GĐMT C2)
        r0 = min(rx, ry) * 0.44

        def tam(v):
            for k in range(3):
                pts = [(cx + math.cos(k * 2.09 + t * 2.6 * math.pi) * r0 * (1 - t * 0.92) * (rx / max(rx, ry)),
                        cy + math.sin(k * 2.09 + t * 2.6 * math.pi) * r0 * (1 - t * 0.92) * (ry / max(rx, ry)))
                       for t in [i / 59 for i in range(60)]]
                v.net(pts, 4.0, 26.0)
            v.tron(cx, cy, r0 * 0.22)
        tm = C.ve_ca_to(self.tr, tam, 2) * self.m_sau
        C.in_vung(self.tr, tm, MUC, 0.92, mep=0.3, lo=0.3)

        def duc(v):
            for k in range(3):
                pts = [(cx + math.cos(k * 2.09 + 0.25 + t * 2.4 * math.pi) * r0 * (1 - t * 0.85) * (rx / max(rx, ry)),
                        cy + math.sin(k * 2.09 + 0.25 + t * 2.4 * math.pi) * r0 * (1 - t * 0.85) * (ry / max(rx, ry)))
                       for t in [i / 49 for i in range(50)]]
                v.net(pts, 0.8, 3.2)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, duc, 2) * tm, TRANG, 0.85, kieu="phu")

    def _vet_rang(self, d):
        """Vết răng Ngư Tinh cày trên cát (trang trí, không viền): các rãnh cong song song mờ."""
        x0, y0 = self.P(d["x"], d["y"])
        x1, y1 = self.P(d["x"] + d.get("w", 3), d["y"] + d.get("h", 3))
        rnd = random.Random(self.seed + 221)

        def f(v):
            for i in range(5):
                t = (i + 0.5) / 5
                xa = x0 + (x1 - x0) * t
                v.net([(xa - 30, y0 + 10), (xa - 6, (y0 + y1) / 2), (xa + 18, y1 - 10)], 0, wfn=lambda u: 6.0 * math.sin(math.pi * u) ** 0.7, muot_n=4)
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.32, lo=0.3)
        C.in_vung(self.tr, C.dich(m, 4, 3, lap=False) * (1 - m), GIAY, 0.5, kieu="phu")

    def _coc_gay(self, d):
        """Cọc đáy gãy (trang trí thuần, không viền, mờ): gốc tre gãy nghiêng."""
        rnd = random.Random(self.seed + 231)
        for i in range(5):
            cx, cy = self.P(d["x"] + rnd.uniform(0.2, d.get("w", 3) - 0.2), d["y"] + rnd.uniform(0.3, d.get("h", 2) - 0.1))
            L = rnd.uniform(18, 34)
            a = rnd.uniform(-0.6, 0.6) - math.pi / 2

            def f(v, cx=cx, cy=cy, L=L, a=a):
                v.net([(cx, cy), (cx + math.cos(a) * L, cy + math.sin(a) * L)], 7.0, 5.0)
                v.poly([(cx + math.cos(a) * L - 4, cy + math.sin(a) * L), (cx + math.cos(a) * (L + 10), cy + math.sin(a) * (L + 10) - 3),
                        (cx + math.cos(a) * L + 4, cy + math.sin(a) * L)])
            self.tr.muc(f, (cx - 60, cy - 60, cx + 60, cy + 20), a=0.45, lo=0.3)

    def _luoi_rach(self, d):
        """Lưới rách vắt trên cát (trang trí thuần, mờ): mắt lưới chéo đứt đoạn, vài phao."""
        x0, y0 = self.P(d["x"], d["y"])
        x1, y1 = self.P(d["x"] + d.get("w", 3), d["y"] + d.get("h", 2))
        rnd = random.Random(self.seed + 241)

        def f(v):
            k = x0
            while k < x1:
                if rnd.random() < 0.8:
                    v.net([(k, y0 + rnd.uniform(0, 20)), (k + (y1 - y0) * 0.6, y1 - rnd.uniform(0, 20))], 1.8, 1.8)
                    v.net([(k + (y1 - y0) * 0.6, y0 + rnd.uniform(0, 20)), (k, y1 - rnd.uniform(0, 20))], 1.8, 1.8)
                k += 22
            v.net([(x0, y0 + 8), ((x0 + x1) / 2, y0 + 22), (x1, y0 + 4)], 3.0, 3.0)
        self.tr.muc(f, (x0 - 10, y0 - 10, x1 + 60, y1 + 10), a=0.42, lo=0.3)
        for i in range(3):
            cx = x0 + (x1 - x0) * (i + 0.5) / 3
            q = np.zeros((H, W), np.float32)
            cv2.circle(q, (int(cx), int(y0 + 14 + i * 3)), 7, 1.0, -1)
            C.in_vung(self.tr, C.mem(q, 1.2), NGHE, 0.5)

    def _khoi_huong(self, d):
        """Cột khói hương bay thẳng (kiểu khắc: dải xoắn mây đục mảnh, tương phản thấp; khói động do F thêm hạt)."""
        cx, _ = self.P(d["x"] + d.get("w", 2) / 2, 0)
        _, y0 = self.P(0, d["y"])
        _, y1 = self.P(0, d["y"] + d.get("h", 3))
        rnd = random.Random(self.seed + 251)

        def f(v):
            y = y1
            k = 0
            while y > y0 - 40:
                x = cx + math.sin(k * 1.3) * 18
                v.net(D.xoan(x, y, rnd.uniform(14, 22), 1.3, 24, goc=k * 1.7), 3.0, 1.0)
                y -= rnd.uniform(34, 48)
                k += 1
        m = C.ve_ca_to(self.tr, f, 2)
        C.in_vung(self.tr, m, MUC, 0.28, lo=0.3)
        self.dong.append({"loai": "khoi_huong", "x": (cx - OX) / K, "y": (y1 - OY) / K})

    def _mieu(self):
        """Miếu Bà ven biển trên khối `M` (am đá, bàn thờ, bát hương) — nướng tĩnh; khói hương = hạt của F tại `dong.khoi_huong`."""
        cells = self._cac_o("M")
        if not cells:
            return
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 1)
        ti = MIEU_TI
        self.ve_lop(lambda t: D.am_mieu(t, cx, cy, K * ti, sang=1.0, seed=self.seed), cells=cells, nang=int(120 * ti), bong=False)
        # (không thêm hạt `nhang` riêng: cột khói hương `khoi_huong` đã đủ; bớt một lệnh vẽ ở Miếu — Pixel 3 lượt 3)
        q = np.zeros((H, W), np.float32)
        cv2.circle(q, (int(cx), int(cy - 10 * K * ti / 1.25)), int(120 * ti), 1.0, -1)
        self.sang = np.maximum(self.sang, C.mem(q, 50.0) * 0.6)

    def _cau_da(self, d):
        """Cầu đá qua lạch: phiến đá lát trên các ô sàn của vùng (ô nước giữ nguyên)."""
        m = np.zeros((H, W), np.float32)
        for y in range(d["y"], d["y"] + d.get("h", 1)):
            for x in range(d["x"], d["x"] + d.get("w", 1)):
                if self.L.o(x, y) not in "~#":
                    a, b = self.P(x, y)
                    m[int(b):int(b + O), int(a):int(a + O)] = 1
        m = C.mem(m, 4.0)
        C.in_vung(self.tr, m, GIAY_TOI, 0.8, van=0.5)
        C.in_san_da(self.tr, m, self.seed + d["x"] * 7 + d["y"], 56.0)
        C.in_vung(self.tr, C.vien_trong(m, 3.4), MUC, 1.0, mep=0.3)

    def _cau_tau(self, d):
        """Cầu tàu gỗ (Bến Chài): mọi ô sàn trong vùng vẽ ván gỗ ngang, cọc ở mép nước."""
        m = np.zeros((H, W), np.float32)
        cells = []
        for y in range(d["y"], d["y"] + d.get("h", 1)):
            for x in range(d["x"], d["x"] + d.get("w", 1)):
                if self.L.o(x, y) not in "~#D":
                    a, b = self.P(x, y)
                    m[int(b):int(b + O), int(a):int(a + O)] = 1
                    cells.append((x, y))
        m = C.mem(m, 3.0)
        C.in_vung(self.tr, m, GIAY_TOI, 0.75, van=0.7)
        rnd = random.Random(self.seed + 71)
        ys, xs = np.nonzero(m > 0.5)
        if len(xs) == 0:
            return

        def van(v):
            y = ys.min() + 6
            while y < ys.max():
                v.net([(xs.min() - 4, y + rnd.uniform(-1, 1)), (xs.max() + 4, y + rnd.uniform(-1, 1))], 2.6, 2.6)
                x = xs.min() + rnd.uniform(0, 120)
                while x < xs.max():
                    v.net([(x, y + 3), (x + rnd.uniform(-1, 1), y + 19)], 2.0, 2.0)
                    v.tron(x + 8, y + 11, 2.2)
                    x += rnd.uniform(130, 220)
                y += 22
        vm = C.ve_ca_to(self.tr, van, 2)
        C.in_vung(self.tr, vm * m, MUC, 0.85, mep=0.3, lo=0.4)
        C.in_vung(self.tr, C.vien_trong(m, 4.0), MUC, 1.0, mep=0.3)
        # cọc cầu ở ô sàn sát nước (đầu cọc tròn)
        def coc(v):
            for (x, y) in cells:
                for dx, dy in ((-1, 0), (1, 0), (0, 1)):
                    if self.L.o(x + dx, y + dy) == "~" and (x + y) % 2 == 0:
                        cx, cy = self.P(x + 0.5 + dx * 0.5, y + 0.5 + dy * 0.5)
                        v.tron(cx, cy, 9)
        cm = C.ve_ca_to(self.tr, coc, 2)
        C.in_vung(self.tr, cm, MUC, 1.0)

    def _tia_sang(self, d):
        """Tia nắng xuyên khe (hang ngầm): dải chéo được chiếu sáng + gạch điệp mảnh (không quầng số)."""
        x0, y0 = self.P(d["x"], d["y"])
        x1, y1 = self.P(d["x"] + d.get("w", 4), d["y"] + d.get("h", 4))
        m = np.zeros((H, W), np.float32)
        rnd = random.Random(self.seed + 81)

        bang = []
        for i in range(4):
            xa = x0 + (x1 - x0) * (0.1 + 0.25 * i) + rnd.uniform(-10, 10)
            w = rnd.uniform(30, 56)
            # băng giấy MÉP SẦN (chơi thử lượt 1: "vệt sáng là băng bán trong suốt" → in thành băng giấy sáng): hai mép dọc rung tay
            tr_ = run([(xa - 140, OY - 40), (xa + 0.5 * (xa - 140 - xa), (OY - 40 + y1) / 2), (xa, y1)], 5.0, 14, self.seed + 85 + i, kin=False)
            ph = run([(xa + w * 1.4, y1), ((xa - 140 + w + xa + w * 1.4) / 2, (OY - 40 + y1) / 2), (xa - 140 + w, OY - 40)], 5.0, 14,
                     self.seed + 89 + i, kin=False)
            bang.append(tr_ + ph)

        def f(v):
            for P in bang:
                v.poly(P)
        m = C.mem(C.ve_ca_to(self.tr, f, 2), 1.2)
        self.sang = np.maximum(self.sang, m * 0.85)
        # bản giấy in phủ lên băng (sáng đặc, không trong suốt) + nét đục điệp mảnh chạy dọc băng + mép mực đứt
        C.in_vung(self.tr, m, GIAY, 0.42, kieu="phu", mep=0.4)

        def doc(v):
            for P in bang:
                n = len(P) // 2
                for t in (0.3, 0.62):
                    q = [(P[k][0] * (1 - t) + P[-1 - k][0] * t, P[k][1] * (1 - t) + P[-1 - k][1] * t) for k in range(0, n, 2)]
                    if len(q) >= 3:
                        v.net(q, 0, wfn=lambda u: 3.0 * math.sin(math.pi * u) ** 0.5)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, doc, 2) * m, TRANG, 0.55, kieu="phu")
        # đốm nắng trên sàn: mép SẮC run tay (không elip mờ — review GĐMT C2), viền chấm điệp in
        ex, ey = (x0 + x1) / 2, y1 - (y1 - y0) * 0.3
        P = run(muot(khoi_tron(ex, ey, (x1 - x0) * 0.42, (y1 - y0) * 0.3, 10, 0.18, self.seed + 83), 3, kin=True), 5.0, 9, self.seed + 84)
        q = C.ve_ca_to(self.tr, lambda v: v.poly(P), 2)
        self.sang = np.maximum(self.sang, q)
        self._vong_cham(ex, ey, (x1 - x0) * 0.46, (x1 - x0) * 0.56, TRANG, 0.5)

    # ---- bờ đá hồ, điểm nhấn sàn lớn, đạo cụ rải (review M1 lượt 1: hồ chữ nhật, phòng là "hộp cát", đạo cụ nhỏ)
    def _bo_da_ho(self):
        """Hồ `~` nằm TRONG phòng (không chạm biên lưới): bờ đá dẹt nửa chìm đặt phía NƯỚC của mép (ô nước vốn không đi được →
        đá không thành vật cản giả trên cát), thành cụm 2–4 hòn, phủ ~45% chu vi; bọt bờ in sau nên trùm chân đá."""
        arr = np.array([[c == "~" for c in row] for row in self.L.luoi])
        lab, n = ndimage.label(arr)
        rnd = random.Random(self.seed + 601)
        for k in range(1, n + 1):
            ys, xs = np.nonzero(lab == k)
            if len(xs) < 4 or xs.min() == 0 or ys.min() == 0 or xs.max() == GW - 1 or ys.max() == GH - 1:
                continue
            m = np.zeros((H, W), np.float32)
            x0, y0 = self.P(xs.min() - 1, ys.min() - 1)
            x1, y1 = self.P(xs.max() + 2, ys.max() + 2)
            m[int(y0):int(y1), int(x0):int(x1)] = self.m_sau[int(y0):int(y1), int(x0):int(x1)]
            nm = ndimage.gaussian_filter(m, 1.0)
            da = []
            for P in C.duong_vien(nm, 0.5, 6.0, 60.0):
                i = rnd.randint(0, 8)
                while i < len(P):
                    if rnd.random() < 0.62:
                        for j in range(rnd.randint(2, 4)):
                            q = P[min(len(P) - 1, i + j * 6)]
                            nx, ny = C.phap_tuyen_ra(nm, q)
                            r = rnd.uniform(18, 36)
                            da.append((q[0] - nx * (r * 0.45), q[1] - ny * (r * 0.4), r, r * rnd.uniform(0.6, 0.75), rnd.randint(0, 9999)))
                        i += 34
                    else:
                        i += rnd.randint(14, 26)
            for (cx, cy, rx, ry, sd) in sorted(da, key=lambda d: d[1]):
                D.da_nho(self.tr, cx, cy, rx, ry, self.seed + sd, cao=7)

    def _o_trong(self, w, h, y_min=2, y_max=GH - 4, xa_p=3):
        """Các góc (x, y) của hình chữ nhật w × h toàn ô sàn trống `.` (không s/b/P/vật), cách P ≥ xa_p ô."""
        P = self._cac_o("P")
        px, py = P[0] if P else (-99, -99)
        out = []
        for y in range(y_min, max(y_min, y_max - h + 1)):
            for x in range(1, GW - w):
                if all(self.L.luoi[yy][xx] == "." for yy in range(y, y + h) for xx in range(x, x + w)) and \
                        (abs(x + w / 2 - px) + abs(y + h / 2 - py)) > xa_p + (w + h) / 2:
                    out.append((x, y))
        return out

    def _diem_nhan_san(self):
        """Phòng chiến đấu có sàn cát/hang mà điểm nhấn chính nhỏ (< 10 ô) hoặc bẹp (cầu đá, đầm ngọc): thêm MỘT điểm nhấn SÀN LỚN
        tự sinh theo seed ở khoảng trống rộng nhất nửa trên (ưu tiên 1/3 trên giữa): xương cá lớn / lưới phơi. Trang trí bẹp — không chặn."""
        L = self.L
        if L.loai not in ("chien_dau", "phu") or L.san not in ("cat", "hang"):
            return
        if L.chuong == 2:
            self._vet_cao_lon()
            return
        lon = [d for d in L.diem_nhan if d.get("w", 1) * d.get("h", 1) >= 10 and d.get("loai") not in ("cau_da", "dam_ngoc_trai", "vet_rang",
                                                                                                         "tia_sang", "bong_ngu_tinh", "xoay_nuoc")]
        if lon and L.loai != "phu":
            return
        rnd = random.Random(self.seed + 611)
        for (w, h) in ((5, 3), (4, 3), (4, 2), (3, 3)):
            ung = self._o_trong(w, h)
            if ung:
                break
        else:
            return
        # ưu tiên gần (giữa, 1/3 trên)
        ung.sort(key=lambda c: abs(c[0] + w / 2 - GW / 2) * 0.6 + abs(c[1] + h / 2 - GH * 0.36) + rnd.uniform(0, 2.5))
        x, y = ung[0]
        loai = "xuong_ca" if (w >= 4 and (L.san == "hang" or rnd.random() < 0.55)) else "luoi_phoi"
        if loai == "xuong_ca":
            cx, cy = self.P(x + w / 2, y + h / 2)
            D.xuong_ca_lon(self.tr, cx, cy, K * 1.15, goc=rnd.uniform(-0.35, 0.35) + (math.pi if rnd.random() < 0.5 else 0), dai=w / 5 * 1.02,
                           seed=self.seed + 612)
        else:
            x0, y0 = self.P(x + 0.15, y + 0.15)
            x1, y1 = self.P(x + w - 0.15, y + h - 0.15)
            D.luoi_phoi(self.tr, x0, y0, x1, y1, K, self.seed + 613)
        L.diem_nhan = L.diem_nhan + [{"loai": loai, "x": x, "y": y, "w": w, "h": h, "tu_sinh": True}]
        self.ghi_chu.append(f"điểm nhấn sàn tự sinh: {loai} ({x},{y} {w}×{h})")
        self._o_dn_san = {(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)}

    def _dao_cu_rai(self):
        """Đạo cụ bẹp rải theo seed lên ô sàn trống (gỗ trôi, cuộn thừng, cụm vỏ sò, rong, cọc gãy): 6–9 món, cách nhau ≥ 4 ô,
        không trong 2 ô quanh P/cửa, không đè điểm nhấn. Trang trí thuần: mảng giấy + nét hở, không viền khép, không bóng."""
        L = self.L
        if L.chuong == 3 and L.loai in ("chien_dau", "phu"):
            self._dao_cu_rai_c3()
            return
        if L.loai not in ("chien_dau", "phu") or L.san not in ("cat",):
            return
        if L.chuong == 2:
            self._dao_cu_rai_c2()
            return
        rnd = random.Random(self.seed + 621)
        P = self._cac_o("P")
        cam = set(getattr(self, "_o_dn_san", set()))
        for d in L.diem_nhan:
            for yy in range(d["y"] - 1, d["y"] + d.get("h", 1) + 1):
                for xx in range(d["x"] - 1, d["x"] + d.get("w", 1) + 1):
                    cam.add((xx, yy))
        for (px, py) in P + [c for c in self._cac_o("D")]:
            for yy in range(py - 2, py + 3):
                for xx in range(px - 2, px + 3):
                    cam.add((xx, yy))
        ung = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if L.luoi[y][x] == "." and (x, y) not in cam]
        rnd.shuffle(ung)
        chon = []
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 3 for d in chon):
                chon.append(c)
            if len(chon) >= 14:
                break
        for i, (x, y) in enumerate(chon):
            cx, cy = self.P(x + rnd.uniform(0.3, 0.7), y + rnd.uniform(0.35, 0.7))
            k = (i + rnd.randint(0, 6)) % 7
            if k == 5:
                D.bep_tan(self.tr, cx, cy, K * 1.15, seed=self.seed + 640 + i)
                continue
            if k == 6:
                D.luoi_phao(self.tr, cx, cy, K * 1.1, seed=self.seed + 650 + i)
                continue
            sd = self.seed + 630 + i
            if k == 0:
                D.go_troi(self.tr, cx, cy, K * 1.25, goc=rnd.uniform(-0.6, 0.6), dai=rnd.uniform(1.0, 1.4), seed=sd)
            elif k == 1:
                D.cuon_thung(self.tr, cx, cy, K * 1.15, seed=sd)
            elif k == 2:
                D.vo_so_vun(self.tr, cx, cy, K * 1.3, seed=sd, n=rnd.randint(4, 6))
            elif k == 3:
                D.rong_bien(self.tr, cx, cy + 14, K * 1.4, seed=sd, n=rnd.randint(5, 7), a=0.7)
                D.vo_oc(self.tr, cx + 40, cy + 16, K * 1.3, rnd.uniform(0, 6), a=0.6)
            else:
                self._coc_gay({"x": x, "y": y, "w": 1, "h": 1})

    def _xac_ben_ho(self):
        """Phòng trùm phụ (hồ Thuồng Luồng): chơi thử lượt 2 "phòng trùm ~55% cát trống" → quanh bờ hồ thêm xác thuyền chài vỡ, cọc gãy,
        lưới phao — trang trí BẸP (không viền khép, không bóng), chỉ trên ô cát `.` cách mép nước 1–2 ô, cách P / cửa ≥ 3 ô."""
        L = self.L
        if L.loai != "phu" or L.san != "cat":
            return
        rnd = random.Random(self.seed + 661)
        P = self._cac_o("P") + self._cac_o("D")
        cam = set(getattr(self, "_o_dn_san", set()))
        for d in L.diem_nhan:
            for yy in range(d["y"], d["y"] + d.get("h", 1)):
                for xx in range(d["x"], d["x"] + d.get("w", 1)):
                    cam.add((xx, yy))

        def gan_ho(x, y, r):
            return any(L.o(x + dx, y + dy) == "~" for dx in range(-r, r + 1) for dy in range(-r, r + 1))
        ung = [(x, y) for y in range(1, GH - 2) for x in range(1, GW - 2)
               if L.luoi[y][x] == "." and (x, y) not in cam and gan_ho(x, y, 2) and not gan_ho(x, y, 0)
               and all(abs(x - px) + abs(y - py) >= 3 for (px, py) in P)]
        rnd.shuffle(ung)
        chon: list[tuple[int, int]] = []
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 6:
                break
        for i, (x, y) in enumerate(chon):
            cx, cy = self.P(x + 0.5, y + 0.55)
            k = i % 3
            if k == 0:
                D.xac_thuyen(self.tr, cx, cy, K * 1.1, goc=rnd.uniform(-0.8, 0.8), seed=self.seed + 670 + i)
            elif k == 1:
                self._coc_gay({"x": x, "y": y, "w": 2, "h": 1})
            else:
                D.luoi_phao(self.tr, cx, cy, K * 1.15, seed=self.seed + 680 + i)
        if chon:
            self.ghi_chu.append(f"bên hồ: {len(chon)} xác thuyền / cọc gãy / lưới phao")

    # ---- vách mép phòng
    def _vach(self, m_vach_o):
        L = self.L
        # chia vách: hai bên (+ phần nhô vào phòng nối hai bên), bờ trên (hàng 0), bờ dưới (hàng 25)
        def la_ben(x, y):
            return x <= 0 or x >= GW - 1 or (1 <= y <= GH - 2)
        hang = L.san == "hang"
        is_w = np.array([[c in "#D" for c in row] for row in L.mr])
        lab, n = cum(is_w)
        bien = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        ben, tren, duoi = [], [], []
        for yy in range(lab.shape[0]):
            for xx in range(lab.shape[1]):
                if lab[yy, xx] in bien:
                    x, y = xx - EX, yy - ET
                    if hang:
                        ben.append((x, y))
                    elif y <= 0 and 1 <= x <= GW - 2:
                        tren.append((x, y))
                    elif y >= GH - 1 and 1 <= x <= GW - 2:
                        duoi.append((x, y))
                    else:
                        ben.append((x, y))
        # ô vách dính mép nhưng thuộc điểm nhấn khối (mũi ghềnh, đá hình rắn...) → vẽ thành khối riêng
        rieng = set()
        for dn in L.diem_nhan:
            if dn.get("loai") in DN_KHOI:
                for y in range(dn["y"], dn["y"] + dn.get("h", 1)):
                    for x in range(dn["x"], dn["x"] + dn.get("w", 1)):
                        if (x, y) in set(ben) and 1 <= x <= GW - 2 and 1 <= y <= GH - 2:
                            rieng.add((x, y))
        if L.chuong == 3 and L.id in TACH_VACH_C3:
            rieng |= {(x, y) for (x, y) in ben if 1 <= x <= GW - 2 and 1 <= y <= GH - 2 and L.luoi[y][x] == "#"}
        ben = [c for c in ben if c not in rieng]
        self.o_rieng = rieng
        self.o_vach_bien = set(ben) | set(tren) | set(duoi)
        nen_san = np.clip(1 - self.m_sau, 0, 1)

        def mask(cells, sigma=9.0, bien_=0.3):
            m = np.zeros((H, W), np.float32)
            for (x, y) in cells:
                a, b = self.P(x, y)
                xa, ya = int(max(0, a)), int(max(0, b))
                xb, yb = int(min(W, a + O)), int(min(H, b + O))
                if xa < xb and ya < yb:
                    m[ya:yb, xa:xb] = 1
            return C.mem(m, sigma, self.n_lo, bien_)
        # bờ trên: kè đá chắn sóng (mặt trên giấy, mặt trước mực) — cửa trống đồng do F vẽ đè ở ô D: vùng khung cửa
        # (CUA_VUNG quanh 3 ô D) in hốc tối trên nền và KHÔNG thuộc mảnh xếp theo y nào (mảnh không bao giờ che cửa)
        if tren:
            if L.chuong == 2:
                self._le_tren_c2()
            elif L.chuong == 3:
                self._le_tren_c3()
            F = mask(tren, 8.0, 0.25)
            r = C.khoi_3_4(self.tr, F, 36, self.seed + 91, "da", bong=True, bong_dx=20, bong_dy=14)
            self.gan_hang(r["S"], [c for c in tren if c[1] >= 0], 36)
            self._hoc_cua()
            self._cot_cua()
        # bờ dưới: hàng đá tảng tròn chồng nhau (phòng nhìn như còn tiếp ra bãi)
        if duoi:
            rnd = random.Random(self.seed + 92)
            da = []
            x = 0.7
            while x < GW - 0.7:
                w = rnd.uniform(1.3, 2.2)
                cx, cy = self.P(x + w / 2, GH - 0.5 + rnd.uniform(-0.05, 0.12))
                da.append((cx, cy, w * O * 0.56, O * rnd.uniform(0.42, 0.5), rnd.randint(0, 999)))
                x += w * 0.78

            def ve_da(t):
                for (cx, cy, rx, ry, sd) in sorted(da, key=lambda d: d[1]):
                    # đỉnh đá thấp hơn mép trên hàng 25 (≥ 2 px logic): không che chân / vòng nghệ Long Quân ở hàng P (review GĐMT T5)
                    D.da_nho(t, cx, cy + 10, rx, ry, self.seed + sd, cao=24)
            self.ve_lop(ve_da, hang=GH - 1, bong=False)
        # hai bên: vách đá mực, mép LỞM CHỞM (mảnh đẽo gãy góc, lùi vào trong ô vách 0,75–9 px logic, không bao giờ lấn ra
        # sàn) + răng cưa Đông Sơn dọc mép chỗ gần vùng chơi (THIET_KE_MAN §3.5)
        if ben:
            F0 = self._bao_vach_muot(mask(ben, 1.0, 0.0))
            vc = self.vung_choi(0)
            gan = ((ndimage.distance_transform_edt(vc < 0.5) < 40 * K) & (vc < 0.5)).astype(np.float32)
            # ô vách nhô (lộ ≥ 2 cạnh ra vùng chơi) lùi ít hơn 60% — không thì góc nhô mất quá nửa ô va chạm
            cam = np.zeros((H, W), np.float32)
            for (x, y) in ben:
                if 0 <= x < GW and 0 <= y < GH:
                    lo = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                             if 0 <= x + dx < GW and 0 <= y + dy < GH and L.luoi[y + dy][x + dx] not in "#D")
                    if lo >= 2 or (L.chuong == 3 and lo >= 1 and y >= GH - 3):   # chương 3: góc vách dưới (hàng 23–24) lùi ít — đủ ≥ 50% ô
                        a, b = self.P(x, y)
                        cam[max(0, int(b) - 6 - 44):int(b + O) + 6, max(0, int(a) - 6):int(a + O) + 6] = 0.6   # + phần khối dựng lên 44 px
            r = C.vach_3_4(self.tr, F0, 44, self.seed + 94, cho_bong=nen_san, hang=hang, rang_cua=gan,
                           lom_chom=(self.seed + 97, 3.0, 36.0, 34.0, ndimage.gaussian_filter(cam, 6)))
            # đá vụn chân vách (lấp khe giữa mép vách lởm chởm và mép ô)
            khe = np.clip(F0 - r["S"], 0, 1) * (vc < 0.5)
            self._da_vun(khe, self.seed + 96)
            self.gan_hang(r["S"], [c for c in ben if 0 <= c[1] < GH], 44)
            self.T_vach = r["T"]

    def _bao_vach_muot(self, F0: np.ndarray) -> np.ndarray:
        """Đường bao vách HỮU CƠ thay bậc thang theo ô (chơi thử lượt 1 GĐMT T2: "vách hang và mép tường ngoài bậc thang theo ô, ở 33%
        thành khối mực hình thoi lặp lại"): làm mờ mặt nạ ô (σ 26 px ≈ bậc thang 45° thành đường chéo, đỉnh bậc bo tròn), cộng rung
        nhiễu hai tầng (đường lượn dài + run tay) vào khoảng cách có dấu, rồi KẸP: lấn ra sàn tối đa 4 px logic (góc lõm phía sàn), lùi
        vào vách tuỳ ý như lom_chom. Quanh cửa (3 ô D + 1 ô) giữ nguyên mặt nạ ô (khung cửa trống đồng do F vẽ đè)."""
        b = ndimage.gaussian_filter(F0, 26.0, mode="nearest") > 0.5
        sd = ndimage.distance_transform_edt(b) - ndimage.distance_transform_edt(~b)
        n1 = nhieu_muot(H, W, 40, self.seed + 611)
        n2 = nhieu_muot(H, W, 7, self.seed + 612)
        sd = sd + (n1 - 0.5) * 2 * 7.0 + (n2 - 0.5) * 2 * 2.5
        Fs = np.clip(sd / 1.5 + 0.5, 0, 1).astype(np.float32)
        Fs = np.minimum(Fs, C.no_ra((F0 > 0.5).astype(np.float32), 16))
        cua = [(x, y) for y in range(GH) for x in range(GW) if self.L.luoi[y][x] == "D"]
        if cua:
            giu = np.zeros((H, W), bool)
            for (x, y) in cua:
                a, b0 = self.P(x - 1, y - 1)
                giu[max(0, int(b0) - 4 * O):int(b0 + 3 * O), max(0, int(a)):int(a + 3 * O)] = True
            Fs = np.where(giu, F0, Fs)
        return Fs.astype(np.float32)

    def _da_vun(self, khe, seed):
        rnd = random.Random(seed)
        ys, xs = np.nonzero(C.co_lai(khe, 6) > 0.5)
        if len(xs) == 0:
            return

        def f(t):
            for _ in range(min(60, len(xs) // 900)):
                j = rnd.randrange(len(xs))
                D.da_nho(t, float(xs[j]), float(ys[j]), rnd.uniform(9, 16), rnd.uniform(6, 10), rnd.randint(0, 999), cao=6)
        lop = Tranh(W, H, ss=2, seed=seed % 61 + 3, giay=None, toi_mep=0.0)
        f(lop)
        al = lop.a[..., None]
        self.tr.img = self.tr.img * (1 - al) + lop.img * al

    def cua_vung(self):
        """Hình chữ nhật khung cửa trống đồng (px LOGIC phòng: x, y, w, h) = phần đặc của vat_the/cua_trong.png đặt chan_px tại
        giữa đáy 3 ô D (y = 16) + 2 px: trụ ±31, đà trên y −22, vòng sáng tới y +24. None nếu phòng không có cửa."""
        Dd = [c for c in self._cac_o("D") if c[1] == 0]
        if not Dd:
            return None
        cx = (min(c[0] for c in Dd) + max(c[0] for c in Dd) + 1) / 2 * 16
        return (cx - CUA_NUA_W, CUA_Y0, 2 * CUA_NUA_W, CUA_Y1 - CUA_Y0)

    def _hoc_cua(self):
        """Hốc cổng tối sau cửa trống đồng (in trên nền, giữa hai trụ): mặt trống nổi trên mực như mockup_tran, khung 'mo'
        nhìn thẳng vào lối tối. Ba bậc đá đục giấy ở chân hốc."""
        v = self.cua_vung()
        if v is None:
            return
        x, y, w, h = v
        cx = x + w / 2
        a, b = self.P(0, 0)
        q = np.zeros((H, W), np.float32)
        x0, x1 = a + (cx - 20) * K, a + (cx + 20) * K
        y0, y1 = b + (-16) * K, b + 17 * K
        cv2.rectangle(q, (int(x0), int(y0)), (int(x1), int(y1)), 1.0, -1)
        C.in_vung(self.tr, C.mem(q, 1.5), MUC, 1.0, kieu="phu")

        def bac(vv):
            for i in range(3):
                yy = y1 - 3 - i * 9
                ww = (20 - i * 3) * K
                vv.net([(a + cx * K - ww, yy), (a + cx * K + ww, yy)], 3.0, 3.0)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, bac, 2), GIAY_TOI, 0.7, kieu="phu", mep=0.3)

    def _cot_cua(self):
        """Hai cột chim Lạc hai bên cửa trống đồng (ô D) — điểm hút mắt về hướng đi; đặt NGOÀI khung cửa (không chồng trụ cửa)."""
        v = self.cua_vung()
        if v is None:
            return
        x, y, w, h = v
        for (xl, lat) in ((x - 5, False), (x + w + 5, True)):
            cx, cy = self.P(xl / 16, 0.92)
            self.ve_lop(lambda t, cx=cx, cy=cy, lat=lat: D.cot_chim(t, cx, cy, K * 0.9, lat=lat, cao=26, bong=False), hang=0)
        # ánh đèn mặt trống: vòng chấm nghệ in (không quầng số — 06 §0.1); vùng sáng chỉ dùng cho phòng tối
        cx, cy = self.P((x + w / 2) / 16, 0.4)
        self._vong_cham(cx, cy, 120, 190, NGHE, 0.55)
        # (bỏ vùng sáng tròn quanh cửa ở phòng tối: in ra thành đĩa sáng — review GĐMT C2; chỉ còn vòng chấm nghệ)

    def _vong_cham(self, cx, cy, r0, r1, mau, a=0.5, seed=0):
        """Ánh lửa / đèn kiểu in: 2–3 vòng chấm tròn cứng thưa dần ra ngoài (thay quầng mịn kỹ thuật số), chỉ trên sàn trống."""
        rnd = random.Random(self.seed + seed + int(cx) * 7 + int(cy))

        def f(v):
            n_vong = 3
            for k in range(n_vong):
                rr = r0 + (r1 - r0) * k / max(1, n_vong - 1)
                n = int(2 * math.pi * rr / (18 + k * 8))
                for i in range(n):
                    g = (i + rnd.uniform(-0.25, 0.25) + 0.5 * k) / n * 2 * math.pi
                    v.tron(cx + math.cos(g) * rr, cy + math.sin(g) * rr * 0.8, 4.2 - k * 1.1)
        m = C.ve_ca_to(self.tr, f, 2) * (self.vung_choi(0) > 0.5) * (1 - self.m_sau)
        C.in_vung(self.tr, m, mau, a, mep=0.2)

    # ---- khối trong phòng
    def _khoi_trong(self):
        L = self.L
        is_w = np.array([[c == "#" for c in row] for row in L.mr])
        lab, n = cum(is_w)
        bien = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        for k in range(1, n + 1):
            if k in bien:
                continue
            ys, xs = np.nonzero(lab == k)
            cells = [(int(x) - EX, int(y) - ET) for y, x in zip(ys, xs)]
            if any(c in getattr(self, "o_vach_bien", set()) for c in cells):
                continue
            self._mot_khoi(cells)
        # cụm tách từ vách mép (điểm nhấn khối)
        rieng = getattr(self, "o_rieng", set())
        if rieng:
            arr = np.zeros((GH, GW), bool)
            for (x, y) in rieng:
                arr[y, x] = True
            lab2, n2 = ndimage.label(arr)
            for k in range(1, n2 + 1):
                ys, xs = np.nonzero(lab2 == k)
                self._mot_khoi([(int(x), int(y)) for y, x in zip(ys, xs)])

    def _loai_khoi(self, cells):
        """Chọn hình cho cụm `#`: theo điểm nhấn phủ cụm, không thì theo seed + hình dạng."""
        s = set(cells)
        best = None
        for d in self.L.diem_nhan:
            if d.get("loai") in DN_PHANG:
                continue            # điểm nhấn bẹp phủ rộng (cầu tàu, bóng Ngư Tinh...) không quyết định hình khối
            vung = {(x, y) for x in range(d["x"], d["x"] + d.get("w", 1)) for y in range(d["y"], d["y"] + d.get("h", 1))}
            k = len(s & vung)
            if k >= max(1, len(s) // 2) and (best is None or k > best[0]):
                best = (k, d)
        if self.L.chuong == 3:
            # chương 3: điểm nhấn nằm phần lớn trên cụm (≥ nửa hộp điểm nhấn là ô của cụm) cũng quyết định hình — cụm to hơn hộp (thân
            # cây đổ 4 × 3 trên khối 8 × 4 ở c3_05) vẫn theo điểm nhấn
            for d in self.L.diem_nhan:
                vung = {(x, y) for x in range(d["x"], d["x"] + d.get("w", 1)) for y in range(d["y"], d["y"] + d.get("h", 1))}
                k = len(s & vung)
                if k * 2 >= len(vung) and (best is None or k > best[0]):
                    best = (k, d)
            if best is not None:
                return best[1]["loai"], best[1]
        if best is not None:
            loai = best[1]["loai"]
            loai = {"lo_gach": "lo_ren", "nhu_da_lon": "thach_nhu", "bui_tre_gia": "bui_tre", "cong_lang_tre": "cong_lang",
                    "mai_ngoi_vo": "mai_ngoi"}.get(loai, loai) if self.L.chuong == 2 else loai
            if loai in ("lo_ren", "thach_nhu", "bui_tre", "cong_lang", "mai_ngoi") and self.L.chuong == 2:
                return loai, best[1]
            if loai in DN_THUYEN:
                return "than_thuyen", best[1]
            if loai not in DN_KHOI:
                loai = "ghenh"
            return loai, best[1]
        if self.L.chuong == 3:
            return KHOI_C3.get(self.L.id, "goc_cay"), None
        rnd = random.Random(self.seed + min(cells)[0] * 13 + min(cells)[1])
        n = len(cells)
        for d in self._dn("cau_tau"):
            if n <= 6 and all(d["x"] <= x < d["x"] + d.get("w", 1) and d["y"] <= y < d["y"] + d.get("h", 1) for (x, y) in cells) \
                    and all(self.L.o(x + dx, y + dy) != "~" for (x, y) in cells for dx, dy in ((0, 1), (1, 0), (-1, 0))):
                return "kien_hang", None
        if self.L.loai == "mieu" and n == 1:
            return "den_da", None
        if self.L.chuong == 2 and self.L.id in KHOI_C2:
            return KHOI_C2[self.L.id], None
        if self.L.chuong == 2 and self.L.san != "hang":
            return ("coc_da" if n == 1 and rnd.random() < 0.5 else "ghenh"), None
        if self.L.san == "hang":
            return ("thach_nhu" if n <= 2 else "ghenh"), None
        xs = np.array([c[0] for c in cells], float)
        ys = np.array([c[1] for c in cells], float)
        if n >= 5:
            cov = np.cov(np.vstack([xs, ys]))
            ev = np.sort(np.linalg.eigvalsh(cov))
            if ev[1] > 2.2 * max(ev[0], 0.15) and rnd.random() < 0.7:
                return "than_thuyen", None
        if n == 1 and rnd.random() < 0.5:
            return "coc_da", None
        return "ghenh", None

    def _mot_khoi(self, cells):
        loai, d = self._loai_khoi(cells)
        m = np.zeros((H, W), np.float32)
        for (x, y) in cells:
            a, b = self.P(x, y)
            m[int(b):int(b + O), int(a):int(a + O)] = 1
        seed = self.seed + cells[0][0] * 17 + cells[0][1] * 3
        if self.L.chuong == 2 and self._mot_khoi_c2(loai, d, cells, m, seed):
            return
        if self.L.chuong == 3 and self._mot_khoi_c3(loai, d, cells, m, seed):
            return
        if loai == "than_thuyen":
            self._thuyen(cells, m, seed)
            return
        if loai == "den_da":
            # bệ đá thấp phủ kín ô va chạm, cột đèn đứng trên bệ
            x, y = cells[0]
            de = 16
            r = C.khoi_3_4(self.tr, self._chan_huu_co(cells, m, seed), de, seed, "da", bong_dx=16, bong_dy=11)
            self.gan_hang(r["S"], cells, de)
            cx, cy = self.P(x + 0.5, y + 0.82)
            cy -= de * 0.6
            # ngọn lửa đèn NƯỚNG TĨNH vào nền (Pixel 3 lượt 3: Miếu 67 draw call > 60 — mỗi lửa động là một sprite chen giữa các mảnh
            # xếp theo y, cắt lô vẽ). Lò rèn / bếp vẫn nhấp động.
            self.ve_lop(lambda t: D.den_da(t, cx, cy, K, True, seed), hang=y, bong=False)
            return
        if loai == "thach_nhu":
            self._thach_nhu(cells, m, seed)
            return
        if loai == "lo_ren":
            # M2: lò GẠCH lớn phủ kín khối ô (c1_12 3 × 3 còn ấm; c1_tru 2 × 3 nguội — lửa pha 3 là sprite vat_the/lo_ren.png của luồng D
            # trên ô L cạnh khối, miệng lò gạch quay về ô L)
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            r = C.khoi_3_4(self.tr, C.mem(m, 6.0, self.n_lo, 0.2), 14, seed, "da", mat_mau=GIAY_TOI, bong_dx=20, bong_dy=14)
            self.gan_hang(r["S"], cells, 14)
            wu = (max(xs) - min(xs) + 1) * 16 - 3
            hu = (max(ys) - min(ys) + 1) * 16 * 0.62 + 8
            cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.85)
            mieng, chay = "truoc", self.L.loai != "trum"
            for (lx, ly) in self._cac_o("L"):
                if min(ys) <= ly <= max(ys):
                    if lx == max(xs) + 1:
                        mieng = "phai"
                    elif lx == min(xs) - 1:
                        mieng = "trai"
            res = {}
            self.ve_lop(lambda t: res.setdefault("m", D.lo_gach(t, cx, cy, wu, hu, K, chay=chay, mieng=mieng, seed=seed)), cells=cells,
                        nang=int(hu * K) + 40, bong=False)
            if chay:
                mx, my = res.get("m", (cx, cy))
                self.lua.append({"x": (mx - OX) / K, "y": (my - OY) / K + 3, "co": 0.9, "loai": "lo"})
                if self.L.chuong == 2:          # lò gạch c2_08: quầng in vòng (duyệt mỹ thuật 28/10 mục 5), không đĩa phẳng
                    self.den_c2.append((float(mx), float(my - 4 * K), 260 * 0.6, NGHE))
                    return
                q = np.zeros((H, W), np.float32)
                cv2.circle(q, (int(mx), int(my - 4 * K)), 260, 1.0, -1)
                self.sang = np.maximum(self.sang, C.mem(q, 80.0))
                self.tr.quang(mx, my - 10 * K, 46 * K, NGHE, a=0.42, kieu="nhan", mu=1.3)
            return
        if loai == "de_ren":
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            # bệ đá phủ đúng khối ô (đọc được là vật chặn), đe + khối sắt nung + búa đứng trên bệ
            r = C.khoi_3_4(self.tr, self._chan_huu_co(cells, m, seed), 18, seed, "da", bong_dx=20, bong_dy=14)
            self.gan_hang(r["S"], cells, 18)
            cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.55)
            cy -= 18
            kk = K * (max(xs) - min(xs) + 1) / 3.3
            self.ve_lop(lambda t: D.de_ren(t, cx, cy, kk, rong=0.9), cells=cells, nang=150, bong=False)
            q = np.zeros((H, W), np.float32)
            cv2.circle(q, (int(cx), int(cy - 20 * K)), 150, 1.0, -1)
            self.sang = np.maximum(self.sang, C.mem(q, 50.0) * 0.75)
            return
        if loai == "dong_xi":
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            r = C.khoi_3_4(self.tr, self._chan_huu_co(cells, m, seed), 10, seed, "da", mat_mau=GIAY_TOI, bong_dx=18, bong_dy=12)
            self.gan_hang(r["S"], cells, 10)
            cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.8)
            wu = (max(xs) - min(xs) + 1) * 16
            self.ve_lop(lambda t: D.dong_xi(t, cx, cy, wu, K, seed), cells=cells, nang=int(wu * K * 0.5), bong=False)
            q = np.zeros((H, W), np.float32)
            cv2.circle(q, (int(cx), int(cy - 14 * K)), 150, 1.0, -1)
            self.sang = np.maximum(self.sang, C.mem(q, 60.0) * 0.8)
            return
        if loai == "kien_hang":
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            r = C.khoi_3_4(self.tr, C.mem(m, 5.0, self.n_lo, 0.15), 8, seed, "da", mat_mau=GIAY_TOI, bong_dx=18, bong_dy=12)
            self.gan_hang(r["S"], cells, 8)
            cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.85)
            wu = (max(xs) - min(xs) + 1) * 16 - 2
            hu = (max(ys) - min(ys) + 1) * 16 * 0.85
            self.ve_lop(lambda t: D.kien_hang(t, cx, cy, wu, hu, K, seed), cells=cells, nang=int(hu * K), bong=False)
            return
        if loai in ("cot_da", "cot_da_lon"):
            self._cot_da(cells, m, seed, lon=(loai == "cot_da_lon"))
            return
        if loai == "ghe_lat_up":
            self._ghe_up(cells, m, seed)
            return
        if loai == "da_hinh_ran":
            self._da_ran(cells, m, seed)
            return
        # đá (ghềnh) — mặc định; san_ho_vong: đá san hô; mo_neo: đá + mỏ neo; ghenh_ha_bam: ghềnh lớn hà bám
        mat = None
        if loai == "san_ho_vong":
            mat = SON_NHAT
        F = self._chan_huu_co(cells, m, seed)
        cao = 34 if len(cells) > 2 else 26
        if loai == "ghenh_ha_bam":
            cao = 48
        if loai == "coc_da":
            # cột đá lẻ: chân thu nhỏ trong ô (vẫn phủ ≥ 70% ô va chạm), cao hơn
            F = C.mem(C.co_lai(m, 3), 6.0, self.n_lo, 0.3)
            cao = 40
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", mat_mau=mat, bong_dx=22, bong_dy=15)
        self.gan_hang(r["S"], cells, cao)
        if loai == "san_ho_vong":
            self._san_ho_tren(r["T"], seed)
        if loai == "mo_neo":
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            cx, cy = self.P((min(xs) + max(xs) + 1) / 2, (min(ys) + max(ys) + 1) / 2 - 0.35)
            self.ve_lop(lambda t: D.mo_neo(t, cx, cy - 10 * K, K * 2.3, 0.35), cells=cells, nang=cao + 120, bong=True)
            self._xich_neo(cx, cy, seed)
        elif loai == "ghenh_ha_bam" or (len(cells) >= 4 and random.Random(seed).random() < 0.35 and self.L.chuong not in (2, 3)):
            # rong rủ mép đá gần nước, hà bám
            self._ha_bam(r["T"], seed)

    def _thach_nhu(self, cells, m, seed):
        """Cụm thạch nhũ (hang): ĐẾ khối đá 3/4 phủ kín đúng các ô `#` (đọc được là vật chặn đi + chặn đạn), măng đá mực
        mọc trên mặt đế — mỗi cột ô một măng, cao thấp xen kẽ, măng giữa to nhất."""
        F = self._chan_huu_co(cells, m, seed)
        cao = 30
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", mat_mau=GIAY_TOI, bong_dx=20, bong_dy=14)
        C.in_vung(self.tr, C.co_lai(r["T"], 6), MUC, 0.32, van=0.4)    # mặt đế ẩm tối hơn sàn hang
        self.gan_hang(r["S"], cells, cao)
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        w = max(xs) - min(xs) + 1
        n = 1 if w <= 2 else 2
        thu =sorted(range(n), key=lambda i: abs(i - (n - 1) / 2))   # giữa trước (to nhất)
        for rank, i in enumerate(thu):
            fx = (i + 0.5) / n
            cx, cy = self.P(min(xs) + w * fx, max(ys) + 0.62 - (i % 2) * 0.22)
            s = K * (1.55 - 0.18 * rank) if n > 1 else K * 1.35
            ve = D2.thach_nhu_rong if self.L.chuong == 2 else D.thach_nhu     # chương 2: măng khoét trong (duyệt 28/10 mục 6)
            self.ve_lop(lambda t, cx=cx, cy=cy, s=s, i=i, ve=ve: ve(t, cx, cy - cao, s, seed + i, rong=0.9),
                        cells=cells, nang=200, bong=False)

    def _chan_huu_co(self, cells, m, seed):
        """Chân khối hữu cơ: hợp các khối tròn méo quanh từng ô (lệch, xoay theo seed) + lõi ô; mép lượn, không vuông."""
        rnd = random.Random(seed + 77)
        b = C.co_lai(m, 10) * 1.0
        for (x, y) in cells:
            cx, cy = self.P(x + 0.5 + rnd.uniform(-0.12, 0.12), y + 0.5 + rnd.uniform(-0.12, 0.12))
            P = khoi_tron(cx, cy, O * rnd.uniform(0.58, 0.7), O * rnd.uniform(0.55, 0.66), 9, 0.32, rnd.randint(0, 9999),
                          goc=rnd.uniform(0, 6.28))
            q = np.zeros((H, W), np.float32)
            cv2.fillPoly(q, [np.array(P, np.int32)], 1.0)
            b = np.maximum(b, q)
        return C.mem(b, 7.0, self.n_lo, 0.45)

    def _san_ho_tren(self, T, seed):
        rnd = random.Random(seed)
        ys, xs = np.nonzero(C.co_lai(T, 10) > 0.5)
        if len(xs) == 0:
            return
        for i in range(max(2, len(xs) // 9000)):
            j = rnd.randrange(len(xs))
            D.san_ho(self.tr, float(xs[j]), float(ys[j]) + 10, 3.0, seed + i, vien=0.6)
        # lỗ san hô: chấm mực
        def f(v):
            for _ in range(len(xs) // 500):
                j = rnd.randrange(len(xs))
                v.tron(float(xs[j]), float(ys[j]), rnd.uniform(2.2, 4.0))
        C.in_vung(self.tr, C.ve_ca_to(self.tr, f, 2) * T, MUC, 0.8)

    def _cot_da(self, cells, m, seed, lon=False):
        """Cột đá biển: khối cao (mặt trước 64–84 px) — cột lớn khắc dải sóng Đông Sơn trên mặt trước."""
        F = self._chan_huu_co(cells, m, seed)
        cao = 84 if lon else 64
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", bong_dx=30, bong_dy=20)
        self.gan_hang(r["S"], cells, cao)
        mt = np.clip(r["S"] - r["T"], 0, 1)
        if lon:
            ys, xs = np.nonzero(mt > 0.5)
            if len(xs):
                y0 = int(np.percentile(ys, 30))
                band = np.zeros((H, W), np.float32)
                band[y0 - 4:y0 + 26, :] = 1
                duc = C.hoa_van_song(self.tr, seed + 1, 70.0, 30.0, y_bat_dau=float(y0) - 6)
                C.in_vung(self.tr, duc * band * C.co_lai(mt, 6), GIAY, 0.9, kieu="phu")
                C.in_vung(self.tr, (np.abs(np.arange(H) - (y0 - 8))[:, None] < 2).astype(np.float32) * C.co_lai(mt, 4), GIAY, 0.9, kieu="phu")
        if self.L.chuong not in (2, 3):      # hà bám / rong: chỉ đá biển chương 1
            self._ha_bam(r["T"], seed)
        return r

    def _ghe_up(self, cells, m, seed):
        """Ghe chài lật úp: đáy ghe vồng mực, ván đục dọc, sống ghe giữa, mũi/lái nhọn."""
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        x0, x1 = min(xs), max(xs) + 1
        y0, y1 = min(ys), max(ys) + 1
        cx, cy = self.P((x0 + x1) / 2, (y0 + y1) / 2)
        hx = (x1 - x0) * O * 0.62
        hy = (y1 - y0) * O * 0.62
        P = [(cx + math.cos(a) * hx * (1.0 if abs(math.cos(a)) < 0.92 else 1.06),
              cy + math.sin(a) * hy * (abs(math.sin(a)) ** 0.25 if True else 1)) for a in np.linspace(0, 2 * math.pi, 40, endpoint=False)]
        q = np.zeros((H, W), np.float32)
        cv2.fillPoly(q, [np.array(P, np.int32)], 1.0)
        F = np.maximum(C.mem(q, 4.0), C.mem(m, 7.0) * 0.98)
        cao = 30
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", bong_dx=22, bong_dy=15)
        self.gan_hang(r["S"], cells, cao)
        T = r["T"]
        C.in_vung(self.tr, C.co_lai(T, 8), MUC, 0.86, mep=0.3, lo=0.45)

        def van(v):
            for k in range(-3, 4):
                yy = cy - cao + k * hy / 3.4
                v.net([(cx - hx * 0.95, yy + abs(k) * 2), (cx, yy - 3), (cx + hx * 0.95, yy + abs(k) * 2)], 2.4, 2.4)
            v.net([(cx - hx, cy - cao), (cx + hx, cy - cao)], 5.0, 5.0)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, van, 2) * C.co_lai(T, 10), GIAY_TOI, 0.8, kieu="phu")
        C.in_vung(self.tr, C.vien_trong(C.co_lai(T, 8), 3.0), MUC, 1.0)

    def _da_ran(self, cells, m, seed):
        """Mỏm đá hình đầu rắn (thuồng luồng hóa đá): khối đá + mắt đục, vảy đục, miệng khe."""
        F = self._chan_huu_co(cells, m, seed)
        cao = 40
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", bong_dx=22, bong_dy=15)
        self.gan_hang(r["S"], cells, cao)
        T = r["T"]
        ys, xs = np.nonzero(T > 0.5)
        if len(xs) == 0:
            return
        cx, cy = float(xs.mean()), float(ys.mean())
        ex = cx + (xs.max() - cx) * 0.45
        rnd = random.Random(seed)

        def f(v):
            # vảy: hàng cung đục
            for yy in range(int(ys.min()) + 20, int(ys.max()) - 10, 22):
                for xx in range(int(xs.min()) + 12, int(xs.max()) - 8, 26):
                    v.net([(xx - 10, yy), (xx, yy + 7), (xx + 10, yy)], 2.2, 2.2)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, f, 2) * C.co_lai(T, 10), MUC, 0.85)
        e = np.zeros((H, W), np.float32)
        cv2.ellipse(e, (int(ex), int(ys.min() + (ys.max() - ys.min()) * 0.28)), (14, 9), -20, 0, 360, 1.0, -1)
        C.in_vung(self.tr, C.mem(e, 1.5), MUC, 1.0)
        e2 = np.zeros((H, W), np.float32)
        cv2.ellipse(e2, (int(ex - 3), int(ys.min() + (ys.max() - ys.min()) * 0.28 - 2)), (5, 3), -20, 0, 360, 1.0, -1)
        C.in_vung(self.tr, C.mem(e2, 1.0), TRANG, 1.0, kieu="phu")

    def _xich_neo(self, cx, cy, seed):
        """Xích neo kéo lê trên cát về phía nước gần nhất (trang trí thấp, kể chuyện: Ngư Tinh kéo đứt thuyền)."""
        ys, xs = np.nonzero(self.m_sau > 0.5)
        if len(xs) == 0:
            return
        j = int(np.argmin((xs - cx) ** 2 + (ys - cy) ** 2))
        tx, ty = float(xs[j]), float(ys[j])
        rnd = random.Random(seed + 3)
        n = int(math.hypot(tx - cx, ty - cy) / 26)

        def f(v):
            for i in range(1, n):
                t = i / n
                x = cx + (tx - cx) * t + math.sin(t * 7.0) * 26
                y = cy + (ty - cy) * t + math.cos(t * 5.0) * 14
                if i % 2:
                    v.vong(x, y, 9, 3.4)
                else:
                    v.elip(x, y, 11, 5)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau * 0.6), MUC, 0.8, mep=0.3, lo=0.3)

    def _ha_bam(self, T, seed):
        rnd = random.Random(seed + 5)
        ys, xs = np.nonzero(C.co_lai(T, 6) > 0.5)
        if len(xs) == 0:
            return

        def f(v):
            for _ in range(min(40, len(xs) // 400)):
                j = rnd.randrange(len(xs))
                v.vong(float(xs[j]), float(ys[j]), rnd.uniform(3, 5), 1.6)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, f, 2) * T, MUC, 0.7)

    def _thuyen(self, cells, m, seed):
        """Cụm `#` dài → thân thuyền Đông Sơn bị Ngư Tinh cắn (điểm nhấn 'Thuyền Bị Nuốt'). Thân là KHỐI 3/4 phủ đúng chân cụm
        (đọc được là vật chặn): mặt trên sàn ván, mạn mực đục dải tam giác + vòng tròn kiểu thuyền trên trống đồng, mũi đầu chim Lạc,
        đuôi lông chim, cột buồm gãy + buồm son rách; đầu gãy có sườn lộ và vết răng."""
        rnd = random.Random(seed)
        xs = np.array([c[0] + 0.5 for c in cells])
        ys = np.array([c[1] + 0.5 for c in cells])
        mx, my = xs.mean(), ys.mean()
        # trục: theo mọi ô `#` của điểm nhấn than_thuyen (hai nửa thuyền bị cắn chung một trục), không có thì theo cụm
        tat_ca = [(x_, y_) for x_, y_ in zip(xs, ys)]
        tc = []
        for dd in self.L.diem_nhan:
            if dd.get("loai") in DN_THUYEN:
                tc += [(x + 0.5, y + 0.5) for y in range(dd["y"], dd["y"] + dd.get("h", 1))
                       for x in range(dd["x"], dd["x"] + dd.get("w", 1)) if self.L.o(x, y) == "#"]
        tat_ca = tc or tat_ca
        ax_ = np.array(tat_ca)
        cov = np.cov(ax_.T)
        ev, evec = np.linalg.eigh(cov)
        v = evec[:, 1]
        if v[0] < 0:
            v = -v
        nvec = np.array([-v[1], v[0]])
        goc_ = [(cx + dx, cy + dy) for cx, cy in zip(xs, ys) for dx in (-0.5, 0.5) for dy in (-0.5, 0.5)]
        pr = [((px - mx) * v[0] + (py - my) * v[1], (px - mx) * nvec[0] + (py - my) * nvec[1]) for px, py in goc_]
        smin, smax = min(p[0] for p in pr), max(p[0] for p in pr)
        tmax = max(abs(p[1]) for p in pr) * 0.9
        # đầu gãy: phía gần cụm cùng điểm nhấn còn lại (thuyền bị cắn đôi); không có thì gãy ở giữa
        gay = 0
        khac = []
        sc = set(cells)
        la_mui = False
        for dd in self.L.diem_nhan:
            if dd.get("loai") in DN_THUYEN:
                vung = [(x, y) for y in range(dd["y"], dd["y"] + dd.get("h", 1)) for x in range(dd["x"], dd["x"] + dd.get("w", 1))]
                if dd.get("loai") == "mui_thuyen_gay" and len(sc & set(vung)) >= max(1, len(sc) // 2):
                    la_mui = True
                for (x, y) in vung:
                    if self.L.o(x, y) == "#" and (x, y) not in sc:
                        khac.append((x + 0.5, y + 0.5))
        if khac:
            ox_ = np.mean([k[0] for k in khac])
            oy_ = np.mean([k[1] for k in khac])
            gay = 1 if ((ox_ - mx) * v[0] + (oy_ - my) * v[1]) > 0 else -1
        smid = (smin + smax) / 2
        half = (smax - smin) / 2 + 0.15
        pts = []
        N = 28
        for i in range(N + 1):
            u = -1 + 2 * i / N
            if gay and u * gay > 0:
                w = tmax * (1 - 0.15 * abs(u) ** 3)
            else:
                w = tmax * max(0.0, 1 - abs(u) ** 2.2) ** 0.55
            pts.append((smid + u * half, w))
        for i in range(N, -1, -1):
            u = -1 + 2 * i / N
            if gay and u * gay > 0:
                w = tmax * (1 - 0.15 * abs(u) ** 3)
            else:
                w = tmax * max(0.0, 1 - abs(u) ** 2.2) ** 0.55
            pts.append((smid + u * half, -w * 0.92))
        # đầu gãy: răng cưa
        def cell_px(s_, t_):
            x = mx + v[0] * s_ + nvec[0] * t_
            y = my + v[1] * s_ + nvec[1] * t_
            return self.P(x, y)
        P = [cell_px(s_, t_) for s_, t_ in pts]
        lens = np.zeros((H, W), np.float32)
        cv2.fillPoly(lens, [np.array(P, np.int32)], 1.0)
        F = np.maximum(C.mem(lens, 4.0), C.mem(m, 7.0, self.n_lo, 0.2) * 0.98)
        cao = 40
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", mat_mau=GIAY_TOI, bong_dx=22, bong_dy=15)
        T = r["T"]
        self.gan_hang(r["S"], cells, cao)
        # lòng thuyền tối (mực) + sườn đục trắng; mạn thuyền (vành) là dải giấy viền mực
        Ti = C.co_lai(T, 14)
        C.in_vung(self.tr, Ti, MUC, 0.88, mep=0.3, lo=0.45)

        def suon(vv):
            for k in range(14):
                s_ = smin + (smax - smin) * (k + 0.5) / 14
                gan_gay = bool(gay) and (s_ - smid) * gay > half * 0.5
                a_ = cell_px(s_, -tmax * 1.1)
                b_ = cell_px(s_, tmax * 1.1)
                vv.net([(a_[0], a_[1] - cao), ((a_[0] + b_[0]) / 2, (a_[1] + b_[1]) / 2 - cao + 6), (b_[0], b_[1] - cao)],
                       5.0 if gan_gay else 3.4, 2.0)
            for k in (-1, 1):
                a_ = cell_px(smin - 0.5, k * tmax * 0.35)
                b_ = cell_px(smax + 0.5, k * tmax * 0.35)
                vv.net([(a_[0], a_[1] - cao), (b_[0], b_[1] - cao)], 2.0, 2.0)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, suon, 2) * Ti, GIAY_TOI, 0.8, kieu="phu")
        C.in_vung(self.tr, C.vien_trong(Ti, 3.2), MUC, 1.0)
        if gay:
            # vết răng Ngư Tinh: hàng răng cưa giấy cắn vào đầu gãy
            def rang(vv):
                for k in range(-3, 4):
                    a_ = cell_px(smid + gay * (half - 0.05), k * tmax / 3.3)
                    b_ = cell_px(smid + gay * (half - 0.75), (k + 0.5) * tmax / 3.3)
                    c_ = cell_px(smid + gay * (half - 0.05), (k + 1) * tmax / 3.3)
                    vv.poly([(a_[0], a_[1] - cao), (b_[0], b_[1] - cao), (c_[0], c_[1] - cao)])
            C.in_vung(self.tr, C.ve_ca_to(self.tr, rang, 2) * T, GIAY, 0.95, kieu="phu")
        # dải hoa văn mạn thuyền (đục trên mặt mạn mực): tam giác + vòng tròn xen kẽ
        Tb = T > 0.5
        mt = np.clip(r["S"] - T, 0, 1) > 0.5

        def dai(vv):
            k_ = 0
            for x in range(6, W - 6, 26):
                col = Tb[:, x]
                for yb in np.nonzero(col[:-1] & ~col[1:])[0]:
                    yb = int(yb)
                    if yb + cao - 4 < H and mt[min(H - 1, yb + cao // 2), x]:
                        yc = yb + cao * 0.5
                        if k_ % 2 == 0:
                            vv.poly([(x - 7, yc - 6), (x + 7, yc - 6), (x, yc + 7)])
                        else:
                            vv.vong(x, yc, 6, 2.2)
                            vv.tron(x, yc, 2.0)
                        k_ += 1
                        vv.net([(x - 13, yb + 6), (x + 13, yb + 6)], 2.0, 2.0)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, dai, 2) * np.clip(r["S"] - T, 0, 1), GIAY, 0.9, kieu="phu")
        # vector: mũi chim Lạc, đuôi, cột buồm + buồm, vết răng
        mui = -gay if gay else (1 if rnd.random() < 0.5 else -1)
        # hai nửa: nửa trên (y nhỏ) giữ mũi chim, nửa dưới giữ đuôi lông chim
        nua_duoi = bool(khac) and my > np.mean([k[1] for k in khac])
        if any(dd.get("loai") == "mui_thuyen_gay" for dd in self.L.diem_nhan) and khac:
            nua_duoi = not la_mui   # nửa "mũi thuyền gãy" giữ đầu chim (chổng lên), nửa kia giữ đuôi + buồm
        tip = cell_px(smid + mui * (half + 0.05), 0)
        tip = (tip[0], tip[1] - cao)
        huong = math.atan2(v[1] * mui, v[0] * mui)

        def ve(t):
            lat = math.cos(huong) < 0
            Tm = None
            from kg_khac import Bien
            from kg_hinh import Hinh
            if not nua_duoi:
                # mũi: cổ vươn ra theo trục rồi cong lên + đầu chim Lạc mỏ dài hướng ra ngoài (nối liền mũi thuyền)
                ux, uy = abs(math.cos(huong)), math.sin(huong)
                Tm = Bien(tip[0], tip[1], K, lat)
                Hm = Hinh(Tm, 0.9, seed)
                p1 = (-ux * 3, -uy * 3)
                p2 = (ux * 4, uy * 4 - 4)
                p3 = (ux * 6, uy * 6 - 12)
                Hm.net([p1, p2, p3], 4.2, 2.4, muot_n=3)
                hx, hy = p3
                Hm.khoi(D.tron(hx + 0.6, hy - 1.2, 3.0))
                Hm.khoi([(hx + 1.8, hy - 2.8), (hx + 15, hy + 0.2), (hx + 2.0, hy + 0.4)])
                Hm.phan(D.tron(hx + 0.9, hy - 1.8, 1.0, n=8), TRANG, vien=0.3)
                Hm.net([(hx - 0.6, hy - 3.6), (hx - 4.5, hy - 9)], 1.1, 0.2)
                Hm.in_len(t)
            if not gay or nua_duoi:
                # đuôi lông chim ở đầu kia (nửa dưới: ở đầu không gãy)
                tl = cell_px(smid + (mui if nua_duoi else -mui) * (half + 0.05), 0)
                Ht = Hinh(Bien(tl[0], tl[1] - cao, K, not lat), 0.85, seed)
                for a in (-70, -48, -26):
                    rr = math.radians(a)
                    Ht.net([(0, 0), (math.cos(rr) * 11, math.sin(rr) * 11)], 2.0, 0.4)
                Ht.in_len(t)
            # cột buồm gãy + buồm son rách vắt trên sàn
            mpos = cell_px(smid - mui * half * 0.15, tmax * 0.2)
            Hb = Hinh(Bien(mpos[0], mpos[1] - cao, K, lat), 0.9, seed)
            sail = [(-7, -1), (12, -20), (24, -9), (15, -5), (19, 2), (4, 1), (-3, 5)]
            Hb.phan(sail, SON)
            Hb.gach(sail, khoang=1.1, day=0.42, tu=0.5)
            Hb.net([(-5, 2), (14, -18)], 1.5)
            Hb.in_len(t)
        self.ve_lop(ve, cells=cells, nang=cao + 80, bong=False)
        self.ghi_chu.append(f"thuyền đắm trên cụm {len(cells)} ô, góc {math.degrees(math.atan2(v[1], v[0])):.0f}°, gãy {gay}")

    def _vach_lo(self, d):
        """Vách đá có hang (lỗ tối hình vòm trên mặt vách lồi) — chỉ hình."""
        cells = [(x, y) for y in range(d["y"], d["y"] + d.get("h", 1)) for x in range(d["x"], d["x"] + d.get("w", 1))
                 if self.L.o(x, y) == "#"]
        if not cells:
            return
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        cx, cy = self.P(max(xs) + 0.55, (min(ys) + max(ys) + 1) / 2)
        q = np.zeros((H, W), np.float32)
        cv2.ellipse(q, (int(cx - 18), int(cy)), (26, 40), 0, 0, 360, 1.0, -1)
        C.in_vung(self.tr, C.mem(q, 2.0) * (self.vung_choi(0) < 0.5), MUC, 1.0, kieu="phu")
        C.in_vung(self.tr, np.clip(C.no_ra(C.mem(q, 2.0), 5) - C.mem(q, 2.0), 0, 1) * (self.vung_choi(0) < 0.5), GIAY_TOI, 0.8, kieu="phu")

    def _dang_day(self):
        """Đăng đáy: cờ vải chàm trên các cọc sát lưới `n` (điểm nhấn Cọc Đáy)."""
        dn = self._dn("dang_day")
        if not dn:
            return
        coc = self._cac_o("|")
        luoi = set(self._cac_o("n"))
        for (x, y) in coc:
            if any((x + dx, y + dy) in luoi for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                cx, cy = self.P(x + 0.5, y + 0.9)

                def co(t, cx=cx, cy=cy, x=x):
                    from kg_khac import Bien
                    from kg_hinh import Hinh
                    H_ = Hinh(Bien(cx, cy, K), 0.8, self.seed + x)
                    H_.net([(-2.4, -22), (-2.8, -34)], 1.4)
                    lat = 1 if x < GW / 2 else -1
                    fl = [(-2.8, -34), (-2.8 + lat * 11, -32), (-2.8 + lat * 8, -29.5), (-2.8 + lat * 12, -26.5), (-2.8, -27)]
                    H_.phan(fl, CHAM)
                    H_.gach(fl, khoang=1.1, day=0.4, tu=0.55)
                    H_.in_len(t)
                self.ve_lop(co, hang=y, bong=False)

    # ---- cọc đáy, lưới đáy
    def _coc_day(self):
        coc = self._cac_o("|")
        if not coc:
            return
        if self.L.chuong == 3:
            # chương 3: rễ phụ cây đa buông (THIET_KE_MAN §4.1), cành ngang nối ô kề trái/phải
            s_ = set(coc)
            for (x, y) in coc:
                cx, cy = self.P(x + 0.5, y + 0.9)
                tr_, ph_ = (x - 1, y) in s_, (x + 1, y) in s_
                self.ve_lop(lambda t, cx=cx, cy=cy, s=x * 7 + y, a=tr_, b=ph_: D3.re_phu(t, cx, cy, K, self.seed + s, a, b), hang=y,
                            bong=False)
            return
        if self.L.chuong == 2:
            # chương 2: hàng rào tre đan thưa (THIET_KE_MAN §4.1), nẹp ngang nối ô rào kề trái/phải — không lưới đáy
            s_ = set(coc)
            for (x, y) in coc:
                cx, cy = self.P(x + 0.5, y + 0.9)
                tr_, ph_ = (x - 1, y) in s_, (x + 1, y) in s_
                self.ve_lop(lambda t, cx=cx, cy=cy, s=x * 7 + y, a=tr_, b=ph_: D2.rao_tre(t, cx, cy, K, self.seed + s, a, b), hang=y,
                            bong=False)
            return
        for (x, y) in coc:
            cx, cy = self.P(x + 0.5, y + 0.9)
            self.ve_lop(lambda t, cx=cx, cy=cy, s=x * 7 + y: D.coc_day(t, cx, cy, K, self.seed + s), hang=y, bong=False)
        # lưới đáy giăng giữa các cọc kề nhau theo đường chéo (hình phễu)
        s = set(coc)
        for (x, y) in coc:
            for dx, dy in ((1, 1), (-1, 1), (0, 1)):
                if (x + dx, y + dy) in s:
                    a = self.P(x + 0.5, y + 0.9)
                    b = self.P(x + dx + 0.5, y + dy + 0.9)
                    self.ve_lop(lambda t, a=a, b=b: D.luoi_giua_coc(t, a, b, K, 12.0), hang=y + dy, bong=False)

    def _coc_luoi(self):
        """Chơi thử lượt 2 (GĐMT): "lưới phòng 2 (c1_08) là hai chữ nhật gạch chéo phẳng, phòng có cọc đáy thì lưới căng cọc đẹp" →
        mọi cụm lưới `n` có BỘ CỌC-DÂY-PHAO như lưới đáy: cọc tre ở mép trên/dưới cụm (mỗi 2 ô + hai góc), dây giềng võng nối đầu cọc,
        lưới buông dưới dây, phao nghệ. Chỉ là hình (xếp theo y với nhân vật); ô lưới vẫn là sprite sàn của F (vat_the/luoi.png)."""
        o = self._cac_o("n")
        if not o or self.L.chuong in (2, 3):      # chương 2: `n` là bùn đầm; chương 3: dây leo (in vào sàn ở _san_c3) (in vào sàn ở _san_c2), không cọc lưới
            return
        arr = np.zeros((GH, GW), bool)
        for (x, y) in o:
            arr[y, x] = True
        lab, n = ndimage.label(arr)
        for kk in range(1, n + 1):
            ys, xs = np.nonzero(lab == kk)
            x0, x1, y0, y1 = int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())
            vxs = list(range(x0, x1 + 2, 2))
            if vxs[-1] != x1 + 1:
                vxs.append(x1 + 1)
            for vy, hang in ((y0, y0 - 1), (y1 + 1, y1)):
                goc = [self.P(vx, vy + 0.05) for vx in vxs]
                self.ve_lop(lambda t, goc=goc, sd=self.seed + 701 + kk * 13 + vy: self._ve_coc_luoi(t, goc, sd), hang=hang,
                            bong=True, bong_dx=14, bong_dy=10)

    def _ve_coc_luoi(self, t, goc, seed):
        from kg_hinh import Hinh as _H
        from kg_khac import Bien as _B
        from kg_khac import tron as _tron
        rnd = random.Random(seed)
        cao = 15.0 * K
        H_ = _H(_B(0, 0, 1.0), 0.0, seed)
        dinh = [(x + 0.7 * K, y - cao + rnd.uniform(-1.5, 1.5) * K) for (x, y) in goc]
        phao = []
        for a, b in zip(dinh, dinh[1:]):
            n = 12
            day = [(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u + 4.0 * K * math.sin(math.pi * u)) for u in [i / n for i in range(n + 1)]]
            day_duoi = [(x, y + 7.5 * K + 1.5 * K * math.sin(math.pi * i / n)) for i, (x, y) in enumerate(day)]
            H_.net(day, 0.75 * K)
            H_.net(day_duoi, 0.45 * K)
            for i in range(n + 1):
                H_.net([day[i], day_duoi[min(n, i + 2)]], 0.3 * K)
                H_.net([day[i], day_duoi[max(0, i - 2)]], 0.3 * K)
            phao += [day[n // 3], day[2 * n // 3]]
        for (x, y), (dx, dy) in zip(goc, dinh):
            H_.net([(x, y), (dx, dy - 2.0 * K)], 1.9 * K, 1.5 * K)
            m = int(abs(y - dy) / (5 * K))
            for i in range(1, m + 1):
                yy = y + (dy - y) * i / (m + 1)
                xx = x + (dx - x) * i / (m + 1)
                H_.khac([(xx - 0.95 * K, yy), (xx + 0.95 * K, yy)], 0.35 * K, het=True)
        H_.in_len(t, nen_giay=False)
        H2 = _H(_B(0, 0, 1.0), 0.45 * K, seed + 1)
        for (x, y) in phao:
            H2.phan(_tron(x, y + 1.5 * K, 1.6 * K, 1.2 * K, n=10), NGHE)
        H2.in_len(t)

    def _dao_cu_le(self):
        """Đạo cụ trên vách/lề (không chặn gì thêm): lưới phơi, bếp lửa, cột chim Lạc, thuyền xa trên biển lề trên."""
        L = self.L
        rnd = random.Random(self.seed + 101)
        if L.san == "hang" or L.chuong == 3:
            return
        # bếp lửa trên cao nguyên vách (chỉ hình + quầng sáng) — một bên
        T = getattr(self, "T_vach", None)
        if T is not None and L.loai != "mieu":
            # đặt trên chính mặt vách THẤY ĐƯỢC ở màn rộng 270 (x ∈ [−5, 12] hoặc [244, 261] px logic), bếp rộng ±7 px logic
            # nên cần mặt vách đặc cả bề ngang; thử hai bên, nhiều hàng, lấy chỗ đầu tiên đủ chỗ
            ben0 = rnd.choice([-1, 1])
            hang_thu = [rnd.uniform(14, 21) for _ in range(6)]
            dat = None
            for ben in (ben0, -ben0):
                for y in hang_thu:
                    for xl in ((2.0, 0.0, 4.0) if ben < 0 else (254.0, 256.0, 252.0)):
                        cx, cy = OX + xl * K, OY + y * O
                        x0, x1 = int(cx - 8 * K), int(cx + 8 * K)
                        y0, y1 = int(cy - 4 * K), int(cy + 3 * K)
                        if 0 <= x0 and x1 < W and T[y0:y1, x0:x1].min() > 0.5:
                            dat = (cx, cy, y)
                            break
                    if dat:
                        break
                if dat:
                    break
            if dat:
                cx, cy, y = dat
                self.ve_lop(lambda t: D.lo_lua(t, cx, cy, 3.6, self.seed, lua=False), hang=int(y), bong=False)
                self.lua.append({"x": round((cx - OX) / K, 2), "y": round((cy - OY) / K - 1, 2), "co": 0.9, "loai": "bep"})
                self._vong_cham_tren(cx, cy - 14, 70, 110, NGHE, 0.6)
        # thuyền buồm xa ở lề trên (biển) — phông cảnh
        if L.o(4, -2) == "~":
            cx = OX + rnd.uniform(2, 13) * O
            cy = OY - rnd.uniform(1.2, 2.2) * O
            D.thuyen_dam(self.tr, cx, cy, 2.0, goc=0.0, lat=rnd.random() < 0.5, can=False, buom=True, bong=False)

    # ---- ánh sáng
    def _vong_cham_tren(self, cx, cy, r0, r1, mau, a=0.5):
        """Như _vong_cham nhưng in trên mặt vách (ánh lửa bếp trên cao nguyên vách): chấm nghệ cứng trên mực."""
        rnd = random.Random(self.seed + int(cx) + int(cy) * 3)

        def f(v):
            for k in range(2):
                rr = r0 + (r1 - r0) * k
                n = int(2 * math.pi * rr / (16 + k * 10))
                for i in range(n):
                    g = (i + rnd.uniform(-0.3, 0.3) + 0.5 * k) / n * 2 * math.pi
                    v.tron(cx + math.cos(g) * rr, cy + math.sin(g) * rr * 0.7, 3.6 - k * 1.2)
        m = C.ve_ca_to(self.tr, f, 2) * (self.vung_choi(0) < 0.5)
        C.in_vung(self.tr, m, mau, a, kieu="phu", mep=0.2)

    def _anh_sang(self):
        L = self.L
        # tối mép giấy hai góc dưới: gạch mực chéo thưa dần (in được bằng ván — không quầng mịn), chỉ ngoài vùng chơi
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        r = np.minimum(np.hypot(xx, yy - H), np.hypot(xx - W, yy - H)) / 560.0
        nguong = np.clip(1.0 - r, 0, 1) ** 1.3
        goc = C.van_gach(H, W, 9.0, 2.4, seed=17) * (nguong > 0.35 + 0.3 * self.n_lo)
        C.in_vung(self.tr, goc * (self.vung_choi(2) < 0.5), MUC, 0.55, mep=0.3)
        if L.chuong == 2:
            self._anh_sang_c2()
            return
        if L.chuong == 3:
            self._anh_sang_c3()
            return
        if L.toi < 0.999:
            # ánh sáng in thành BẬC SẮC (0 / 0,55 / 1 — như hai lượt ván), không dải mờ quanh đèn/cửa (review GĐMT C2)
            s_ = self.sang
            bac = np.clip((s_ - 0.30) / 0.03, 0, 1) * 0.55 + np.clip((s_ - 0.68) / 0.03, 0, 1) * 0.45
            # bóng tối IN BẰNG VÁN (chơi thử lượt 1: "mảng tối hang là lớp nhân mờ đục, đá lát trông bẩn"): chỉ nhân mực lạnh một nửa
            # độ tối, phần còn lại là gạch mực chéo dày ở vùng không được chiếu (bậc sáng nào thì gạch thưa theo bậc đó)
            C.lam_toi(self.tr, 1.0 - (1.0 - L.toi) * 0.55, bac)
            gach = C.van_gach(H, W, 10.0, 2.0, seed=self.seed % 13 + 29)
            C.in_vung(self.tr, gach * np.clip(1.0 - bac, 0, 1) * min(1.0, (1.0 - L.toi) * 1.6), MUC, 0.6, mep=0.3, lo=0.3)

    def _anh_sang_c2(self):
        """Chương 2 (duyệt mỹ thuật 28/10 mục 2): đêm in trên GIẤY NHUỘM CHÀM — độ tối là sắc giấy (_nhuom_cham_c2 lúc xuất), không gạch
        mực phủ toàn sàn. Gạch chéo chỉ còn làm BÓNG: dải hẹp quanh chân vách và chân đạo cụ khối. Nguồn sáng = vòng in (_vong_in_c2)."""
        L = self.L
        C.lam_toi(self.tr, 1.0 - (1.0 - L.toi) * 0.35, None)
        khoi = np.clip(L.mat_na_o(lambda c: c in "#D") + (self.phu > 0.4), 0, 1) * (1 - self.m_sau)
        if khoi.max() > 0:
            d = ndimage.distance_transform_edt(khoi < 0.5)
            dai = np.clip(1.0 - d / 34.0, 0, 1) * (khoi < 0.5) * self.vung_choi(0)
            dai = dai * (self.n_lo > 0.25 + 0.2 * (d / 34.0))          # mép bóng răng cưa theo nhiễu (dao cắt, không dải mờ)
            gach = C.van_gach(H, W, 10.0, 2.0, seed=self.seed % 13 + 29)
            C.in_vung(self.tr, gach * dai, MUC, 0.5, mep=0.3, lo=0.3)
        self._vong_in_c2()

    def _vong_in_c2(self):
        """Quầng sáng chương 2 IN BẰNG VÁN: 2–3 vòng đồng tâm mảnh, đứt quãng (mép dao), + chấm hạt ngà thưa dần ra ngoài — thay đĩa phẳng."""
        for i, (x, y, r, mau) in enumerate(self.den_c2):
            rnd = random.Random(self.seed + 1700 + i)

            def vong(v, x=x, y=y, r=r, rnd=rnd):
                for j, f in enumerate((0.42, 0.68, 0.94)):
                    rr = r * f
                    n = max(10, int(rr / 9))
                    a0 = rnd.uniform(0, 6.28)
                    for k in range(n):
                        if rnd.random() < 0.28:          # đứt quãng
                            continue
                        a1 = a0 + 6.2832 * k / n
                        a2 = a1 + 6.2832 / n * rnd.uniform(0.55, 0.85)
                        pts = [(x + math.cos(a1 + (a2 - a1) * t) * rr, y + math.sin(a1 + (a2 - a1) * t) * rr * 0.8) for t in (0, 0.33, 0.66, 1)]
                        v.net(pts, 0, wfn=lambda t, w=3.4 - j * 0.8: w * math.sin(math.pi * t) ** 0.35)

            def cham(v, x=x, y=y, r=r, rnd=rnd):
                b = 15.0
                for yy in np.arange(y - r, y + r + 1, b * 0.8):
                    lech = (int((yy - y) / (b * 0.8)) % 2) * b * 0.5
                    for xx in np.arange(x - r + lech, x + r + 1, b):
                        dd = math.hypot(xx - x, (yy - y) / 0.8) / r
                        if dd >= 0.95:
                            continue
                        rad = 3.4 * (1 - dd) ** 0.8 + rnd.uniform(-0.3, 0.3)
                        if rad > 0.7:
                            v.tron(xx + rnd.uniform(-1.5, 1.5), yy + rnd.uniform(-1.5, 1.5), rad)
            bb = (x - r - 8, y - r - 8, x + r + 8, y + r + 8)
            self.tr.sang(cham, bb, mau=GIAY, a=0.42)
            self.tr.sang(vong, bb, mau=mau, a=0.5)
        if self.den_c2:
            self.ghi_chu.append(f"chương 2: {len(self.den_c2)} quầng sáng in vòng + chấm hạt")

    # ---- lớp trước
    def _lop_truoc(self):
        if self.L.san == "hang":
            return
        rnd = random.Random(self.seed + 111)
        la = Tranh(W, H, ss=2, seed=self.seed % 991 + 5, giay=None, toi_mep=0.0)
        # Lá dừa phải THẤY ĐƯỢC trong khung nhìn thật 270 × 480 (phòng ở x = 7, y = 64 → lề trái/phải chỉ lộ 7 px logic, lề
        # dưới không lộ): gốc tàu ở lề ngoài màn, sống lá chạy DỌC vách (mép ô `#` sát vùng chơi), lá chét thò vào ô vách.
        # Bên nào vách dày hơn (≥ 2 ô) thì tàu chĩa ngang vào vách đó. Cắt theo vùng chơi + 6 px như trước.
        def do_day(y, ben):
            n = 0
            for i in range(GW):
                x = i if ben < 0 else GW - 1 - i
                if self.L.luoi[y][x] != "#":
                    break
                n += 1
            return n
        # M2 (c1_12: lò rèn 3 × 3 dựng trên vách trái bị tàu lá ngang che mất miệng lò): hàng có điểm nhấn khối (DN_KHOI) ±2 không
        # đặt tàu ngang; lá cũng bị cắt khỏi hộp điểm nhấn (+ 4 px logic) ở dưới.
        # Chỉ xét điểm nhấn LIỀN vách ngoài (hộp chạm dải vách tính từ mép phòng) → sơ đồ M1 không đổi.
        hang_dn = {-1: set(), 1: set()}
        dn_vach = []
        for dn in self.L.diem_nhan:
            if dn.get("loai") not in DN_KHOI:
                continue
            x0d, y0d = int(dn["x"]), int(dn["y"])
            x1d, y1d = x0d + int(dn.get("w", 1)) - 1, y0d + int(dn.get("h", 1)) - 1
            for ben in (-1, 1):
                if any((x0d <= do_day(yy, -1)) if ben < 0 else (x1d >= GW - 1 - do_day(yy, 1))
                       for yy in range(max(0, y0d), min(GH, y1d + 1))):
                    hang_dn[ben].update(range(y0d - 2, y1d + 3))
                    dn_vach.append(dn)
        ben_dau = rnd.choice((-1, 1))
        dat = []
        for ben in (ben_dau, -ben_dau):
            day = [(do_day(y, ben), y) for y in range(8, GH - 1)]
            sau = [d for d in day if d[0] >= 2 and d[1] not in hang_dn[ben]]
            if sau and rnd.random() < 0.8:
                d, y = max(sau, key=lambda e: (e[0], -abs(e[1] - 18)))
                dat.append(("ngang", ben, y + 0.5, d))
            yd = rnd.uniform(21.5, 25.5)
            if all(do_day(min(GH - 1, int(yd) - k), ben) >= 1 for k in range(5)):   # có vách dọc theo sống lá (không phải biển)
                dat.append(("doc", ben, yd, 1))
        for (kieu, ben, y, d) in dat:
            yp = OY + y * O
            la_fn = {2: D2.canh_tre, 3: D3.canh_la}.get(self.L.chuong, D.la_dua)     # chương 2: cành tre, chương 3: cành lá rừng
            if kieu == "doc":
                # sống lá dọc vách: gốc dưới lề ngoài màn, vươn lên theo vách, cong nhẹ vào phòng
                x = OX - 9 * K if ben < 0 else OX + GW * O + 9 * K
                goc = -1.42 if ben < 0 else -(math.pi - 1.42)
                la_fn(la, x, yp, 5.2, goc=goc, dai=60, seed=int(y * 7) + (1 if ben < 0 else 2),
                         cong=0.08 * (1 if ben < 0 else -1))
            else:
                x = OX - 20 * K if ben < 0 else OX + GW * O + 20 * K
                goc = rnd.uniform(-0.25, 0.1) if ben < 0 else math.pi + rnd.uniform(-0.1, 0.25)
                la_fn(la, x, yp, 4.0 + 0.8 * min(d, 3), goc=goc, dai=26 + 10 * min(d, 4), seed=int(y * 5) + 3,
                         cong=0.3 * (1 if ben < 0 else -1))
        # cắt: không che chỗ nhân vật đứng được (+ 6 px logic), không che đạn
        cam = self.vung_choi(6)
        for dn in dn_vach:
            a0, b0 = self.P(dn["x"], dn["y"] - 1.5)
            a1, b1 = self.P(dn["x"] + dn.get("w", 1), dn["y"] + dn.get("h", 1))
            cam[max(0, int(b0 - 4 * K)):int(b1 + 4 * K), max(0, int(a0 - 4 * K)):int(a1 + 4 * K)] = 1.0
        la.a *= (1 - cam)
        # tách khỏi vách mực: khe giấy 1,5 px logic quanh hình lá (lá mực trên vách mực vẫn đọc được, như nét khắc chừa giấy)
        a = la.a
        khe = np.clip(C.no_ra(a, 6) - a, 0, 1) * (1 - cam)
        t = self.truoc
        t.img[:] = 0
        t.a[:] = 0
        C.in_vung(t, khe, GIAY_TOI, 0.9, kieu="phu")
        al = a[..., None]
        a_moi = al + t.a[..., None] * (1 - al)
        t.img = np.where(a_moi > 1e-6, (al * la.img + t.a[..., None] * (1 - al) * t.img) / np.maximum(a_moi, 1e-6), 0)
        t.a = a_moi[..., 0]
        # gân lá đục trắng (sống + gân chét): nét dao mảnh trên mảng mực
        gan = np.clip(C.co_lai(a, 3) - C.co_lai(a, 5), 0, 1)
        C.in_vung(t, gan * (C.van_gach(H, W, 11.0, 1.6, goc=-1.1, seed=23) > 0.4), GIAY_TOI, 0.55, kieu="phu")
        # tỉ lệ lớp trước lọt khung nhìn thật (phòng ở x = 7 trong màn 270, y = 64 trong 480)
        vx0, vx1 = OX - 7 * K, OX + (270 - 7) * K
        vy0, vy1 = OY - 64 * K, OY + 416 * K
        tong = float(t.a.sum())
        self.truoc_thay = float(t.a[max(0, vy0):vy1, max(0, vx0):vx1].sum()) / tong if tong > 0 else 0.0

    # ------------------------------------------------------------ chương 2: đêm Long Biên & hang cáo (story-005)
    # docs/03 §4, docs/06 §2 ("Chương 2 Long Biên"), THIET_KE_MAN §4.1 / §4.3. Mọi hàm dưới đây CHỈ chạy khi sơ đồ có chuong = 2:
    # sơ đồ chương 1 nướng ra đúng từng byte như trước (kiểm bằng --kiem-tat-dinh c1_xx).

    def _la_vuc(self) -> bool:
        """Phòng có điểm nhấn `vuc_sau` (c2_12 Vực Đá): ô `~` là VỰC (đạn bay qua, chân không qua), không phải nước."""
        return self.L.chuong == 2 and bool(self._dn("vuc_sau"))

    def _vuc(self, m):
        """Vực đá đen: lòng vực mực đặc, vách vực phía bờ trên lộ mặt đá (3/4) gạch dọc, sương mờ bốc từ đáy (rất nhạt)."""
        C.in_vung(self.tr, m, MUC, 0.93, van=0.3)
        mat = np.clip(m - C.dich(m, 0, 70, lap=False), 0, 1)       # dải ngay dưới mép trên của vực = vách phía xa nhìn thấy
        mat = C.mem(mat, 3.0, self.n_lo, 0.35)
        C.in_vung(self.tr, mat, GIAY_TOI, 0.55, van=0.5)
        C.in_vung(self.tr, mat * C.van_gach(H, W, 9.0, 2.2, goc=1.45, seed=self.seed % 11), MUC, 0.7, mep=0.3, lo=0.3)
        ys, xs = np.nonzero(m > 0.5)
        if len(xs):
            D2.suong(self.tr, float(xs.min()) + 30, float(ys.min()) + 120, float(xs.max()) - 30, float(ys.max()) - 40, self.seed + 911, a=0.16)
        # mép vực sáng (duyệt mỹ thuật 28/10 mục 10): 1 nét giấy răng cưa ngay ngoài mép + 1 nét đứt mảnh trong lòng — quái thân mực
        # đứng sát vực không chìm vào mảng đen
        mc = (m > 0.5).astype(np.float32)
        ngoai = np.clip(ndimage.binary_dilation(mc > 0.5, iterations=7).astype(np.float32) - mc, 0, 1)
        rang = (self.n_lo > 0.32).astype(np.float32)
        C.in_vung(self.tr, ngoai * rang, GIAY, 0.8, kieu="phu", mep=0.3)
        trong = np.clip(mc - ndimage.binary_erosion(mc > 0.5, iterations=14).astype(np.float32), 0, 1)
        trong = trong * (1 - np.clip(mc - ndimage.binary_erosion(mc > 0.5, iterations=10).astype(np.float32), 0, 1))
        C.in_vung(self.tr, trong * (C.van_gach(H, W, 26.0, 8.0, goc=0.0, seed=self.seed % 7) > 0.5), GIAY, 0.45, kieu="phu")
        self.ghi_chu.append("vực đá (ô ~ của phòng vực)")

    def _le_tren_c2(self):
        """Lề trên ngoài trời chương 2 (phông cảnh sau bờ cửa, không luật): rặng tre đêm mực đặc — thân tre đục sáng, chùm lá — và vầng
        trăng điệp lấp sau lá. Chỉ ở trên mặt kè (y < OY − 44 px), vẽ TRƯỚC kè + cửa nên khung cửa / cột chim Lạc in đè lên."""
        rnd = random.Random(self.seed + 81)
        yy = np.arange(H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
        G = np.clip((OY - 44 + (self.n_lo - 0.5) * 30 - yy) / 6.0, 0, 1)
        C.in_vung(self.tr, G, MUC, 0.85, van=0.5)
        mx = OX + (rnd.uniform(1.5, 4.5) if rnd.random() < 0.5 else rnd.uniform(11.5, 14.5)) * O
        my = OY - rnd.uniform(130, 170)
        self.tr.sang(lambda v: v.tron(mx, my, 44), (mx - 50, my - 50, mx + 50, my + 50), mau=GIAY, a=0.9)

        def than(v):
            x = rnd.uniform(-20, 10)
            while x < W + 20:
                w_ = rnd.uniform(5, 9)
                ng = rnd.uniform(-14, 14)
                v.net([(x, OY - 30), (x + ng, -10)], w_, w_ * 0.8)
                x += rnd.uniform(26, 48)
        mt = C.ve_ca_to(self.tr, than, 2) * G
        C.in_vung(self.tr, mt, GIAY_TOI, 0.32, mep=0.3)
        dot = (C.van_gach(H, W, 34.0, 3.0, goc=0.0, seed=self.seed % 5) > 0.5).astype(np.float32)
        C.in_vung(self.tr, mt * dot, MUC, 0.8)

        def la(v):
            for _ in range(70):
                x, y = rnd.uniform(0, W), rnd.uniform(0, OY - 40)
                a = rnd.uniform(0.3, 2.8)
                L_ = rnd.uniform(20, 34)
                v.net([(x, y), (x + math.cos(a) * L_ * 0.5, y + math.sin(a) * L_ * 0.5 + 3), (x + math.cos(a) * L_, y + math.sin(a) * L_)], 0,
                      wfn=lambda t: 4.4 * math.sin(math.pi * min(1, t * 1.08)) ** 0.7 + 0.3)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, la, 2) * G, MUC, 0.95, mep=0.3)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, la, 2) * G, GIAY_TOI, 0.22, mep=0.3)

    def _san_c2(self, m_san):
        """Sàn đêm chương 2: ngoài trời là ĐẤT nện (giấy ố phủ lên nền cát, hạt mực), lối đình lát đá cũ (c2_11), bùn đầm ở ô `n`.
        Tương phản thấp (60% sàn sáng vừa để đạn nổi, THIET_KE_MAN §3.5)."""
        L = self.L
        if L.san == "cat":
            C.in_vung(self.tr, m_san, GIAY_TOI, 0.5, van=0.55)
            if L.id == "c2_11":
                C.in_san_da(self.tr, m_san, self.seed + 3, 120.0, nhat=True)
        mb = L.mat_na_o(lambda c: c == "n")
        if mb.max() > 0:
            mb = C.huu_co(mb, self.seed + 504, 26.0, 12.0, 4.0)
            C.in_vung(self.tr, mb, GIAY_TOI, 0.7, van=0.6)
            C.in_vung(self.tr, mb, MUC, 0.18, van=0.6)
            self._gon_trieu(mb)
            C.in_vung(self.tr, C.cham_in(self.tr, mb, self.seed + 505, 14.0, 1.4, 2.6), MUC, 0.3, lo=0.3)
            self.ghi_chu.append("bùn đầm (ô n)")

    def _net_san_c2(self, v, rnd, kind, cx, cy, g):
        """Một mô-típ trang trí sàn dày chương 2 (nét mực nhạt, không viền khép): vết chân cáo chín ngón, lá tre rụng, rơm vụn, sỏi,
        gạch vụn."""
        if kind == "vet_cao":
            for j in range(2):
                bx = cx + math.cos(g) * j * 22 + (j % 2) * math.sin(g) * 8
                by = cy + math.sin(g) * j * 22 - (j % 2) * math.cos(g) * 8
                D2.vet_cao(v, bx, by, g, 0.62)
        elif kind == "la_tre":
            for _ in range(rnd.randint(2, 3)):
                a = g + rnd.uniform(-1.2, 1.2)
                x, y = cx + rnd.uniform(-10, 10), cy + rnd.uniform(-6, 6)
                L_ = rnd.uniform(18, 26)
                v.net([(x, y), (x + math.cos(a) * L_ * 0.5, y + math.sin(a) * L_ * 0.5 + 2), (x + math.cos(a) * L_, y + math.sin(a) * L_)], 0,
                      wfn=lambda t: 3.2 * math.sin(math.pi * min(1, t * 1.08)) ** 0.7 + 0.2)
        elif kind == "rom":
            for _ in range(rnd.randint(4, 6)):
                a = g + rnd.uniform(-0.5, 0.5)
                x, y = cx + rnd.uniform(-12, 12), cy + rnd.uniform(-7, 7)
                L_ = rnd.uniform(14, 26)
                v.net([(x, y), (x + math.cos(a) * L_, y + math.sin(a) * L_)], 1.4, 0.8)
        elif kind == "soi":
            for _ in range(rnd.randint(3, 5)):
                v.elip(cx + rnd.uniform(-12, 12), cy + rnd.uniform(-6, 6), rnd.uniform(2.5, 4.8), rnd.uniform(1.8, 3.2))
        else:   # gach_vun
            for _ in range(rnd.randint(2, 3)):
                x, y = cx + rnd.uniform(-12, 12), cy + rnd.uniform(-6, 6)
                a = rnd.uniform(0, 3.14)
                c_, s_ = math.cos(a), math.sin(a)
                w_, h_ = rnd.uniform(6, 9), rnd.uniform(3, 4.5)
                v.poly([(x + c_ * dx - s_ * dy, y + s_ * dx + c_ * dy) for dx, dy in ((-w_, -h_), (w_, -h_), (w_, h_), (-w_, h_))])

    def _trang_tri_san_c2(self):
        """Trang trí sàn THƯA chương 2 (thay sao biển / vỏ ốc / rong của chương 1): lá tre, sỏi, vết chân cáo, cỏ dại sát vách; dấu
        chân người vào phòng. Không viền, in mờ."""
        L = self.L
        rnd = random.Random(self.seed + 41)
        o_san = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if L.luoi[y][x] in ".sb"]
        self._o_san = o_san
        if not o_san:
            return
        chon: list[tuple[int, int]] = []
        ung = o_san[:]
        rnd.shuffle(ung)
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 14:
                break
        ds = ("la_tre", "soi", "vet_cao") if L.san != "hang" else ("soi", "vet_cao", "soi")

        def f(v):
            for i, (x, y) in enumerate(chon):
                cx, cy = self.P(x + rnd.uniform(0.2, 0.8), y + rnd.uniform(0.2, 0.8))
                self._net_san_c2(v, rnd, ds[i % 3], cx, cy, rnd.uniform(0, 6.28))
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.26, mep=0.2, lo=0.3)
        if L.san != "hang":
            sat_vach = [c for c in o_san if any(L.o(c[0] + dx, c[1]) == "#" for dx in (-1, 1))]
            rnd.shuffle(sat_vach)
            m = np.zeros((H, W), np.float32)
            for (x, y) in sat_vach[:8]:
                cx0, cy0 = self.P(x + 0.5, y + 0.5)
                m[int(cy0) - 28:int(cy0) + 28, int(cx0) - 30:int(cx0) + 30] = 1
            if m.max() > 0:
                C.co_muc(self.tr, m, self.seed + 43, mat_do=3.0, a=0.32)
        P = self._cac_o("P")
        if P:
            px, py = P[0]
            D.dau_chan(self.tr, [self.P(px + 0.5 + math.sin(i * 1.3) * 0.12, py + 1.6 - i * 0.75) for i in range(5)], K)
        self._diem_mau_c2(o_san)

    def _diem_mau_c2(self, o_san):
        """Điểm màu chương rải sàn (duyệt mỹ thuật 28/10 mục 2, ≤ 3% diện tích sàn): 2 dải sương là là, 2–3 đốm lửa cáo / ma trơi trang trí
        nhỏ sát chân vách (chàm nhạt + lõi trắng điệp, không nhấp, không trùng màu đạn). Không đặt trên ô người chơi vào phòng."""
        L = self.L
        rnd = random.Random(self.seed + 47)
        xa_p = [c for c in o_san if all(abs(c[0] - p[0]) + abs(c[1] - p[1]) > 3 for p in self._cac_o("P"))]
        if not xa_p:
            return
        rnd.shuffle(xa_p)
        dai = [c for c in xa_p if c[0] + 4 < GW and all(L.luoi[c[1]][c[0] + i] in ".sb" for i in range(4))]
        for i, (x, y) in enumerate(dai[:2]):
            x0, y0 = self.P(x, y + 0.3)
            x1, y1 = self.P(x + 4, y + 0.9)
            D2.suong(self.tr, x0, y0, x1, y1, self.seed + 48 + i, a=0.14)
        sat = [c for c in xa_p if any(L.o(c[0] + dx, c[1] + dy) == "#" for dx, dy in ((-1, 0), (1, 0), (0, -1)))]
        for i, (x, y) in enumerate(sat[:3 if L.san == "hang" else 2]):
            cx, cy = self.P(x + rnd.uniform(0.3, 0.7), y + 0.7)
            D2.lua_ma(self.tr, cx, cy, K * 0.7, self.seed + 49 + i, co=0.8)
        self.ghi_chu.append("điểm màu chương 2: sương + lửa cáo trang trí")

    def _le_duoi_c2(self, m):
        """Lề dưới chương 2 (phông cảnh, không luật): đường đất tiếp phòng, vũng nước nhỏ phản trăng, đá, tre đổ, bó rơm."""
        rnd = random.Random(self.seed + 52)
        C.in_vung(self.tr, m, GIAY_TOI, 0.5, van=0.55)
        y0 = OY + (GH + 1.6) * O
        cx = OX + rnd.uniform(3, 6) * O if rnd.random() < 0.5 else OX + rnd.uniform(10, 13) * O
        cy = y0 + rnd.uniform(0.6, 1.4) * O
        P_ = khoi_tron(cx, cy, rnd.uniform(60, 80), rnd.uniform(26, 34), 12, 0.2, self.seed % 50)
        self.tr.mau(lambda v: v.poly(P_), D._bb(P_, 8), CHAM, a=0.85, lech=(0, 0), van=0.3)
        self.tr.muc(lambda v: v.duong(P_ + [P_[0]], 4), D._bb(P_, 10), a=0.9)
        D2.trang_nuoc(self.tr, cx + 8, cy - 2, 14, K, self.seed + 53)
        for i in range(3):
            x = OX + rnd.uniform(1, 15) * O
            y = OY + (GH + rnd.uniform(0.6, 4.5)) * O
            D.da_nho(self.tr, x, y, rnd.uniform(22, 40), rnd.uniform(14, 22), self.seed + 60 + i, cao=12)
        D2.tre_do(self.tr, OX + rnd.uniform(2, 14) * O, OY + (GH + rnd.uniform(2.5, 4.0)) * O, K * 1.2, rnd.uniform(-0.3, 0.3), 1.3,
                  self.seed + 54)
        D2.bo_rom(self.tr, OX + rnd.uniform(2, 14) * O, OY + (GH + rnd.uniform(1.0, 3.0)) * O, K * 1.2, rnd.uniform(-0.6, 0.6), self.seed + 55)

    def _den_sang(self, x, y, r=230, a=0.9, mau=NGHE, quang=0.32):
        """Vũng sáng đèn lồng / lửa (THIET_KE_MAN §4.3 "nền tối 0,6–0,7 với vũng sáng đèn lồng và trăng"): vùng `sang` cho _anh_sang +
        quầng nhân nhẹ (chỉ lớp nền — đạn, báo trước, quái, HUD không bao giờ bị làm tối/nhuộm)."""
        if self.L.chuong in (2, 3):
            # Duyệt mỹ thuật 28/10 mục 3–5: chương 2 không nướng đĩa sáng phẳng viền cứng (trông như vòng chọn) — ghi lại để _vong_in_c2
            # in 2–3 vòng đồng tâm đứt + chấm hạt ngà thưa dần, bán kính ~60%.
            self.den_c2.append((float(x), float(y), float(r) * 0.6, mau if quang > 0 else GIAY))
            return
        q = np.zeros((H, W), np.float32)
        cv2.circle(q, (int(x), int(y)), int(r), 1.0, -1)
        self.sang = np.maximum(self.sang, C.mem(q, 60.0) * a)
        if quang > 0:
            self.tr.quang(x, y, r * 0.6, mau, a=quang, kieu="nhan", mu=1.4)

    def _diem_nhan_c2(self):
        """Điểm nhấn BẸP chương 2: trăng phản mặt ao / ruộng / đầm, sương đầm, cầu tre (đèn lồng cầu giữa), cầu dây đứt, đầm lau,
        rơm quanh bù nhìn. Điểm nhấn khối (cổng làng, bụi tre, gốc đa, lò gạch, tường đình...) ở _mot_khoi_c2."""
        L = self.L
        for d in self._dn("ao_trang") + self._dn("ruong_trang") + self._dn("dam_trang"):
            o_nuoc = [(x, y) for y in range(d["y"], d["y"] + d.get("h", 1)) for x in range(d["x"], d["x"] + d.get("w", 1))
                      if 0 <= x < GW and 0 <= y < GH and L.luoi[y][x] == "~"]
            if not o_nuoc:
                continue
            mx = sum(x for x, _ in o_nuoc) / len(o_nuoc) + 0.5
            my = sum(y for _, y in o_nuoc) / len(o_nuoc) + 0.4
            cx, cy = self.P(mx, my)
            r = min(d.get("w", 1), d.get("h", 1)) * O * 0.26
            D2.trang_nuoc(self.tr, cx, cy, r, K, self.seed + d["x"] * 7 + d["y"])
            self._den_sang(cx, cy, r * 2.6, 0.7, quang=0.0)
        for d in self._dn("suong_dam"):
            x0, y0 = self.P(d["x"], d["y"])
            x1, y1 = self.P(d["x"] + d.get("w", 1), d["y"] + d.get("h", 1))
            D2.suong(self.tr, x0, y0, x1, y1, self.seed + 901, a=0.2)
        cau = sorted(self._dn("cau_tre"), key=lambda d: d["y"])
        for i, d in enumerate(cau):
            # nhịp cầu = các hàng `.` liền nhau trong hộp điểm nhấn có nước hai bên trái/phải (lạch dọc) — cầu phủ đúng ô đi được
            hang = [y for y in range(d["y"], d["y"] + d.get("h", 1))
                    if all(L.luoi[y][x] != "~" for x in range(d["x"], d["x"] + d.get("w", 1)))]
            if not hang:
                continue
            x0, y0 = self.P(d["x"] - 0.15, min(hang))
            x1, y1 = self.P(d["x"] + d.get("w", 1) + 0.15, max(hang) + 1)
            den = D2.cau_tre(self.tr, x0, y0, x1, y1, K, self.seed + 920 + i, den=(i == len(cau) // 2))
            if den:
                self._den_sang(den[0], den[1], 240, 0.95)
        for d in self._dn("cau_day_dut"):
            x0, y0 = self.P(d["x"], d["y"] + 0.4)
            x1, _ = self.P(d["x"] + d.get("w", 1), d["y"])
            D2.cau_day_dut(self.tr, x0, y0, x1, y0 + 2 * O, K, self.seed + 930)
        for d in self._dn("dam_lau"):
            rnd = random.Random(self.seed + 940 + d["x"])
            for y in range(d["y"], d["y"] + d.get("h", 1)):
                for x in range(d["x"], d["x"] + d.get("w", 1)):
                    if not (0 <= x < GW and 0 <= y < GH) or L.luoi[y][x] != "~":
                        continue
                    # chỉ ô nước giáp đất (lau mọc ven bờ); ô nước không đi được nên lau có viền không bị đọc nhầm là gai `^`
                    if any(L.o(x + dx, y + dy) not in "~#" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) and rnd.random() < 0.8:
                        cx, cy = self.P(x + rnd.uniform(0.3, 0.7), y + rnd.uniform(0.6, 0.9))
                        D2.bui_lau(self.tr, cx, cy, K * 1.05, self.seed + 950 + x * 13 + y)
        for d in self._dn("bu_nhin"):
            rnd = random.Random(self.seed + 960)
            for j in range(4):
                cx, cy = self.P(d["x"] + rnd.uniform(0.2, d.get("w", 1) - 0.2), d["y"] + rnd.uniform(0.3, d.get("h", 1) - 0.2))
                D2.bo_rom(self.tr, cx, cy, K * 1.1, rnd.uniform(-1, 1), self.seed + 961 + j)

    def _sau_vach_c2(self):
        """Sau khi vẽ vách: vết cào ba vệt của cáo trên mặt vách hang (c2_phu `vach_cao_cao`) — in thẳng lên vùng vách đã có, nên nằm
        trong mảnh xếp theo y của vách. Rừng tre (c2_02): bờ vách mép phòng mọc bụi tre dọc chỗ giáp sàn ("góc phòng là bờ tre dày")."""
        L = self.L
        for d in self._dn("be_ho_tinh"):
            # ổ Hồ Tinh (c2_tru) nằm ở GÓC VÁCH: không tách khối (vách mép giữ nguyên ô va chạm) — xương, áo lông chim, hai nhũ đá
            # in lên chân vách ngay trên sàn, xếp theo hàng dưới cùng của điểm nhấn
            seed = self.seed + 980
            hy = d["y"] + d.get("h", 1) - 1
            cx, cy = self.P(d["x"] + d.get("w", 1) / 2, d["y"] + d.get("h", 1) - 0.2)
            wu = d.get("w", 1) * 16
            self.ve_lop(lambda t: D2.be_da(t, cx, cy + 10 * K, wu, K, seed), hang=hy, bong=False)
            for j, fx in enumerate((0.25, 0.8)):
                tx, ty = self.P(d["x"] + d.get("w", 1) * fx, d["y"] + d.get("h", 1) - 0.4)
                self.ve_lop(lambda t, tx=tx, ty=ty, j=j: D.thach_nhu(t, tx, ty, K * 0.75, seed + j, 0.7), hang=hy, bong=False)
        if L.id == "c2_02":
            rnd = random.Random(self.seed + 975)
            vb = getattr(self, "o_vach_bien", set())
            ung = sorted(c for c in vb if 0 <= c[0] < GW and 1 <= c[1] < GH - 1 and L.luoi[c[1]][c[0]] == "#"
                         and any(0 <= c[0] + dx < GW and L.luoi[c[1] + dy][c[0] + dx] in ".sb,o|P" for dx, dy in ((1, 0), (-1, 0), (0, 1))))
            chon: list[tuple[int, int]] = []
            for c in ung:
                if all(abs(c[0] - e[0]) + abs(c[1] - e[1]) >= 2 for e in chon) and rnd.random() < 0.5:   # thưa ~30% (duyệt 28/10 mục 6)
                    chon.append(c)
            for (x, y) in sorted(chon, key=lambda c: c[1]):
                tx, ty = self.P(x + 0.5, y + 0.8)
                self.ve_lop(lambda t, tx=tx, ty=ty, s=x * 31 + y: D2.bui_tre(t, tx, ty, 18, K, self.seed + s, cao=1.1), hang=y, bong=False)
        for d in self._dn("vach_cao_cao"):
            rnd = random.Random(self.seed + 970)
            cx, cy = self.P(d["x"] + d.get("w", 1) / 2, d["y"] + d.get("h", 1) / 2)
            S = (self.hang > -99).astype(np.float32)

            def f(v):
                for j in range(3):
                    bx = cx + rnd.uniform(-10, 10)
                    by = cy + (j - 1) * 1.4 * O + rnd.uniform(-8, 8)
                    for i in range(3):
                        x = bx + (i - 1) * 14
                        v.net([(x - 24, by - 44), (x, by), (x + 18, by + 40)], 0, wfn=lambda t: 7.0 * math.sin(math.pi * t) ** 0.5, muot_n=2)
            mm = C.ve_ca_to(self.tr, f, 2) * S
            C.in_vung(self.tr, C.dich(mm, 4, 3, lap=False) * S, MUC, 0.9, mep=0.3)
            C.in_vung(self.tr, mm, GIAY, 0.85, kieu="phu")

    def _vet_cao_lon(self):
        """Điểm nhấn sàn tự sinh chương 2 (thay xương cá / lưới phơi): một vệt dấu chân cáo chín ngón cỡ lớn băng qua khoảng trống
        rộng nhất nửa trên (03 §4.3 "vết chân cáo chín ngón trên bùn"). Bẹp, mực nhạt, không viền."""
        rnd = random.Random(self.seed + 611)
        for (w, h) in ((5, 3), (4, 3), (4, 2), (3, 3)):
            ung = self._o_trong(w, h)
            if ung:
                break
        else:
            return
        ung.sort(key=lambda c: abs(c[0] + w / 2 - GW / 2) * 0.6 + abs(c[1] + h / 2 - GH * 0.36) + rnd.uniform(0, 2.5))
        x, y = ung[0]
        g = rnd.uniform(-0.5, 0.5) + (math.pi if rnd.random() < 0.5 else 0)
        x0, y0 = self.P(x + 0.4, y + h / 2)
        x1, y1 = self.P(x + w - 0.4, y + h / 2)
        if math.cos(g) < 0:
            x0, x1 = x1, x0

        def f(v):
            n = w + 1
            for i in range(n):
                t = i / max(1, n - 1)
                lech = (1 if i % 2 else -1) * 14
                D2.vet_cao(v, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + lech, 0.0 if x1 > x0 else math.pi, 1.0)
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.36, mep=0.2, lo=0.3)
        self._o_dn_san = {(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)}
        self.ghi_chu.append(f"điểm nhấn sàn tự sinh: vết chân cáo ({x},{y} {w}×{h})")

    def _dao_cu_rai_c2(self):
        """Đạo cụ bẹp rải sàn chương 2 (thay gỗ trôi / thừng / vỏ sò): tre đổ, bó rơm, mảnh nồi đất, cọc gãy. Cùng luật chọn chỗ."""
        L = self.L
        rnd = random.Random(self.seed + 621)
        cam = set(getattr(self, "_o_dn_san", set()))
        for d in L.diem_nhan:
            for yy in range(d["y"] - 1, d["y"] + d.get("h", 1) + 1):
                for xx in range(d["x"] - 1, d["x"] + d.get("w", 1) + 1):
                    cam.add((xx, yy))
        for (px, py) in self._cac_o("P") + self._cac_o("D"):
            for yy in range(py - 2, py + 3):
                for xx in range(px - 2, px + 3):
                    cam.add((xx, yy))
        ung = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if L.luoi[y][x] == "." and (x, y) not in cam]
        rnd.shuffle(ung)
        chon = []
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 9:
                break
        for i, (x, y) in enumerate(chon):
            cx, cy = self.P(x + rnd.uniform(0.3, 0.7), y + rnd.uniform(0.35, 0.7))
            k = (i + rnd.randint(0, 3)) % 4
            sd = self.seed + 630 + i
            if k == 0:
                D2.tre_do(self.tr, cx, cy, K * 1.15, rnd.uniform(-0.6, 0.6), rnd.uniform(0.9, 1.3), sd)
            elif k == 1:
                D2.bo_rom(self.tr, cx, cy, K * 1.1, rnd.uniform(-0.8, 0.8), sd)
            elif k == 2:
                D2.manh_gom(self.tr, cx, cy, K * 1.2, sd, rnd.randint(4, 6))
            else:
                self._coc_gay({"x": x, "y": y, "w": 1, "h": 1})

    def _bai_trum_c2(self):
        """Phòng trùm chương 2 (hang Hồ Tinh, sàn đá không vật chặn trong dải giữa): trang trí BẸP kể chuyện — xương người, lông chim
        trắng vương, vết móng cào, vệt chân cáo; tương phản thấp."""
        L = self.L
        rnd = random.Random(self.seed + 801)
        san = [(x, y) for y in range(GH) for x in range(GW) if L.o(x, y) == "." and 4 <= x <= 11 and 3 <= y <= 22]
        if not san:
            return

        def f(v):
            for i in range(10):
                x, y = rnd.choice(san)
                cx, cy = self.P(x + rnd.uniform(0.2, 0.8), y + rnd.uniform(0.2, 0.8))
                g = rnd.uniform(0, 6.28)
                if i % 3 == 0:
                    D2.vet_cao(v, cx, cy, g, 0.7)
                elif i % 3 == 1:     # vết móng: ba vạch song song
                    for j in range(3):
                        ox, oy = -math.sin(g) * (j - 1) * 9, math.cos(g) * (j - 1) * 9
                        v.net([(cx + ox - math.cos(g) * 22, cy + oy - math.sin(g) * 22), (cx + ox + math.cos(g) * 22, cy + oy + math.sin(g) * 22)],
                              0, wfn=lambda t: 2.6 * math.sin(math.pi * t) ** 0.5)
                else:                # lông chim rụng
                    v.net([(cx, cy), (cx + math.cos(g) * 16, cy + math.sin(g) * 16)], 0, wfn=lambda t: 2.4 * math.sin(math.pi * t) ** 0.6)
        m = C.ve_ca_to(self.tr, f, 2)
        C.in_vung(self.tr, m, MUC, 0.3, mep=0.2, lo=0.3)

        def xg(v):
            for _ in range(5):
                x, y = rnd.choice(san)
                cx, cy = self.P(x + 0.5, y + 0.5)
                a = rnd.uniform(0, 3.14)
                v.net([(cx - math.cos(a) * 12, cy - math.sin(a) * 6), (cx + math.cos(a) * 12, cy + math.sin(a) * 6)], 3.2, 3.2)
                v.tron(cx - math.cos(a) * 12, cy - math.sin(a) * 6, 3.4)
                v.tron(cx + math.cos(a) * 12, cy + math.sin(a) * 6, 3.4)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, xg, 2), GIAY, 0.45, kieu="phu")
        self.ghi_chu.append("bãi trùm chương 2: xương, lông chim, vết móng, chân cáo")

    def _mot_khoi_c2(self, loai, d, cells, m, seed) -> bool:
        """Khối `#` chương 2 có hình riêng (kgd_dao_cu_c2). Đế khối 3/4 luôn phủ kín đúng ô va chạm (đọc được là vật chặn); đạo cụ cao
        dựng trên đế, xếp theo y. Trả False → để luồng chương 1 vẽ (ghềnh, thạch nhũ, cột đá, lò gạch)."""
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        wu = (max(xs) - min(xs) + 1) * 16
        cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.85)
        chinh = bool(d and d.get("chinh"))

        def de(cao, mat=GIAY_TOI, F=None):
            r = C.khoi_3_4(self.tr, F if F is not None else self._chan_huu_co(cells, m, seed), cao, seed, "da", mat_mau=mat,
                           bong_dx=20, bong_dy=14)
            self.gan_hang(r["S"], cells, cao)
            return r
        if loai == "bui_tre":
            de(6)
            self.ve_lop(lambda t: D2.bui_tre(t, cx, cy - 6 * K * 0.5, wu + 4, K, seed, vai=chinh and self.L.id == "c2_02", cao=1.25), cells=cells,
                        nang=int(56 * K), bong=False)
            return True
        if loai == "cong_lang":
            de(8)
            res = {}
            self.ve_lop(lambda t: res.setdefault("d", D2.cong_lang(t, cx, cy - 2 * K, wu - 2, K, seed)), cells=cells, nang=int(48 * K), bong=False)
            if "d" in res:
                self._den_sang(res["d"][0], res["d"][1], 210, 0.9)
            return True
        if loai == "goc_da":
            de(6)
            self.ve_lop(lambda t: D2.goc_da(t, cx, cy - 3 * K, wu - 4, K, seed), cells=cells, nang=int(56 * K), bong=False)
            return True
        if loai in ("tuong_dinh", "tuong_gach"):
            # tường đất / gạch đổ: khối 3/4 phủ đúng ô (mặt trên vữa trát, mép gãy lởm chởm), mặt trước lộ hàng gạch son nhạt
            # mạch đục; tường đình còn hàng ngói âm dương dọc mép trên
            F = C.mem(C.co_lai(m, 2), 4.0, self.n_lo, 0.25)
            cao = 30
            r = de(cao, mat=GIAY, F=F)
            mt = np.clip(r["S"] - r["T"], 0, 1)
            gach = C.van_gach(H, W, 14.0, 2.6, goc=0.0, seed=seed % 7)
            C.in_vung(self.tr, C.co_lai(mt, 3) * (1 - gach), SON_NHAT, 0.55, van=0.4)
            yy_, xx_ = np.mgrid[0:H, 0:W]
            mach = (((xx_ + ((yy_ // 14) % 2) * 22) % 44) < 3).astype(np.float32)
            C.in_vung(self.tr, C.co_lai(mt, 3) * mach, GIAY_TOI, 0.7, kieu="phu")
            # mặt trên tường: gạch vỡ lộ (son nhạt + mực) đậm hơn sàn — khối chặn đạn phải "cao, đặc" (THIET_KE_MAN §3.3)
            T_ = C.co_lai(r["T"], 3)
            C.in_vung(self.tr, T_ * (1 - gach), SON_NHAT, 0.6, van=0.5)
            C.in_vung(self.tr, T_ * mach, MUC, 0.55)
            C.in_vung(self.tr, T_ * C.van_gach(H, W, 8.0, 2.0, seed=seed % 5 + 3), MUC, 0.45, mep=0.3, lo=0.3)
            C.co_muc(self.tr, C.co_lai(r["T"], 8), seed + 5, mat_do=1.2, a=0.45)
            if loai == "tuong_dinh":
                T_ = r["T"]
                mep = np.clip(T_ - C.dich(T_, 0, 22, lap=False), 0, 1) * C.co_lai(T_, 2)
                ngoi = (((xx_ % 20) < 14) & (((yy_ + (xx_ % 20) // 3) % 9) < 6)).astype(np.float32)
                C.in_vung(self.tr, mep * ngoi, SON_NHAT, 0.85, mep=0.3)
                C.in_vung(self.tr, mep * (1 - ngoi), MUC, 0.7, mep=0.3)
            return True
        if loai == "mai_ngoi":
            de(8)
            self.ve_lop(lambda t: D2.mai_ngoi(t, cx, cy - 4 * K, wu - 3, K, seed), cells=cells, nang=int(30 * K), bong=False)
            return True
        if loai == "o_rom":
            r = de(10)
            self.ve_lop(lambda t: D2.o_rom(t, cx, cy - 12 * K, wu - 4, K, seed), cells=cells, nang=int(26 * K), bong=False)
            return True
        if loai == "lua_cao_cot":
            r = self._cot_da(cells, m, seed)
            T_ = r["T"]
            yy, xx = np.nonzero(T_ > 0.5)
            if len(xx):
                fx, fy = float(xx.mean()), float(np.percentile(yy, 60))
                self.ve_lop(lambda t: D2.lua_ma(t, fx, fy, K, seed, 2.2), cells=cells, nang=int(100 * K), bong=False)
                self._den_sang(fx, fy - 6 * K, 200, 0.8, mau=CHAM_NHAT, quang=0.18)
            return True
        if loai == "vach_eo":
            r = de(34, mat=None)
            T_ = r["T"]
            yy, xx = np.nonzero(T_ > 0.5)
            if len(xx):
                ccx, ccy = float(xx.mean()), float(yy.mean())

                def f(v):
                    for j in range(3):
                        for i in range(3):
                            x = ccx + (j - 1) * 46 + (i - 1) * 11
                            v.net([(x - 10, ccy - 26), (x + 8, ccy + 26)], 0, wfn=lambda t: 4.2 * math.sin(math.pi * t) ** 0.5)
                mm = C.ve_ca_to(self.tr, f, 2) * C.co_lai(T_, 4)
                C.in_vung(self.tr, mm, MUC, 0.9, mep=0.3)
            return True
        if loai == "rao_bo":
            de(12)
            top = min(ys)
            o_top = sorted(c for c in cells if c[1] == top)
            for (x, y) in o_top:
                tx, ty = self.P(x + 0.5, y + 0.55)
                tr_, ph_ = (x - 1, y) in o_top, (x + 1, y) in o_top
                self.ve_lop(lambda t, tx=tx, ty=ty, a=tr_, b=ph_, s=x: D2.rao_tre(t, tx, ty - 12 * K, K, seed + s, a, b), cells=cells,
                            nang=int(34 * K), bong=False)
            return True
        if loai == "bo_ruong":
            r = de(9)
            C.co_muc(self.tr, C.co_lai(r["T"], 6), seed + 3, mat_do=2.5, a=0.5)
            return True
        return False


    # ------------------------------------------------------------ chương 3: Rừng Thiêng (story-006)
    # docs/03 §5, docs/06 §2 ("Chương 3 Rừng Thiêng"), THIET_KE_MAN §4.1 / §4.4. Mọi hàm dưới đây CHỈ chạy khi sơ đồ có chuong = 3. Rút kinh
    # nghiệm duyệt mỹ thuật chương 2 (bao-cao/2026-10-28-duyet-mi-thuat-c2.md): sàn KHÔNG là đá lát chương 1 đổi màu (đất rừng, rêu chấm in,
    # lá rụng, rễ nổi); nguồn sáng là vệt nắng / vòng in chấm hạt, không đĩa phẳng; đạo cụ cao khoét trong; không kiến trúc Trung Hoa / Nhật
    # (chòi canh mái thuyền Đông Sơn); không gạch chéo toàn sàn.

    def _san_c3(self, m_san):
        """Sàn rừng: đất giấy (tương phản thấp — 60% sàn sáng vừa để đạn nổi, THIET_KE_MAN §3.5) + mảng rêu CHẤM IN theo nhiễu + đất
        nâu sát vách; `bun` đầm lá mục (tối hơn), `da` bờ đá thác (phiến lớn nhạt, rêu khe), `dat` đất hang khô. Ô luật in vào sàn:
        `n` dây leo (lưới dây cuộn + lá), `t` đất rễ (rễ nổi gỗ — chỗ rễ sẽ trồi), `h` gờ đá thấp (điểm cao của Khỉ)."""
        L = self.L
        san = L.san
        C.in_vung(self.tr, m_san, GIAY_TOI, 0.32, van=0.55)
        if san == "bun":
            C.in_vung(self.tr, m_san, GIAY_TOI, 0.45, van=0.6)
            C.in_vung(self.tr, m_san, MUC, 0.08, van=0.6)
        elif san == "da":
            C.in_san_da(self.tr, m_san, self.seed + 3, 190.0, nhat=True)
        elif san == "dat":
            C.in_vung(self.tr, m_san, GIAY_TOI, 0.4, van=0.65)
            C.in_vung(self.tr, C.cham_in(self.tr, m_san, self.seed + 4, 16.0, 1.0, 2.0), MUC, 0.22, lo=0.3)
        # mảng rêu chấm in (nhiễu thấp tần) — không phủ quá ~20% sàn
        n = nhieu_muot(H, W, 70, self.seed + 5)
        reu = np.clip((n - 0.6) * 8, 0, 1) * m_san
        if reu.max() > 0:
            C.in_vung(self.tr, C.cham_in(self.tr, reu, self.seed + 6, 12.0, 1.3, 3.2), REU, 0.5, lo=0.25)
        # đất nâu sát vách (chân rừng)
        vach = L.mat_na_o(lambda c: c in "#D")
        d = ndimage.distance_transform_edt(vach < 0.5)
        sat = np.clip(1.0 - d / (0.9 * O), 0, 1) * (self.n_lo > 0.35) * m_san
        C.in_vung(self.tr, sat, GO, 0.16, van=0.5)
        self._day_leo_c3()
        self._dat_re_c3()
        for (x, y) in self._cac_o("h"):
            cx, cy = self.P(x + 0.5, y + 0.75)
            D.da_nho(self.tr, cx, cy, 0.42 * O, 0.26 * O, self.seed + x * 7 + y, cao=5)

    def _day_leo_c3(self):
        """Ô `n` dây leo (làm chậm): nền đất tối hơn + lưới dây cuộn mực + lá rêu — đọc được là "vướng" như bùn đầm chương 2."""
        mb = self.L.mat_na_o(lambda c: c == "n")
        if mb.max() <= 0:
            return
        mb = C.huu_co(mb, self.seed + 504, 26.0, 12.0, 4.0)
        C.in_vung(self.tr, mb, GO, 0.22, van=0.6)
        rnd = random.Random(self.seed + 505)
        ys, xs = np.nonzero(mb > 0.5)

        def day(v):
            for _ in range(int(len(xs) / 1800) + 2):
                i = rnd.randrange(len(xs))
                x, y = float(xs[i]), float(ys[i])
                pts = []
                a = rnd.uniform(0, 6.28)
                for j in range(14):
                    pts.append((x, y))
                    a += rnd.uniform(-0.7, 0.7)
                    x += math.cos(a) * 9
                    y += math.sin(a) * 9
                v.net(pts, 0, wfn=lambda t: 3.2 * math.sin(math.pi * t) ** 0.3 + 0.6, muot_n=2)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, day, 2) * mb, MUC, 0.7, mep=0.3)

        def la(v):
            for _ in range(int(len(xs) / 2600) + 2):
                i = rnd.randrange(len(xs))
                D3.la_rung_net(v, float(xs[i]), float(ys[i]), rnd.uniform(0, 6.28), 1.0)
        m = C.ve_ca_to(self.tr, la, 2) * mb
        C.in_vung(self.tr, m, REU, 0.85, mep=0.3)
        C.in_vung(self.tr, np.clip(C.no_ra(m, 3) - m, 0, 1), MUC, 0.6)
        self.ghi_chu.append("dây leo (ô n)")

    def _dat_re_c3(self):
        """Ô `t` ĐẤT RỄ (rễ trồi theo nhịp — THIET_KE_MAN §4.1): đất nâu + 1–2 rễ nổi gỗ viền mực bò qua mỗi ô + vạch nứt mảnh — người chơi
        biết trước chỗ rễ sẽ thành tường (vạch nứt nhấp và tường rễ do F vẽ bằng vat_the/c3_re_troi.png)."""
        o = self._cac_o("t")
        if not o:
            return
        mt = C.huu_co(self.L.mat_na_o(lambda c: c == "t"), self.seed + 503, 18.0, 12.0, 4.0)
        C.in_vung(self.tr, mt, GO, 0.26, van=0.55)
        rnd = random.Random(self.seed + 506)

        so = set(o)
        chay = []                       # dãy ô `t` liền nhau theo hàng (rễ chạy suốt dãy), ô lẻ → dãy dọc
        da = set()
        for (x, y) in sorted(o, key=lambda c: (c[1], c[0])):
            if (x, y) in da:
                continue
            xs_ = [x]
            while (xs_[-1] + 1, y) in so:
                xs_.append(xs_[-1] + 1)
            if len(xs_) == 1 and (x, y + 1) in so:
                ys_ = [y]
                while (x, ys_[-1] + 1) in so:
                    ys_.append(ys_[-1] + 1)
                da |= {(x, yy) for yy in ys_}
                chay.append(((x + 0.5, y + 0.05), (x + 0.5, ys_[-1] + 0.95)))
            else:
                da |= {(xx, y) for xx in xs_}
                chay.append(((x + 0.05, y + 0.5), (xs_[-1] + 0.95, y + 0.5)))

        def re(v):
            for j, ((ax, ay), (bx, by)) in enumerate(chay):
                for lech in (-0.18, 0.2):
                    x0, y0 = self.P(ax + (lech if ax == bx else 0), ay + (lech if ay == by else 0))
                    x1, y1 = self.P(bx + (lech if ax == bx else 0), by + (lech if ay == by else 0))
                    nn = 12
                    dx, dy = x1 - x0, y1 - y0
                    L_ = math.hypot(dx, dy) or 1.0
                    nx, ny = -dy / L_, dx / L_
                    pts = [(x0 + dx * t + nx * math.sin(t * 7.0 + j + lech * 9) * 5, y0 + dy * t + ny * math.sin(t * 7.0 + j + lech * 9) * 5)
                           for t in [i / nn for i in range(nn + 1)]]
                    v.net(pts, 0, wfn=lambda t: 14.0 * min(1.0, t * 5 + 0.25) * min(1.0, (1 - t) * 5 + 0.25))
        m = C.ve_ca_to(self.tr, re, 2)
        C.in_vung(self.tr, m, GO_SANG, 0.85, mep=0.3)
        C.in_vung(self.tr, np.clip(C.no_ra(m, 3) - m, 0, 1), MUC, 0.85)

        def nut(v):
            for (x, y) in o:
                cx, cy = self.P(x + 0.5, y + 0.5)
                v.net([(cx - 22, cy + rnd.uniform(-8, 8)), (cx - 4, cy + rnd.uniform(-6, 6)), (cx + 8, cy + rnd.uniform(-8, 8)), (cx + 22, cy)], 0,
                      wfn=lambda t: 2.4 * math.sin(math.pi * t) ** 0.5)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, nut, 2) * (1 - m), MUC, 0.55)
        self.ghi_chu.append(f"đất rễ (ô t): {len(o)} ô")

    def _net_san_c3(self, v, rnd, kind, cx, cy, g):
        """Một mô-típ trang trí sàn dày chương 3 (nét mực nhạt, không viền khép): lá rụng, cành khô, cụm rêu chấm, sỏi, hạt rừng."""
        if kind == "la_rung":
            for _ in range(rnd.randint(1, 2)):
                D3.la_rung_net(v, cx + rnd.uniform(-10, 10), cy + rnd.uniform(-6, 6), g + rnd.uniform(-1, 1), rnd.uniform(0.8, 1.1))
        elif kind == "canh_kho":
            L_ = rnd.uniform(20, 32)
            dx, dy = math.cos(g) * L_ / 2, math.sin(g) * L_ / 2
            v.net([(cx - dx, cy - dy), (cx + dx, cy + dy)], 2.6, 1.2)
            v.net([(cx + dx * 0.1, cy + dy * 0.1), (cx + dx * 0.1 + math.cos(g + 0.7) * 10, cy + dy * 0.1 + math.sin(g + 0.7) * 10)], 1.6, 0.6)
        elif kind == "reu":
            D3.reu_cham(v, cx, cy, 10, rnd)
        elif kind == "soi_c3":
            for _ in range(rnd.randint(2, 4)):
                v.elip(cx + rnd.uniform(-12, 12), cy + rnd.uniform(-6, 6), rnd.uniform(2.5, 4.5), rnd.uniform(1.8, 3.0))
        else:   # hat_rung: quả rừng có cuống
            for _ in range(rnd.randint(2, 3)):
                x, y = cx + rnd.uniform(-10, 10), cy + rnd.uniform(-6, 6)
                v.tron(x, y, rnd.uniform(2.6, 3.6))
                v.net([(x, y - 3), (x + rnd.uniform(-3, 3), y - 8)], 1.2, 0.6)

    def _trang_tri_san_c3(self):
        """Trang trí sàn THƯA chương 3: dương xỉ sát vách, nấm rừng nhỏ, lá rụng, dấu chân người vào phòng; đom đóm và phấn hoa ở lề
        (_anh_sang_c3). Không viền, in mờ."""
        L = self.L
        rnd = random.Random(self.seed + 41)
        o_san = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if L.luoi[y][x] in ".sbh"]
        self._o_san = o_san
        if not o_san:
            return
        chon: list[tuple[int, int]] = []
        ung = o_san[:]
        rnd.shuffle(ung)
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 14:
                break
        ds = ("la_rung", "soi_c3", "reu")

        def f(v):
            for i, (x, y) in enumerate(chon):
                cx, cy = self.P(x + rnd.uniform(0.2, 0.8), y + rnd.uniform(0.2, 0.8))
                self._net_san_c3(v, rnd, ds[i % 3], cx, cy, rnd.uniform(0, 6.28))
        m = C.ve_ca_to(self.tr, f, 2) * (1 - self.m_sau)
        C.in_vung(self.tr, m, MUC, 0.26, mep=0.2, lo=0.3)
        xa_p = [c for c in o_san if all(abs(c[0] - p[0]) + abs(c[1] - p[1]) > 3 for p in self._cac_o("P"))]
        sat_vach = [c for c in xa_p if any(L.o(c[0] + dx, c[1]) == "#" for dx in (-1, 1))]
        rnd.shuffle(sat_vach)
        for i, (x, y) in enumerate(sat_vach[:6]):
            cx, cy = self.P(x + (0.25 if L.o(x - 1, y) == "#" else 0.75), y + 0.85)
            D3.duong_xi(self.tr, cx, cy, K, self.seed + 44 + i, a=0.42, co=0.85)
        rnd.shuffle(xa_p)
        for i, (x, y) in enumerate(xa_p[:2]):
            cx, cy = self.P(x + 0.5, y + 0.7)
            D3.nam_nho(self.tr, cx, cy, K, self.seed + 46 + i, n=rnd.randint(2, 3), a=0.55)
        P = self._cac_o("P")
        if P:
            px, py = P[0]
            D.dau_chan(self.tr, [self.P(px + 0.5 + math.sin(i * 1.3) * 0.12, py + 1.6 - i * 0.75) for i in range(5)], K)

    def _dao_cu_rai_c3(self):
        """Đạo cụ bẹp rải sàn chương 3: cành khô, đá rêu nhỏ, nấm, dương xỉ. Cùng luật chọn chỗ (không quanh P / cửa / điểm nhấn)."""
        L = self.L
        rnd = random.Random(self.seed + 621)
        cam = set(getattr(self, "_o_dn_san", set()))
        for d in L.diem_nhan:
            for yy in range(d["y"] - 1, d["y"] + d.get("h", 1) + 1):
                for xx in range(d["x"] - 1, d["x"] + d.get("w", 1) + 1):
                    cam.add((xx, yy))
        for (px, py) in self._cac_o("P") + self._cac_o("D"):
            for yy in range(py - 2, py + 3):
                for xx in range(px - 2, px + 3):
                    cam.add((xx, yy))
        ung = [(x, y) for y in range(1, GH - 1) for x in range(1, GW - 1) if L.luoi[y][x] == "." and (x, y) not in cam]
        rnd.shuffle(ung)
        chon = []
        for c in ung:
            if all(abs(c[0] - d[0]) + abs(c[1] - d[1]) >= 4 for d in chon):
                chon.append(c)
            if len(chon) >= 8:
                break
        for i, (x, y) in enumerate(chon):
            cx, cy = self.P(x + rnd.uniform(0.3, 0.7), y + rnd.uniform(0.35, 0.7))
            k = (i + rnd.randint(0, 3)) % 4
            sd = self.seed + 630 + i
            if k == 0:
                D3.khuc_go(self.tr, cx, cy, K, rnd.uniform(-0.7, 0.7), rnd.uniform(0.9, 1.3), sd)
            elif k == 1:
                D.da_nho(self.tr, cx, cy, rnd.uniform(18, 26), rnd.uniform(11, 15), sd, cao=6)
                self.tr.mau(lambda v, cx=cx, cy=cy, sd=sd: D3.reu_cham(v, cx, cy - 8, 12, random.Random(sd)),
                            (cx - 30, cy - 30, cx + 30, cy + 10), REU, a=0.7, lech=(0, 0), van=0.2)
            elif k == 2:
                D3.nam_nho(self.tr, cx, cy, K, sd, n=rnd.randint(2, 4), a=0.6)
            else:
                D3.duong_xi(self.tr, cx, cy + 10, K, sd, a=0.38, co=0.7)

    def _le_tren_c3(self):
        """Lề trên chương 3 (phông cảnh sau bờ cửa, không luật): tán rừng mực đặc, thân cây chiên đàn khổng lồ (03 §5, THIET_KE_MAN §4.4
        "bóng cây chiên đàn khổng lồ phía sau phòng"), chùm lá đục, rễ phụ buông. Chỉ ở trên mặt kè, vẽ TRƯỚC kè + cửa."""
        rnd = random.Random(self.seed + 81)
        yy = np.arange(H, dtype=np.float32)[:, None] * np.ones((1, W), np.float32)
        G = np.clip((OY - 44 + (self.n_lo - 0.5) * 30 - yy) / 6.0, 0, 1)
        C.in_vung(self.tr, G, MUC, 0.88, van=0.5)
        cua = self.cua_vung()
        xc = OX + ((cua[0] + cua[2] / 2) * K if cua is not None else W / 2)
        # thân chiên đàn: lệch khỏi cửa
        bx = OX + (rnd.uniform(2.5, 4.5) if xc > W / 2 else rnd.uniform(11.5, 13.5)) * O
        lop = Tranh(W, H, ss=2, seed=self.seed % 83 + 1, giay=None, toi_mep=0.0)
        D3.cay_chien_dan(lop, bx, OY - 40, K, self.seed + 82, cao=60.0, rong=22.0)
        m = lop.a * G
        C.in_vung(self.tr, m * (C.van_gach(H, W, 12.0, 3.0, goc=1.57, seed=self.seed % 5) > 0.5), GIAY_TOI, 0.35, kieu="phu")

        def la(v):
            for _ in range(90):
                x, y = rnd.uniform(0, W), rnd.uniform(0, OY - 40)
                D3.la_rung_net(v, x, y, rnd.uniform(0, 6.28), rnd.uniform(1.4, 2.0))
        lm = C.ve_ca_to(self.tr, la, 2) * G
        C.in_vung(self.tr, lm, REU, 0.55, mep=0.3)
        C.in_vung(self.tr, np.clip(C.no_ra(lm, 3) - lm, 0, 1) * G, MUC, 0.6)

    def _le_duoi_c3(self, m):
        """Lề dưới chương 3 (phông cảnh, không luật): lối mòn đất rừng tiếp phòng, dương xỉ, khúc gỗ, đá rêu, nấm."""
        rnd = random.Random(self.seed + 52)
        C.in_vung(self.tr, m, GIAY_TOI, 0.4, van=0.6)
        C.in_vung(self.tr, m * (self.n_lo > 0.5), GO, 0.14, van=0.5)
        for i in range(3):
            x = OX + rnd.uniform(1, 15) * O
            y = OY + (GH + rnd.uniform(0.6, 4.5)) * O
            D.da_nho(self.tr, x, y, rnd.uniform(22, 40), rnd.uniform(14, 22), self.seed + 60 + i, cao=12)
        D3.khuc_go(self.tr, OX + rnd.uniform(2, 14) * O, OY + (GH + rnd.uniform(2.5, 4.0)) * O, K * 1.3, rnd.uniform(-0.3, 0.3), 1.6, self.seed + 54)
        for i in range(4):
            D3.duong_xi(self.tr, OX + rnd.uniform(0.5, 15.5) * O, OY + (GH + rnd.uniform(1.0, 4.5)) * O, K, self.seed + 56 + i, a=0.5)
        D3.nam_nho(self.tr, OX + rnd.uniform(2, 14) * O, OY + (GH + rnd.uniform(1.0, 3.0)) * O, K, self.seed + 59, n=3, a=0.6)

    def _diem_nhan_c3(self):
        """Điểm nhấn BẸP chương 3: vòng nấm tiên (c3_04), lá mục nổi đầm (c3_09), thân cây mục đổ trong vũng có nấm (c3_09), thác nhỏ
        (c3_11), ao trúc (c3_08), nền đá khắc vòng tròn tiếp tuyến Đông Sơn dưới giá chiêng (c3_03, c3_10)."""
        L = self.L
        for d in self._dn("vong_nam"):
            cx, cy = self.P(d["x"] + d.get("w", 1) / 2, d["y"] + d.get("h", 1) / 2)
            rx, ry = d.get("w", 1) * O * 0.42, d.get("h", 1) * O * 0.42
            rnd = random.Random(self.seed + 1010)
            for i in range(10):
                a = i / 10 * 6.2832 + rnd.uniform(-0.15, 0.15)
                x, y = cx + math.cos(a) * rx, cy + math.sin(a) * ry
                ox, oy = int((x - OX) // O), int((y - OY) // O)
                if 0 <= ox < GW and 0 <= oy < GH and L.luoi[oy][ox] in ".sbh":
                    D3.nam_nho(self.tr, x, y, K, self.seed + 1011 + i, n=2, a=0.7)
        for d in self._dn("la_muc") + self._dn("ao_truc"):
            rnd = random.Random(self.seed + 1020 + d["x"])
            x0, y0 = self.P(d["x"], d["y"])
            x1, y1 = self.P(d["x"] + d.get("w", 1), d["y"] + d.get("h", 1))

            def f(v, x0=x0, y0=y0, x1=x1, y1=y1, rnd=rnd):
                for _ in range(10):
                    D3.la_rung_net(v, rnd.uniform(x0, x1), rnd.uniform(y0, y1), rnd.uniform(0, 6.28), rnd.uniform(1.0, 1.4))
            m = C.ve_ca_to(self.tr, f, 2) * self.m_sau
            C.in_vung(self.tr, m, GO_SANG, 0.7, mep=0.3)
            C.in_vung(self.tr, np.clip(C.no_ra(m, 3) - m, 0, 1), MUC, 0.5)
        for d in self._dn("cay_muc_dam"):
            x0, y0 = self.P(d["x"] + 0.2, d["y"] + d.get("h", 1) * 0.55)
            x1, _ = self.P(d["x"] + d.get("w", 1) - 0.2, d["y"])
            T_ = Bien((x0 + x1) / 2, y0, K, False, -0.12)
            Hh = Hinh(T_, 0.8, self.seed + 1030)
            L_ = (x1 - x0) / K / 2
            P_ = muot([(-L_, -3.5), (L_ - 3, -4.2), (L_, -1), (L_ - 3, 3.8), (-L_, 3.2)], 3, kin=True)
            Hh.phan(P_, GO, vien=0.8)
            for j in range(5):
                xx = -L_ + 4 + j * (2 * L_ - 8) / 4
                Hh.khac([(xx - 3, -2.5), (xx + 3, 2.2)], 0.35, het=True)
                Hh.phan(muot([(xx, -3.6), (xx + 2.4, -6.0), (xx + 4.2, -3.8)], 2, kin=True), NGHE_NHAT, vien=0.4)
            Hh.phan(tron(-L_ + 0.5, 0, 1.6, 3.4, n=12), GO_SANG, vien=0.6)
            Hh.in_len(self.tr)
            self.ghi_chu.append("thân cây mục đổ trong vũng (bẹp, không chặn thêm)")
        for d in self._dn("thac_nuoc"):
            x0, y0 = self.P(d["x"] + 0.3, d["y"] - 0.4)
            x1, y1 = self.P(d["x"] + d.get("w", 1) - 0.3, d["y"] + d.get("h", 1) - 0.6)
            D3.thac(self.tr, x0, y0, x1, y1, K, self.seed + 1040)
        for d in self._dn("gia_chieng"):
            g = [c for c in self._cac_o("G") if d["x"] <= c[0] < d["x"] + d.get("w", 1) and d["y"] <= c[1] < d["y"] + d.get("h", 1)]
            if not g:
                continue
            cx, cy = self.P(g[0][0] + 0.5, g[0][1] + 0.6)
            self._nen_chieng(cx, cy)

    def _nen_chieng(self, cx, cy):
        """Nền đá khắc quanh giá chiêng (bẹp): vòng tròn tiếp tuyến chấm tâm Đông Sơn in nhạt + vành chấm — chỗ đứng đánh chiêng."""
        from kg_khac import vong_tiep_tuyen
        R = 1.25 * O

        def f(v):
            vong_tiep_tuyen(v, cx, cy, R, 12, 9.0, 3.0)
            v.vong(cx, cy, R + 16, 3.0)
            v.vong(cx, cy, R - 16, 2.4)
        m = C.ve_ca_to(self.tr, f, 2) * (self.vung_choi(0) > 0.5)
        C.in_vung(self.tr, m, MUC, 0.4, mep=0.2, lo=0.3)

    def _bai_trum_c3(self):
        """Phòng trùm chương 3 (Gốc Cây Quỷ): rễ quỷ bò từ gốc Mộc Tinh (giữa nửa trên) toả ra sàn — in BẸP tương phản thấp, lá khô,
        vết dùi trống cũ. Không vẽ trống (ô `T` là vật thể của F) và không đè ô kề trống."""
        L = self.L
        rnd = random.Random(self.seed + 801)
        B = self._cac_o("B")
        bx, by = self.P(B[0][0] + 0.5, B[0][1] + 0.5) if B else self.P(8, 5)
        cam = np.zeros((H, W), np.float32)
        for (x, y) in self._cac_o("T"):
            a, b = self.P(x - 1, y - 1)
            cam[int(b):int(b + 3 * O), int(a):int(a + 3 * O)] = 1

        def re(v):
            for i in range(9):
                g = math.pi * 0.1 + i / 8 * math.pi * 0.8 + rnd.uniform(-0.12, 0.12)
                x, y = bx, by + 20
                pts = [(x, y)]
                L_ = rnd.uniform(5, 9) * O
                for j in range(1, 10):
                    g += rnd.uniform(-0.25, 0.25)
                    x += math.cos(g) * L_ / 9
                    y += math.sin(g) * L_ / 9
                    pts.append((x, y))
                v.net(pts, 0, wfn=lambda t: 16.0 * (1 - t) ** 1.2 + 2.0, muot_n=2)
        m = C.ve_ca_to(self.tr, re, 2) * (1 - cam) * (1 - self.m_sau)
        C.in_vung(self.tr, m, GO, 0.45, mep=0.3)
        C.in_vung(self.tr, np.clip(C.no_ra(m, 3) - m, 0, 1) * (1 - cam), MUC, 0.45)
        san = [(x, y) for y in range(GH) for x in range(GW) if L.o(x, y) == "." and 3 <= y <= 22]

        def la(v):
            for _ in range(22):
                x, y = rnd.choice(san)
                D3.la_rung_net(v, *self.P(x + rnd.uniform(0.1, 0.9), y + rnd.uniform(0.1, 0.9)), rnd.uniform(0, 6.28), 1.0)
        C.in_vung(self.tr, C.ve_ca_to(self.tr, la, 2) * (1 - cam), MUC, 0.28, mep=0.2)
        self.ghi_chu.append("bãi trùm chương 3: rễ quỷ toả từ gốc, lá khô")

    def _sau_vach_c3(self):
        """Sau khi vẽ vách: rừng rậm in trên khối mực vách — thân cây đục (cặp nét giấy dọc), chùm lá rêu, rêu chấm trên mặt vách;
        Hang Rết (c3_phu `vach_hang_ret`): lỗ hang rết viền giấy + rễ buông từ trần. Chỉ trong vùng vách (không lấn vùng chơi)."""
        L = self.L
        vc = self.vung_choi(2)
        vach = L.mat_na_o(lambda c: c in "#D") * (vc < 0.5) * (self.hang > -99)
        if vach.max() <= 0:
            return
        rnd = random.Random(self.seed + 990)
        dv = ndimage.distance_transform_edt(vach > 0.5)
        if L.san != "dat":
            def than(v):
                for x in range(int(rnd.uniform(10, 40)), W, int(rnd.uniform(70, 110))):
                    xx = x + rnd.uniform(-10, 10)
                    w_ = rnd.uniform(18, 30)
                    for s in (-1, 1):
                        v.net([(xx + s * w_ / 2, H), (xx + s * w_ / 2 + rnd.uniform(-4, 4), 0)], 3.2, 2.2)
            m = C.ve_ca_to(self.tr, than, 2) * (dv > 18)
            C.in_vung(self.tr, m, GIAY_TOI, 0.45, kieu="phu", mep=0.3)

        def la(v):
            ys, xs = np.nonzero(dv > 10)
            for _ in range(min(260, len(xs) // 1500)):
                i = rnd.randrange(len(xs))
                D3.la_rung_net(v, float(xs[i]), float(ys[i]), rnd.uniform(0, 6.28), rnd.uniform(1.2, 1.7))
        lm = C.ve_ca_to(self.tr, la, 2) * vach
        C.in_vung(self.tr, lm, REU, 0.6, mep=0.3)
        C.in_vung(self.tr, np.clip(C.no_ra(lm, 3) - lm, 0, 1) * vach, MUC, 0.5)
        for d in self._dn("vach_hang_ret"):
            x0, y0 = self.P(d["x"], d["y"])
            x1, y1 = self.P(d["x"] + d.get("w", 1), d["y"] + d.get("h", 1))
            rh = random.Random(self.seed + 995)

            def lo(v):
                for _ in range(9):
                    v.elip(rh.uniform(x0 + 10, x1 - 10), rh.uniform(y0 + 10, y1 - 10), rh.uniform(7, 12), rh.uniform(4, 7))
            mm = C.ve_ca_to(self.tr, lo, 2) * vach
            C.in_vung(self.tr, np.clip(C.no_ra(mm, 4) - mm, 0, 1), GIAY_TOI, 0.85, kieu="phu")
            C.in_vung(self.tr, mm, MUC, 1.0)
        if L.loai == "phu":
            # rễ cây buông từ trần hang xuống mép vách (03 §5.1 Hang Rết)
            def re(v):
                for x in range(int(OX + 20), int(OX + GW * O - 20), 46):
                    if rnd.random() < 0.45:
                        L_ = rnd.uniform(30, 90)
                        v.net([(x, OY - 30), (x + rnd.uniform(-6, 6), OY - 30 + L_)], 0, wfn=lambda t: 5.0 * (1 - t) + 1.0)
            C.in_vung(self.tr, C.ve_ca_to(self.tr, re, 2) * vach, GO_SANG, 0.8, mep=0.3)

    def _khoi_go_c3(self, cells, m, seed, cao=8, dau_vong=False, nhua=False):
        """Khối GỖ chương 3 (rễ cái, rễ xoắn, thân cây đổ, rễ quỷ): đế đất thấp phủ đúng ô va chạm (đọc được là chặn) + 1–2 RỄ ỐNG lớn
        (kgd_dao_cu_c3.re_ong) chạy theo trục dài của cụm, xếp theo y; `dau_vong`: đầu khúc có vòng tuổi (cây đổ); `nhua`: giọt nhựa son
        (rễ quỷ phòng trùm)."""
        F = self._chan_huu_co(cells, m, seed)
        r = C.khoi_3_4(self.tr, F, cao, seed, "da", mat_mau=GO, bong_dx=20, bong_dy=14)
        self.gan_hang(r["S"], cells, cao)
        C.in_vung(self.tr, C.cham_in(self.tr, C.co_lai(r["T"], 4), seed + 3, 10.0, 1.2, 2.6), REU, 0.5)
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        ngang = (max(xs) - min(xs)) >= (max(ys) - min(ys))
        rnd = random.Random(seed + 5)
        truc = {}
        for (x, y) in cells:
            truc.setdefault(x if ngang else y, []).append(y if ngang else x)
        ks = sorted(truc)
        pts = []
        for kk in ks:
            v = sum(truc[kk]) / len(truc[kk]) + 0.5
            px, py = (self.P(kk + 0.5, v) if ngang else self.P(v, kk + 0.5))
            pts.append((px, py - cao * 1.0 - 4 * K))
        if len(pts) == 1:
            pts = [(pts[0][0] - 0.4 * O, pts[0][1]), (pts[0][0] + 0.4 * O, pts[0][1])] if ngang else [(pts[0][0], pts[0][1] - 0.4 * O),
                                                                                                        (pts[0][0], pts[0][1] + 0.4 * O)]
        # kéo dài hai đầu ra mép cụm + lượn
        (x0, y0), (x1, y1) = pts[0], pts[-1]
        if ngang:
            pts = [(x0 - 0.45 * O, y0 + rnd.uniform(-6, 6))] + pts + [(x1 + 0.45 * O, y1 + rnd.uniform(-6, 6))]
        else:
            pts = [(x0, y0 - 0.45 * O)] + pts + [(x1, y1 + 0.45 * O)]
        day = max(1, (max(ys) - min(ys) + 1) if ngang else (max(xs) - min(xs) + 1))
        rong = min(40.0, 0.62 * 16 * day) if dau_vong else min(13.0, 7.0 + 3.0 * day)
        self.ve_lop(lambda t: D3.re_ong(t, pts, rong, K, seed, nhua=nhua), cells=cells, nang=int(40 * K), bong=False)
        if day >= 2 and not dau_vong:
            p2 = [(x + (0 if ngang else 0.35 * O), y + (0.35 * O if ngang else 0) + math.sin(i * 1.3) * 8) for i, (x, y) in enumerate(pts)][1:-1]
            if len(p2) >= 2:
                self.ve_lop(lambda t: D3.re_ong(t, p2, rong * 0.55, K, seed + 1, nhua=nhua), cells=cells, nang=int(30 * K), bong=False)
        if dau_vong:
            cx, cy = pts[0] if rnd.random() < 0.5 else pts[-1]

            def vong(t):
                T_ = Bien(cx, cy, K)
                Hh = Hinh(T_, 0.9, seed)
                Hh.phan(tron(0, 0, rong * 0.42, rong * 0.5, n=18), GIAY_TOI, vien=1.0)
                for f in (0.75, 0.5, 0.25):
                    E = tron(0, 0, rong * 0.42 * f, rong * 0.5 * f, n=16)
                    Hh.net(E + [E[0]], 0.3)
                Hh.in_len(t)
            self.ve_lop(vong, cells=cells, nang=int(40 * K), bong=False)
        return r

    def _mot_khoi_c3(self, loai, d, cells, m, seed) -> bool:
        """Khối `#` chương 3 có hình riêng (kgd_dao_cu_c3). Đế khối 3/4 luôn phủ kín đúng ô va chạm; đạo cụ cao (thân cây, trúc, chòi) dựng
        trên đế KHOÉT TRONG, xếp theo y. Trả False → luồng chung (ghềnh đá)."""
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        wu = (max(xs) - min(xs) + 1) * 16
        cx, cy = self.P((min(xs) + max(xs) + 1) / 2, max(ys) + 0.85)

        def de(cao, mat=GIAY_TOI, F=None):
            r = C.khoi_3_4(self.tr, F if F is not None else self._chan_huu_co(cells, m, seed), cao, seed, "da", mat_mau=mat,
                           bong_dx=20, bong_dy=14)
            self.gan_hang(r["S"], cells, cao)
            return r
        if loai in ("goc_cay", "goc_set_danh", "goc_cay_to", "vong_cay_co", "gom_nam"):
            r = de(8, mat=GO)
            C.in_vung(self.tr, C.cham_in(self.tr, C.co_lai(r["T"], 4), seed + 3, 10.0, 1.2, 2.6), REU, 0.6)
            # cụm rộng / cao (≥ 3 ô theo một chiều): thêm gốc phụ để hình phủ cả cụm
            goc = [(cx, cy, wu)]
            if (max(ys) - min(ys)) >= 2 and len(cells) > 4:
                cx2, cy2 = self.P((min(xs) + max(xs) + 1) / 2, min(ys) + 0.85)
                goc.insert(0, (cx2, cy2, wu * 0.8))
            for j, (gx, gy, gw) in enumerate(goc):
                self.ve_lop(lambda t, gx=gx, gy=gy, gw=gw, j=j: D3.goc_cay(t, gx, gy - 6 * K, gw, K, seed + j, set_danh=(loai == "goc_set_danh" and j == len(goc) - 1),
                                                                    cao=1.15 if loai in ("goc_cay_to", "vong_cay_co") else 1.0,
                                                                    nam=loai in ("gom_nam", "goc_cay_to")),
                            cells=cells, nang=int(52 * K), bong=False)
            if loai == "goc_set_danh":
                # rễ ôm hòn đá (03 §5.1 c3_01)
                D.da_nho(self.tr, cx - wu * K * 0.3, cy + 2 * K, 26, 16, seed + 7, cao=8)
            return True
        if loai == "bui_cay_ram":
            r = de(8, mat=GO)
            rnd = random.Random(seed)
            ds = sorted(cells, key=lambda c: c[1])
            for (x, y) in ds[::2]:
                bx, by = self.P(x + 0.5 + rnd.uniform(-0.2, 0.2), y + 0.8)

                def bui(t, bx=bx, by=by, s=x * 7 + y):
                    T_ = Bien(bx, by - 8 * K, K)
                    Hh = Hinh(T_, 0.8, seed + s)
                    r2 = random.Random(seed + s)
                    P_ = khoi_tron(0, -4, 10, 7.5, 10, 0.3, seed + s)
                    Hh.phan(P_, REU, vien=0.9)
                    for _ in range(7):
                        D3._la(Hh, r2.uniform(-8, 8), r2.uniform(-10, 1), r2.uniform(-3.1, 0), dai=5.5, rong=2.4, mau=REU, vien=0.4)
                    Hh.gach(P_, khoang=1.1, day=0.4, tu=0.6)
                    Hh.in_len(t)
                self.ve_lop(bui, cells=cells, nang=int(30 * K), bong=False)
            return True
        if loai in ("re_cai", "re_xoan", "than_cay_do", "re_cay_quy"):
            self._khoi_go_c3(cells, m, seed, cao=8, dau_vong=(loai == "than_cay_do"), nhua=(loai == "re_cay_quy"))
            return True
        if loai in ("tang_da_rung",):
            r = self._cot_da(cells, m, seed, lon=True)          # cột đá khắc sóng Đông Sơn (THIET_KE_MAN §4.4 điểm nhấn)
            C.in_vung(self.tr, C.cham_in(self.tr, C.co_lai(r["T"], 6) * (self.n_lo > 0.45), seed + 3, 9.0, 1.3, 3.0), REU, 0.8)
            return True
        if loai in ("tang_da", "tang_da_am", "bui_duong_xi"):
            F = self._chan_huu_co(cells, m, seed)
            cao = 30 if len(cells) > 2 else 24
            r = C.khoi_3_4(self.tr, F, cao, seed, "da", bong_dx=22, bong_dy=15)
            self.gan_hang(r["S"], cells, cao)
            C.in_vung(self.tr, C.cham_in(self.tr, C.co_lai(r["T"], 6) * (self.n_lo > 0.4), seed + 3, 9.0, 1.3, 3.0), REU, 0.8)
            if loai == "bui_duong_xi":
                for j in range(3):
                    fx, fy = self.P(min(xs) + (j + 0.5) * (max(xs) - min(xs) + 1) / 3, max(ys) + 0.4)
                    self.ve_lop(lambda t, fx=fx, fy=fy, j=j: D3.duong_xi(t, fx, fy - cao, K, seed + j, a=0.9, co=1.1), cells=cells,
                                nang=int(40 * K), bong=False)
            return True
        if loai == "bui_truc":
            for (x, y) in cells:
                c1 = [(x, y)]
                m1 = np.zeros((H, W), np.float32)
                a_, b_ = self.P(x, y)
                m1[int(b_):int(b_ + O), int(a_):int(a_ + O)] = 1
                r = C.khoi_3_4(self.tr, self._chan_huu_co(c1, m1, seed + x), 6, seed + x * 3 + y, "da", mat_mau=GO, bong_dx=16, bong_dy=11)
                self.gan_hang(r["S"], c1, 6)
                tx, ty = self.P(x + 0.5, y + 0.85)
                self.ve_lop(lambda t, tx=tx, ty=ty, s=x * 31 + y: D3.bui_truc(t, tx, ty - 6 * K, K, self.seed + s), cells=c1,
                            nang=int(44 * K), bong=False)
            return True
        if loai in ("bo_ruong", "bo_ruong_c3"):
            r = de(10, mat=GIAY_TOI)
            C.co_muc(self.tr, C.co_lai(r["T"], 6), seed + 3, mat_do=3.0, a=0.55)
            C.in_vung(self.tr, C.cham_in(self.tr, C.co_lai(r["T"], 4) * (self.n_lo > 0.45), seed + 4, 10.0, 1.2, 2.6), REU, 0.7)
            return True
        if loai == "choi_canh":
            de(8, mat=GIAY_TOI)
            self.ve_lop(lambda t: D3.choi_canh(t, cx, cy - 8 * K, wu, K, seed), cells=cells, nang=int(46 * K), bong=False)
            return True
        return False

    def _anh_sang_c3(self):
        """Ánh sáng chương 3 (THIET_KE_MAN §4.4 "tán rừng 0,8 với tia nắng xuyên lá"): tán rừng = nhân nhẹ (≥ 0,5, chỉ lớp nền); bóng
        gạch hẹp quanh chân vách và khối (dao cắt, không dải mờ); 2–3 VỆT NẮNG chéo in bằng chấm hạt giấy (halftone) thưa dần về mép —
        không đĩa sáng, không gradient. Đom đóm / phấn hoa chỉ ở vùng vách & lề (không bao giờ trông như đạn trong vùng chơi)."""
        L = self.L
        C.lam_toi(self.tr, 1.0 - (1.0 - L.toi) * 0.35, None)
        khoi = np.clip(L.mat_na_o(lambda c: c in "#D") + (self.phu > 0.4), 0, 1) * (1 - self.m_sau)
        if khoi.max() > 0:
            d = ndimage.distance_transform_edt(khoi < 0.5)
            dai = np.clip(1.0 - d / 34.0, 0, 1) * (khoi < 0.5) * self.vung_choi(0)
            dai = dai * (self.n_lo > 0.25 + 0.2 * (d / 34.0))
            gach = C.van_gach(H, W, 10.0, 2.0, seed=self.seed % 13 + 29)
            C.in_vung(self.tr, gach * dai, MUC, 0.45, mep=0.3, lo=0.3)
        rnd = random.Random(self.seed + 1700)
        vc = self.vung_choi(0)
        n_vet = 2 if L.loai != "trum" else 3
        for i in range(n_vet):
            x0 = OX + rnd.uniform(2, 14) * O
            g = rnd.uniform(0.35, 0.6) * (1 if rnd.random() < 0.5 else -1)
            rong = rnd.uniform(0.9, 1.4) * O

            def cham(v, x0=x0, g=g, rong=rong):
                b = 16.0
                for yy in np.arange(OY, OY + GH * O, b * 0.8):
                    xc = x0 + (yy - OY) * math.tan(g)
                    lech = (int((yy - OY) / (b * 0.8)) % 2) * b * 0.5
                    for xx in np.arange(xc - rong + lech, xc + rong, b):
                        dd = abs(xx - xc) / rong
                        rad = 3.2 * (1 - dd) ** 0.8 + rnd.uniform(-0.3, 0.3)
                        if rad > 0.8:
                            v.tron(xx, yy, rad)
            m = C.ve_ca_to(self.tr, cham, 2) * vc * (1 - self.m_sau)
            C.in_vung(self.tr, m, GIAY, 0.45, kieu="phu")
        # đom đóm / phấn hoa: chấm nghệ nhỏ + chấm giấy, CHỈ trên vách / lề
        ngoai = (self.vung_choi(10) < 0.5).astype(np.float32)

        def dom(v):
            for _ in range(40):
                v.tron(rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(2.5, 4.0))
        C.in_vung(self.tr, C.ve_ca_to(self.tr, dom, 2) * ngoai, NGHE, 0.9, kieu="phu")
        self._vong_in_c2()
        self.ghi_chu.append(f"chương 3: {n_vet} vệt nắng chấm hạt, đom đóm ở lề")

    # ------------------------------------------------------------ vùng chơi
    def vung_choi(self, them_logic: float = 0.0) -> np.ndarray:
        """Mặt nạ các ô KHÔNG phải vách (người/quái/đạn có thể ở đó), nở thêm `them_logic` px logic."""
        m = np.zeros((H, W), np.float32)
        for y in range(GH):
            for x in range(GW):
                if self.L.luoi[y][x] not in "#D":
                    a, b = self.P(x, y)
                    m[int(b):int(b + O), int(a):int(a + O)] = 1
        if them_logic > 0:
            m = (ndimage.distance_transform_edt(m < 0.5) <= them_logic * K).astype(np.float32)
        return m

    def vung_nguy(self) -> np.ndarray:
        """Px có thể nằm trong hình nhân vật đứng gần: ngang ±12 px logic, từ chân lên 44 px logic."""
        m = self.vung_choi(0)
        a = ndimage.maximum_filter1d(m, size=2 * 12 * K + 1, axis=1)
        n = 44 * K + 1
        a = ndimage.maximum_filter1d(a, size=n, axis=0, origin=-(n // 2))
        return a

    # ------------------------------------------------------------ xuất
    def mat_na_cua(self) -> np.ndarray:
        """Mặt nạ bool cỡ tờ của khung cửa trống đồng (cua_vung) — mảnh xếp theo y không được có pixel ở đây."""
        m = np.zeros((H, W), bool)
        v = self.cua_vung()
        if v is not None:
            x, y, w, h = v
            m[max(0, OY + int(y * K)):OY + int((y + h) * K), max(0, OX + int(x * K)):OX + int((x + w) * K)] = True
        return m

    def tach_manh(self, rgb: np.ndarray):
        """Tách mảnh xếp theo y từ lớp nền `rgb` (ảnh nền ĐÃ LƯU — mảnh trùng từng pixel với nen.png): mỗi nhãn hàng ×
        thành phần liên thông → một mảnh RGBA. Bỏ vùng khung cửa (cửa luôn vẽ trên mảnh)."""
        nguy = self.vung_nguy()
        sel = (self.phu > 0.02) & (nguy > 0) & (self.hang > -99) & ~self.mat_na_cua()
        manh = []
        for r in sorted(set(np.unique(self.hang[sel]).tolist())):
            mr = sel & (self.hang == r)
            if mr.sum() < 40:
                continue
            nn, lab = cv2.connectedComponents(cv2.dilate(mr.astype(np.uint8), np.ones((9, 9), np.uint8)))
            for i in range(1, nn):
                mm = mr & (lab == i)
                ys, xs = np.nonzero(mm)
                if len(xs) < 40:
                    continue
                x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
                a = np.where(mm[y0:y1, x0:x1], self.phu[y0:y1, x0:x1], 0)
                img = np.dstack([rgb[y0:y1, x0:x1], (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)])
                img[img[..., 3] == 0, :3] = 0
                manh.append({"hang": int(r), "x": int(x0), "y": int(y0), "img": img})
        return manh

    def do_phu_chan(self) -> dict:
        """Hình vẽ khớp ô va chạm: với mỗi ô `#` lộ ra vùng chơi (giáp ô không phải vách), tỉ lệ pixel của ô được phủ bởi
        khối/vách đã vẽ (lớp phủ xếp theo y `phu` > 0,5 — đúng mặt nạ đã in). Cụm `#` trong lòng phòng phải ≥ 0,7 (đọc được
        là chặn đi + chặn đạn); vách mép (lùi mép lởm chởm, đá vụn lấp khe) ≥ 0,5."""
        L = self.L
        arr = np.array([[c == "#" for c in row] for row in L.luoi])
        lab, n = ndimage.label(arr)
        bien = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        trong, vach, thieu = [], [], []
        for y in range(1, GH - 1):
            for x in range(1, GW - 1):
                if not arr[y, x]:
                    continue
                if not any(L.luoi[y + dy][x + dx] not in "#D" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    continue
                a, b = self.P(x, y)
                f = float((self.phu[int(b):int(b + O), int(a):int(a + O)] > 0.5).mean())
                o_trong = lab[y, x] not in bien
                (trong if o_trong else vach).append(f)
                if f < (0.7 if o_trong else 0.5):
                    thieu.append([x, y, round(f, 2), "trong" if o_trong else "vach"])
        return {"trong_min": round(min(trong), 3) if trong else 1.0, "vach_min": round(min(vach), 3) if vach else 1.0,
                "so_o_trong": len(trong), "so_o_vach": len(vach), "thieu": thieu}

    def xuat(self, thu_muc: str, so_do: dict | None = None):
        os.makedirs(thu_muc, exist_ok=True)
        # Chương 2 (ruộng `t` ngập khi vỡ cống — THIET_KE_MAN §4.3): dựng lớp ngập từ nền CHƯA nhân sắc giấy rồi nhân cùng sắc giấy
        # chương như nền — không thì nước nông hiện sáng chói trên nền đêm. Chương 1 giữ cách cũ (ảnh triều chương 1 không đổi).
        trieu_som = None
        if self.m_trieu.max() > 0 and self.L.chuong == 2:
            ov_, bot_ = self.lop_trieu()
            if NUONG_TRUOC and self.L.chuong in GIAY_CHUONG_NHAN:
                nhan = np.array(GIAY_CHUONG_NHAN[self.L.chuong], np.float32)
                for a_ in (ov_, bot_):
                    a_[..., :3] = np.clip(a_[..., :3].astype(np.float32) * nhan + 0.5, 0, 255).astype(np.uint8)
                    a_[..., :3] = np.clip(nhuom_cham_c2(a_[..., :3].astype(np.float32) / 255.0) * 255 + 0.5, 0, 255).astype(np.uint8)
            trieu_som = (ov_, bot_)
        if NUONG_TRUOC:
            # lá dừa → nền (lá đã cắt khỏi vùng chơi + 6 px); sắc giấy chương nhân sẵn
            a = np.clip(self.truoc.a, 0, 1)[..., None]
            self.tr.img = self.tr.img * (1 - a) + self.truoc.img * a
            self.truoc.a[:] = 0
            if self.L.chuong in GIAY_CHUONG_NHAN:      # phòng dùng chung (chuong 0: Miếu, Chợ) đổi chương → F vẫn nhân giấy theo chương
                self.tr.img = self.tr.img * np.array(GIAY_CHUONG_NHAN[self.L.chuong], np.float32)
        if self.L.chuong == 2:
            self.tr.img = nhuom_cham_c2(np.clip(self.tr.img, 0, 1))
        elif self.L.chuong == 3:
            self.tr.img = nhuom_luc_c3(np.clip(self.tr.img, 0, 1))
        rgb = (np.clip(self.tr.img, 0, 1) * 255 + 0.5).astype(np.uint8)
        # NỀN: PNG bảng 256 màu (không JPEG — JPEG gợn mép son/nghệ ra màu lẻ sát lõi đạn, xem review M1): lượng tử median cut
        # không hoà sắc, rồi đẩy từng màu bảng vi phạm luật màu đạn (06 §2, cả ΔE00 thuần lẫn sàn ΔE76, cả sau Ác Mộng) về mực.
        if self.L.chuong in (2, 3):
            import kiem_mau as KM
            KV.BO_AC_MONG = KM._bo_ac_mong()
        else:
            KV.BO_AC_MONG = None
        q = Image.fromarray(rgb, "RGB").quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        bang = np.array(q.getpalette()[:768], np.float64).reshape(-1, 3)
        self.so_mau_bang_sua = bang_giu_cach_dan(bang)
        # Review chéo M2 mục 2 (tồn M1 "nén VRAM nen_phong/*"): bản ASTC / ETC2 đã giải phải đạt luật màu đạn như PNG — giữ cả
        # LÂN CẬN Lab của mỗi màu bảng ngoài dải gãy ΔE00, rồi vòng kín nén thử ASTC bằng Godot (kgd_vram.py). Không có Godot: chỉ bước 0.
        self.so_mau_vung = KV.sua_bang_vung(bang)
        self.vram_giu = KV.giu_cach_vram(q, bang, vong=VRAM_VONG) if not self.nhanh else {"bo_qua": "--nhanh"}
        q.putpalette(np.clip(np.round(bang), 0, 255).astype(np.uint8).reshape(-1).tolist())
        q.save(os.path.join(thu_muc, "nen.png"), optimize=True)
        rgb = np.asarray(q.convert("RGB"))
        for cu in ("nen.jpg", "nen.jpg.import"):
            if os.path.exists(os.path.join(thu_muc, cu)):
                os.remove(os.path.join(thu_muc, cu))
        # mảnh xếp theo y → tờ ghép (xếp kệ)
        manh = self.tach_manh(rgb)
        manh.sort(key=lambda m: -m["img"].shape[0])
        Wt = 2048
        x = y = hk = 0
        pos = []
        for m in manh:
            h_, w_ = m["img"].shape[:2]
            if x + w_ + 2 > Wt:
                x = 0
                y += hk + 2
                hk = 0
            pos.append((x, y))
            x += w_ + 2
            hk = max(hk, h_)
        Ht = max(1, y + hk)
        Ht = int(math.ceil(Ht / 4) * 4)
        to = np.zeros((Ht, Wt, 4), np.uint8)
        ds = []
        for m, (px, py) in zip(manh, pos):
            h_, w_ = m["img"].shape[:2]
            to[py:py + h_, px:px + w_] = m["img"]
            ds.append({"vung": [px, py, w_, h_],
                       "vi_tri": [round((m["x"] - OX) / K, 2), round((m["y"] - OY) / K, 2)],
                       "hang": m["hang"], "y_sap": (m["hang"] + 1) * 16})
        ds.sort(key=lambda e: (e["y_sap"], e["vi_tri"][0]))
        da_ghi = {"nen.png"}
        vram = W * H * 3 * 4 / 3                 # RGB8 + mipmap (nhập Lossless như hiện tại)
        if ds:
            KK.giu_cach_dan(to)
            Image.fromarray(to, "RGBA").save(os.path.join(thu_muc, "dao_cu.png"), optimize=True)
            da_ghi.add("dao_cu.png")
            vram += to.shape[0] * to.shape[1] * 4 * 4 / 3
        # lớp trước — CẮT theo hộp bao (mép chia hết 4 px → gốc là số nguyên px logic)
        truoc_goc = None
        a8 = self.truoc.rgba()
        hop = _hop_bao(a8[..., 3] > 0)
        if hop is not None:
            x0, y0, x1, y1 = hop
            KK.giu_cach_dan(a8)
            Image.fromarray(np.ascontiguousarray(a8[y0:y1, x0:x1]), "RGBA").save(os.path.join(thu_muc, "truoc.png"), optimize=True)
            truoc_goc = [(x0 - OX) // K, (y0 - OY) // K]
            da_ghi.add("truoc.png")
            vram += (x1 - x0) * (y1 - y0) * 4 * 4 / 3
        # bãi triều — hai lớp chung một hộp bao
        trieu_goc = None
        if self.m_trieu.max() > 0:
            ov, bot = trieu_som if trieu_som is not None else self.lop_trieu()
            hop = _hop_bao((ov[..., 3] > 0) | (bot[..., 3] > 0))
            if hop is not None:
                x0, y0, x1, y1 = hop
                for ten, a_ in (("trieu.png", ov), ("trieu_bot.png", bot)):
                    c_ = np.ascontiguousarray(a_[y0:y1, x0:x1])
                    KK.giu_cach_dan(c_)
                    Image.fromarray(c_, "RGBA").save(os.path.join(thu_muc, ten), optimize=True)
                    da_ghi.add(ten)
                    vram += (x1 - x0) * (y1 - y0) * 4 * 4 / 3
                trieu_goc = [(x0 - OX) // K, (y0 - OY) // K]
        # dọn lớp cũ không còn dùng (sơ đồ bỏ ô `t`, lá dừa bị cắt hết...) — kể cả .import, để không bị đóng gói / quét màu
        for f in ("dao_cu.png", "truoc.png", "trieu.png", "trieu_bot.png"):
            if f not in da_ghi:
                for g in (f, f + ".import"):
                    if os.path.exists(os.path.join(thu_muc, g)):
                        os.remove(os.path.join(thu_muc, g))
        cua = self.cua_vung()
        meta = {
            "id": self.id,
            "ti_le": 1.0 / K,
            "goc": [-MX, -MT],
            "co": [W // K, H // K],
            "co_px": [W, H],
            "nen": "nen.png",
            "dao_cu": "dao_cu.png" if ds else "",
            "manh": ds,
            "truoc": "truoc.png" if truoc_goc is not None else "",
            "truoc_goc": truoc_goc,
            "truoc_thay": round(getattr(self, "truoc_thay", 0.0), 3),
            "truoc_da_nuong": NUONG_TRUOC,
            "giay_da_nuong": NUONG_TRUOC and self.L.chuong in GIAY_CHUONG_NHAN,
            "giay_nhan": list(GIAY_CHUONG_NHAN[self.L.chuong]) if NUONG_TRUOC and self.L.chuong in GIAY_CHUONG_NHAN else None,
            "trieu": "trieu.png" if trieu_goc is not None else "",
            "trieu_bot": "trieu_bot.png" if trieu_goc is not None else "",
            "trieu_goc": trieu_goc,
            "cua": None if cua is None else {"x": cua[0] + CUA_NUA_W, "y": 16, "y_sap": CUA_Y_SAP,
                                             "vung": [cua[0], cua[1], cua[2], cua[3]]},
            "lua": self.lua,
            "dong": self.dong,
            "san": self.L.san,
            "toi": self.L.toi,
            "chan_phu": self.do_phu_chan(),
            "vram_mb": round(vram / 2 ** 20, 1),
            "bang_mau_sua": self.so_mau_bang_sua,
            "bang_mau_vram": {"vung": self.so_mau_vung, **{k: v for k, v in self.vram_giu.items()}},
            "diem_nhan_tu_sinh": self.dn_tu_sinh,
            "so_do": {"luoi": list(so_do["luoi"]), "diem_nhan": list(so_do.get("diem_nhan", []))} if so_do else None,
            "ghi_chu": self.ghi_chu,
        }
        with open(os.path.join(thu_muc, "phong.json"), "w", encoding="utf-8") as f:
            json.dump(meta, f, ensure_ascii=False, indent=1)
            f.write("\n")
        return meta

    def lop_trieu(self):
        """Bãi triều dâng: dựng lại vùng `t` dạng nước nông (từ chính nền khô) → RGBA alpha = vùng; vạch bọt báo trước."""
        m = self.m_trieu
        tmp = Tranh(W, H, ss=2, seed=self.seed % 83 + 9, giay=None, toi_mep=0.0)
        tmp.img = self.tr.img.copy()
        tmp.a = np.ones((H, W), np.float32)
        # chàm nhạt in PHỦ lên giấy sáng (không nhân lên cát → xanh rêu #8C8D69; review GĐMT lượt 1 C4/5.2)
        C.in_nuoc_nong(tmp, m, self.seed + 13)
        al = C.no_ra(m, 10)
        rgb = (np.clip(tmp.img, 0, 1) * 255 + 0.5).astype(np.uint8)
        ov = np.dstack([rgb, (np.clip(al, 0, 1) * 255 + 0.5).astype(np.uint8)])
        ov[ov[..., 3] == 0, :3] = 0
        # bọt báo trước: dải trắng điệp + cung mực chạy dọc mép NGOÀI vùng triều (phía bờ)
        b = Tranh(W, H, ss=2, seed=self.seed % 79 + 11, giay=None, toi_mep=0.0)
        d_out = ndimage.distance_transform_edt(m < 0.5)
        d_in = ndimage.distance_transform_edt(m >= 0.5)
        band = np.clip((10 - d_in) / 2, 0, 1) * np.clip((14 - d_out) / 2, 0, 1) * (1 - self.m_sau)
        C.in_vung(b, band, TRANG, 0.95, kieu="phu", mep=0.5)
        C.in_vung(b, np.clip((17 - np.abs(d_out - 14)) / 2.5, 0, 1) * np.clip(3 - np.abs(d_out - 14), 0, 1) * (1 - self.m_sau), MUC, 0.85, mep=0.4)
        bot = b.rgba()
        return ov, bot


def nhuom_cham_c2(img: np.ndarray) -> np.ndarray:
    """(…, 3) float 0..1 → cùng cỡ: tông không màu → thang CHAM_C2 theo độ sáng Y; trọng số giảm dần theo độ đậm sắc (max − min)
    để son / nghệ / chàm nước không bị nhuộm (đất kaki, giấy ố, đá xám thì nhuộm hết). Hàm thuần theo màu điểm ảnh (dùng chung cho nền và lớp ngập)."""
    y = img[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    sac = img[..., :3].max(-1) - img[..., :3].min(-1)
    lanh = img[..., 2] > img[..., 0]                    # sắc lạnh (chàm nước) giữ từ 0,06; sắc ấm chỉ giữ son / nghệ đậm (từ 0,17)
    w = np.clip(1.0 - (sac - np.where(lanh, 0.06, 0.17)) / 0.08, 0, 1)[..., None]
    bang = np.array([[int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)] for h in CHAM_C2_MAU], np.float32)
    ra = np.stack([np.interp(y, CHAM_C2_Y, bang[:, j]) for j in range(3)], axis=-1).astype(np.float32)
    return img[..., :3] * (1 - w) + ra * w


def nhuom_luc_c3(img: np.ndarray) -> np.ndarray:
    """Chương 3 "giấy lục": (…, 3) float 0..1 → tông không màu (giấy, mực, đá, đất — độ bão hoà HSV thấp) theo thang LUC_C3 theo độ sáng Y;
    trọng số giảm dần theo bão hoà để gỗ GO / GO_SANG, rêu REU, son, nghệ và chàm nước giữ màu in. Hàm thuần theo màu điểm ảnh."""
    y = img[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    mx = img[..., :3].max(-1)
    bh = (mx - img[..., :3].min(-1)) / np.maximum(mx, 1e-3)
    lanh = img[..., 2] > img[..., 0] + 0.03                   # chàm nước: giữ từ bão hoà 0,12
    w = np.clip(1.0 - (bh - np.where(lanh, 0.12, 0.30)) / 0.12, 0, 1)
    w = np.where(mx < 0.16, 1.0, w)[..., None]                 # mực sâu luôn về mực rêu
    bang = np.array([[int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)] for h in LUC_C3_MAU], np.float32)
    ra = np.stack([np.interp(y, LUC_C3_Y, bang[:, j]) for j in range(3)], axis=-1).astype(np.float32)
    return img[..., :3] * (1 - w) + ra * w


def _hop_bao(m: np.ndarray):
    """Hộp bao (x0, y0, x1, y1) px tờ của mặt nạ bool, mép chia hết cho K (gốc lớp cắt = số nguyên px logic). None nếu rỗng."""
    ys, xs = np.nonzero(m)
    if len(xs) == 0:
        return None
    x0, y0 = int(xs.min()) // K * K, int(ys.min()) // K * K
    x1 = min(W, -(-(int(xs.max()) + 1) // K) * K)
    y1 = min(H, -(-(int(ys.max()) + 1) // K) * K)
    return x0, y0, x1, y1


def _vi_pham_dan(c: np.ndarray, nguong: float = 20.5) -> np.ndarray:
    """Màu (N, 3) vi phạm luật màu đạn của tools/kiem_mau.py (06 §2): cách lõi DAN_A / DAN_B < nguong theo ΔE00 THUẦN hoặc
    luật có sàn ΔE76, trước hoặc sau shader Ác Mộng; hay tách nền (max ΔE tới MUC, DAN_VIEN) < nguong."""
    import kiem_mau as KM
    from kg_mau import DAN_A, DAN_B, DAN_VIEN
    q = np.clip(np.round(c), 0, 255).astype(np.uint8)
    xau = np.zeros(len(q), bool)
    for g_, n_ in (KV.BO_AC_MONG or [(None, None)]):     # chương 2: mọi bộ Ác Mộng theo chương (kiem_mau); chương 1: mặc định
        am = KM.ac_mong_nhieu(q, g_, n_)
        for g in (DAN_A, DAN_B):
            g = KM.hex_rgb(g)
            for x in (q, am):
                xau |= KM.de00_nhieu(g, x) < nguong
                xau |= KM.de_nhieu(g, x) < nguong
        for x in (q, am):
            xau |= np.maximum(KM.de_nhieu(KM.hex_rgb(MUC), x), KM.de_nhieu(KM.hex_rgb(DAN_VIEN), x)) < nguong
    return xau


def bang_giu_cach_dan(bang: np.ndarray) -> int:
    """Sửa tại chỗ bảng màu (N, 3) của nền: màu vi phạm luật màu đạn → in đậm về MỰC 25% mỗi lượt (≤ 8 lượt). Trả số màu sửa."""
    muc = np.array(KK.hex_rgb(MUC), np.float64)
    doi = np.zeros(len(bang), bool)
    for _ in range(8):
        xau = _vi_pham_dan(bang)
        if not xau.any():
            break
        bang[xau] = bang[xau] * 0.75 + muc * 0.25
        doi |= xau
    return int(doi.sum())


# ---------------------------------------------------------------- chạy

def bam_nguon(d: dict) -> str:
    """Băm sơ đồ + mã nướng (kgd_phong, kgd_canh, kgd_dao_cu, lõi kg_*): trùng thì bỏ qua (nướng mỗi phòng ~20 s)."""
    h = zlib.crc32(json.dumps(d, sort_keys=True, ensure_ascii=False).encode("utf-8"))
    for f in ("kgd_phong.py", "kgd_canh.py", "kgd_dao_cu.py", "kgd_dao_cu_c2.py", "kgd_dao_cu_c3.py", "kgd_vram.py", "kg_khac.py", "kg_hinh.py",
              "kg_mau.py"):
        with open(os.path.join(DIR, f), "rb") as fh:
            h = zlib.crc32(fh.read(), h)
    return f"{h & 0xFFFFFFFF:08x}"


def nuong_mot(d: dict, thu_muc: str, nhanh: bool = False, ep: bool = False) -> dict:
    bam = bam_nguon(d)
    pj = os.path.join(thu_muc, "phong.json")
    if not ep and os.path.exists(pj):
        with open(pj, encoding="utf-8") as f:
            cu = json.load(f)
        if cu.get("bam_nguon") == bam and os.path.exists(os.path.join(thu_muc, str(cu.get("nen", "nen.png")))):
            cu["_thoi_gian"] = 0.0
            return cu
    n = Nuong(d, nhanh)
    n.nuong()
    meta = n.xuat(thu_muc, d)
    meta["bam_nguon"] = bam
    with open(pj, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
        f.write("\n")
    meta["_thoi_gian"] = round(n.thoi_gian, 1)
    return meta


def tep_nhap(ids=None) -> list[str]:
    """Các lớp ảnh nen_phong/ mà bước nhập được phép sửa `.import`: chỉ của các sơ đồ `ids` vừa nướng (None = mọi sơ đồ — tat_ca.py).
    Lỗi cũ (29/10): `kgd_phong.py c3_01` sửa `.import` của MỌI phòng (đổi kiểu nén nền chương 1/2 ngoài ý muốn)."""
    import kg_import
    ds = kg_import.danh_sach_nen_phong()
    if ids is None:
        return ds
    tien_to = tuple(f"nen_phong/{i}/" for i in ids)
    return [r for r in ds if r.startswith(tien_to)]


def bat_mipmap(ids=None) -> int:
    """Tham số nhập của nen_phong/ (tên giữ cho nơi gọi cũ): theo kg_import.nen_lossy — nen.png WebP lossy, lớp khác lossless, TẮT mipmap
    (D lượt 2: nền vẽ 1 : 1 trên máy 1080, không cuộn; mipmap chỉ tốn +33% VRAM). CHỈ các lớp của sơ đồ `ids` (None = mọi sơ đồ).
    Trả số file .import đã sửa."""
    import kg_import
    return kg_import.nen_lossy(tep_nhap(ids))[0]


def kiem_pham_vi_nhap() -> bool:
    """Tự kiểm (tests/test_hinh_phong.gd): bước nhập sau khi nướng MỘT sơ đồ chỉ chạm lớp của sơ đồ đó, không chạm phòng khác."""
    import kg_import
    goi = []
    cu = kg_import.nen_lossy
    try:
        kg_import.nen_lossy = lambda rels: (goi.append(list(rels)), (0, []))[1]
        bat_mipmap(["c1_01"])
    finally:
        kg_import.nen_lossy = cu
    rels = goi[0] if goi else []
    ok = bool(rels) and all(r.startswith("nen_phong/c1_01/") for r in rels)
    print(f"kiem_pham_vi_nhap: {'ĐẠT' if ok else 'KHÔNG ĐẠT'} ({len(rels)} lớp: {', '.join(rels[:4])}{' …' if len(rels) > 4 else ''})")
    return ok


def sinh() -> list:
    """Cho tat_ca.py (NHOM_D2): nướng mọi sơ đồ assets/data/phong (bỏ qua sơ đồ không đổi), trả ảnh xem 25% để ghép tờ tổng hợp."""
    out = []
    ids = set()
    for d in doc_phong():
        meta = nuong_mot(d, os.path.join(DIR_RA, d["id"]))
        ids.add(d["id"])
        print(f"    nen_phong/{d['id']}: {meta['_thoi_gian']} s, {len(meta['manh'])} mảnh")
        im = Image.open(os.path.join(DIR_RA, d["id"], meta["nen"])).convert("RGBA")
        out.append((f"nen_phong/{d['id']}", np.asarray(im.resize((im.width // 4, im.height // 4), Image.LANCZOS)), 1))
    # dọn thư mục của sơ đồ đã bị xoá
    for p in glob.glob(os.path.join(DIR_RA, "*")):
        if os.path.isdir(p) and os.path.basename(p) not in ids:
            import shutil
            shutil.rmtree(p)
    n = bat_mipmap()
    if n:
        print(f"    nen_phong: bật mipmap {n} file — cần nhập lại (GODOT --headless --path . --import)")
    return out


def kiem_tat_dinh(id_: str = "c1_06") -> bool:
    """Nướng lại MỘT sơ đồ vào thư mục tạm (ép) rồi so md5 từng lớp ảnh + phong.json với bản trong assets/nen_phong (review M1:
    chưa có test tự động giữ tính tất định của bộ nướng). Chạy tùy chọn: `tat_ca.py --chi=D2 --kiem-tat-dinh` hoặc
    `kgd_phong.py --kiem-tat-dinh [id]`. Trả True khi trùng từng byte."""
    import hashlib
    import shutil
    import tempfile
    ds = doc_phong([id_])
    if not ds:
        print(f"kiem_tat_dinh: không có sơ đồ {id_}")
        return False
    tam = tempfile.mkdtemp(prefix="kgd_tat_dinh_", dir=DIR_OUT if os.path.isdir(DIR_OUT) else None)
    try:
        meta = nuong_mot(ds[0], tam, ep=True)
        goc = os.path.join(DIR_RA, id_)
        ok = True
        for ten in [meta.get(k, "") for k in ("nen", "dao_cu", "truoc", "trieu", "trieu_bot")] + ["phong.json"]:
            if not ten:
                continue
            a, b = os.path.join(tam, ten), os.path.join(goc, ten)
            if not os.path.exists(b):
                print(f"kiem_tat_dinh: {id_}/{ten} chưa có trong assets (chạy kgd_phong.py {id_})")
                ok = False
                continue
            ha = hashlib.md5(open(a, "rb").read()).hexdigest()
            hb = hashlib.md5(open(b, "rb").read()).hexdigest()
            if ha != hb:
                print(f"kiem_tat_dinh: {id_}/{ten} KHÁC ({ha[:8]} ≠ {hb[:8]}) — bộ nướng không tất định hoặc asset cũ hơn mã")
                ok = False
        print(f"kiem_tat_dinh {id_}: {'ĐẠT (trùng từng byte)' if ok else 'KHÔNG ĐẠT'}")
        return ok
    finally:
        shutil.rmtree(tam, ignore_errors=True)


def doc_phong(ids=None) -> list[dict]:
    out = []
    for p in sorted(glob.glob(os.path.join(DIR_PHONG, "*.json"))):
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
        if "luoi" not in d or len(d["luoi"]) != GH:
            continue
        if ids and d["id"] not in ids:
            continue
        out.append(d)
    return out


def main(argv) -> int:
    if "--kiem-pham-vi-nhap" in argv:
        return 0 if kiem_pham_vi_nhap() else 1
    if "--kiem-tat-dinh" in argv:
        ids = [a for a in argv if not a.startswith("--")]
        return 0 if kiem_tat_dinh(ids[0] if ids else "c1_06") else 1
    mau = "--mau" in argv
    ep = "--ep" in argv
    ids = [a for a in argv if not a.startswith("--")]
    ket = []
    if mau:
        with open(FILE_MAU, encoding="utf-8") as f:
            ds = json.load(f)
        for d in ds:
            if ids and d["id"] not in ids:
                continue
            meta = nuong_mot(d, os.path.join(DIR_OUT, "nen_phong_mau", d["id"]), ep=ep)
            ket.append(meta)
            print(f"{d['id']}: {meta['_thoi_gian']} s, {len(meta['manh'])} mảnh")
    if not mau or ids:
        for d in doc_phong(ids or None):
            meta = nuong_mot(d, os.path.join(DIR_RA, d["id"]), ep=ep)
            ket.append(meta)
            print(f"{d['id']}: {meta['_thoi_gian']} s, {len(meta['manh'])} mảnh")
    n = bat_mipmap(ids or None)
    if n:
        print(f"bật mipmap {n} file — cần nhập lại (GODOT --headless --path . --import)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
