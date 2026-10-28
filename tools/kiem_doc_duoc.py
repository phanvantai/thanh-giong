#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kiểm ĐỌC ĐƯỢC đạn địch trên ảnh chụp (docs/07 §9.5; story-002 AC6; mốc M2 (4) "đạt trên 10 ảnh trận trùm", 08).

Luật (07 §9.5): thu nhỏ ảnh 50%, mỗi viên đạn trong `<ảnh>.json` phải còn ≥ 1 pixel MÀU LÕI DÀNH RIÊNG (06 §2) — đạn nhỏ quá,
bị đè, bị chớp trắng / lớp phủ nhuộm, hoặc vẽ sai màu → trượt.

Đầu vào: ảnh PNG do game chụp (`--anh=` hoặc lệnh `anh` của kịch bản chạm, `src/main.gd::_capture`) + file kèm `<tên>.json`
cùng thư mục, đúng lược đồ `_capture` ghi:
    {"anh": "<tên>.png", "rong": W, "cao": H, "ti_le": k, "dan": [[x, y, r, loai], ...]}
  - x, y: tâm viên đạn theo PX ẢNH (đã nhân `ti_le` = px ảnh / px logic; Pixel 3: 1080 × 2160, k = 4), đúng chỗ BulletView vẽ.
  - r: bán kính hitbox theo px ảnh. loai: `BulletManager.kind` — 0 = loại A (lõi hồng), 1 = loại B (lõi chanh).
  Ảnh bị co/giãn sau khi chụp (cỡ PNG ≠ rong × cao, cùng tỉ lệ khung) → toạ độ nhân theo tỉ lệ; khác tỉ lệ khung → KHÔNG ĐÁNH GIÁ.

Màu lõi (nguồn — không tự đặt giá trị):
  - Lõi A `#FF3C8E`, lõi B `#B8FF2E`: docs/06-mi-thuat-am-thanh.md §2 dòng 91–92; cùng giá trị ở tools/sinh_hinh/kg_mau.py
    (DAN_A, DAN_B, dòng 41–42); tờ assets/dan/dan_dich_a.png / dan_dich_b.png vẽ lõi đúng hai màu này.
  - Dung sai: ΔE00 < 10 (`DUNG_SAI`). 06 §2 dòng 99–100 bắt mọi màu khác của sàn đấu cách lõi ≥ 20 ΔE00 (tools/kiem_mau.py NGUONG);
    10 = nửa khoảng đó, nên pixel trong dung sai gần lõi hơn hẳn mọi màu được phép nằm cạnh đạn. 06 không ghi số dung sai riêng cho
    ảnh chụp — 10 là suy ra từ ngưỡng 20, không phải số có sẵn trong tài liệu.
  - Ác Mộng (`--do-kho=ac_mong`): 06 §2 dòng 117 — shader `ac_mong` chỉ phủ LỚP NỀN, **không** áp lên đạn và HUD → lõi giữ nguyên
    hai màu trên. Cờ chỉ ghi nhãn chế độ vào báo cáo (json chưa ghi độ khó; nếu sau này có khoá `do_kho` thì đối chiếu). Hiện
    assets/shaders/ chưa có `ac_mong.gdshader` (M3), nên ảnh Ác Mộng lúc này trông như Thường (bao-cao/2026-10-18-m0b.md dòng 91).

Thu nhỏ: PIL `Image.reduce(2)` = lọc HỘP 2 × 2 (trung bình đúng 4 pixel) — gần cách màn điện thoại gộp điểm ảnh khi nhìn ở nửa cỡ
(06/07 không quy định bộ lọc). Vùng tìm quanh mỗi viên: hình tròn tâm (x/2, y/2), bán kính max(r/2, 1) + 1 px (bù làm tròn toạ độ).
Viên có tâm ngoài ảnh → bỏ qua (đếm riêng, không tính đạt/trượt).

Luật Hồ Tinh pha 2 (`--ho-tinh`, 07 §9.5 dòng 352; 03 §… "D. Ba bóng người" dòng 238): dấu đuôi lửa cáo của bản thật còn ≥ 2 pixel
màu lửa cáo ở 50%. CHƯA HỖ TRỢ: json chưa ghi vị trí bản thật / đuôi lửa, và bảng Khắc gỗ (kg_mau.py, 06 §0) chưa có màu "lửa cáo"
— chỉ có `#D8642E` ở bảng 32 màu (06 §2 dòng 84). Bật cờ → luật đó báo KHÔNG ĐÁNH GIÁ (không bao giờ ĐẠT). Việc của chương 2 (story-005).

Kết quả mỗi ảnh: ĐẠT (PASS) / KHÔNG ĐÁNH GIÁ (NOT ASSESSED: thiếu json, json hỏng, không có viên nào trong ảnh, luật không chạy được)
/ TRƯỢT (FAIL). Thứ hạng TRƯỢT > KHÔNG ĐÁNH GIÁ > ĐẠT. Mã thoát: 0 mọi ảnh ĐẠT, 1 có ảnh TRƯỢT, 2 có ảnh KHÔNG ĐÁNH GIÁ và không TRƯỢT.

Chạy:  python3 tools/kiem_doc_duoc.py <ảnh.png> [<ảnh.png> ...] [--do-kho=thuong|ac_mong] [--ho-tinh]
       python3 tools/kiem_doc_duoc.py --tu-kiem     sinh ảnh mẫu vào tools/out/kiem_doc_duoc_mau/ rồi kiểm (ĐẠT / TRƯỢT / KHÔNG
                                                   ĐÁNH GIÁ đúng mong đợi → mã 0) — Mac không vẽ được ảnh game (headless).
Cần Python 3 + Pillow + numpy (dùng ΔE00 của tools/kiem_mau.py).
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.join(DIR, "sinh_hinh"))

import kg_mau  # noqa: E402
from kiem_mau import de2000, srgb_lab  # noqa: E402  (ΔE00 thuần, 06 §2)

LOI = {0: kg_mau.DAN_A, 1: kg_mau.DAN_B}          # BulletManager.kind → màu lõi (06 §2 dòng 91–92)
TEN_LOAI = {0: "A (hồng)", 1: "B (chanh)"}
DUNG_SAI = 10.0                                    # ΔE00; = nửa ngưỡng tách 20 của 06 §2 (xem đầu file)
THU_NHO = 2                                        # 50%
LE_TIM = 1.0                                       # px (ảnh đã thu nhỏ) cộng vào bán kính vùng tìm
DO_KHO = ("thuong", "ac_mong")

DAT, KDG, TRUOT = "ĐẠT", "KHÔNG ĐÁNH GIÁ", "TRƯỢT"
NHAN = {DAT: "PASS", KDG: "NOT ASSESSED", TRUOT: "FAIL"}
HANG = {DAT: 0, KDG: 1, TRUOT: 2}
MA_THOAT = {DAT: 0, KDG: 2, TRUOT: 1}

DIR_MAU = os.path.join(DIR, "out", "kiem_doc_duoc_mau")


def _hex(c) -> str:
    return "#%02X%02X%02X" % tuple(int(v) for v in c[:3])


def _lab_loi() -> dict[int, np.ndarray]:
    return {k: srgb_lab(np.array(kg_mau.hex_rgb(h), np.float64)) for k, h in LOI.items()}


def doc_json(png: str) -> tuple[dict | None, str]:
    p = os.path.splitext(png)[0] + ".json"
    if not os.path.isfile(p):
        return None, "thiếu %s" % os.path.basename(p)
    try:
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError) as e:
        return None, "json hỏng (%s)" % e
    if not isinstance(d, dict) or not isinstance(d.get("dan"), list):
        return None, "json không có mảng `dan`"
    return d, ""


def kiem_anh(png: str, do_kho: str = "thuong", ho_tinh: bool = False) -> dict:
    """Kiểm một ảnh. Trả {ket_qua, ly_do, kiem, ngoai, truot: [...], ghi_chu: [...]}."""
    kq = {"anh": png, "ket_qua": DAT, "ly_do": "", "kiem": 0, "ngoai": 0, "truot": [], "ghi_chu": []}

    def khong_danh_gia(ly_do: str) -> dict:
        kq["ket_qua"], kq["ly_do"] = KDG, ly_do
        return kq

    try:
        img = Image.open(png).convert("RGB")
    except OSError as e:
        return khong_danh_gia("không mở được ảnh (%s)" % e)
    d, loi = doc_json(png)
    if d is None:
        return khong_danh_gia(loi)
    if "do_kho" in d and d["do_kho"] != do_kho:
        kq["ghi_chu"].append("json ghi do_kho=%s nhưng chạy với --do-kho=%s" % (d["do_kho"], do_kho))
    if not d["dan"]:
        return khong_danh_gia("json không có viên đạn nào (`dan` rỗng) — chụp lúc không có đạn thì không kiểm được")

    w, h = img.size
    rong, cao = float(d.get("rong", w) or w), float(d.get("cao", h) or h)
    sx, sy = w / rong, h / cao
    if abs(sx - sy) > 0.01 * max(sx, sy):
        return khong_danh_gia("ảnh %d × %d khác tỉ lệ khung json %g × %g" % (w, h, rong, cao))
    if abs(sx - 1.0) > 1e-6:
        kq["ghi_chu"].append("ảnh %d × %d ≠ json %g × %g → toạ độ nhân %.3f" % (w, h, rong, cao, sx))

    nho = img.reduce(THU_NHO)                      # lọc hộp 2 × 2
    a = np.asarray(nho, dtype=np.float64)
    nh, nw = a.shape[:2]
    lab_loi = _lab_loi()
    yy, xx = np.mgrid[0:nh, 0:nw]

    for i, v in enumerate(d["dan"]):
        try:
            x, y, r, loai = float(v[0]) * sx, float(v[1]) * sy, float(v[2]) * sx, int(v[3])
        except (TypeError, ValueError, IndexError):
            return khong_danh_gia("viên #%d sai lược đồ: %r" % (i, v))
        if not (0 <= x < w and 0 <= y < h):
            kq["ngoai"] += 1
            continue
        cx, cy = x / THU_NHO, y / THU_NHO
        bk = max(r / THU_NHO, 1.0) + LE_TIM
        x0, x1 = max(0, int(cx - bk)), min(nw, int(cx + bk) + 2)
        y0, y1 = max(0, int(cy - bk)), min(nh, int(cy + bk) + 2)
        # tâm pixel (i + 0,5) trong hình tròn
        m = ((xx[y0:y1, x0:x1] + 0.5 - cx) ** 2 + (yy[y0:y1, x0:x1] + 0.5 - cy) ** 2) <= bk * bk
        px = a[y0:y1, x0:x1][m]
        kq["kiem"] += 1
        loai_kiem = [loai] if loai in LOI else list(LOI)   # loại lạ → nhận lõi nào cũng được, có ghi chú
        if loai not in LOI:
            kq["ghi_chu"].append("viên #%d loại %d lạ (BulletManager.kind chỉ có 0/1) — so với cả hai lõi" % (i, loai))
        lab = srgb_lab(px) if len(px) else np.zeros((0, 3))
        dem = 0
        de_min = np.full(len(px), np.inf)
        for k in loai_kiem:
            de = de2000(lab_loi[k][None, :], lab) if len(px) else np.zeros(0)
            dem += int(np.count_nonzero(de < DUNG_SAI))
            de_min = np.minimum(de_min, de)
        if dem >= 1:
            continue
        # màu thấy được: 3 màu gần lõi nhất trong vùng
        mau, idx = np.unique(px.astype(np.uint8), axis=0, return_index=True) if len(px) else (np.zeros((0, 3)), [])
        thu = sorted(((float(de_min[j]), _hex(c)) for c, j in zip(mau, idx)))[:3]
        kq["truot"].append({
            "vien": i, "loai": TEN_LOAI.get(loai, str(loai)), "x": round(x), "y": round(y), "r": r,
            "x50": round(cx, 1), "y50": round(cy, 1), "so_px": int(len(px)),
            "mau_gan_nhat": ["%s (ΔE00 %.1f)" % (hx, de) for de, hx in thu],
        })

    if kq["truot"]:
        kq["ket_qua"] = TRUOT
        kq["ly_do"] = "%d/%d viên không còn pixel lõi ở 50%%" % (len(kq["truot"]), kq["kiem"])
    elif kq["kiem"] == 0:
        return khong_danh_gia("mọi viên (%d) có tâm ngoài ảnh" % kq["ngoai"])
    if ho_tinh:
        kq["ghi_chu"].append("luật đuôi lửa cáo Hồ Tinh: KHÔNG ĐÁNH GIÁ — chưa hỗ trợ (json chưa có vị trí bản thật; bảng Khắc gỗ chưa có màu lửa cáo)")
        if kq["ket_qua"] == DAT:
            kq["ket_qua"], kq["ly_do"] = KDG, "đạn đạt; luật đuôi lửa cáo Hồ Tinh chưa chạy được"
    return kq


def in_ket_qua(kq: dict, do_kho: str) -> None:
    kqs = kq["ket_qua"]
    dong = "%s (%s)  %s  [do_kho=%s]" % (kqs, NHAN[kqs], kq["anh"], do_kho)
    if kq["kiem"] or kq["ngoai"]:
        dong += "  %d viên kiểm, %d ngoài ảnh" % (kq["kiem"], kq["ngoai"])
    if kq["ly_do"]:
        dong += "  — " + kq["ly_do"]
    print(dong)
    for t in kq["truot"]:
        print("    viên #%d loại %s tại (%d, %d) px ảnh, r %.1f → (%.1f, %.1f) ở 50%%, %d px trong vùng; màu gần lõi nhất: %s" % (
            t["vien"], t["loai"], t["x"], t["y"], t["r"], t["x50"], t["y50"], t["so_px"], ", ".join(t["mau_gan_nhat"]) or "—"))
    for g in kq["ghi_chu"]:
        print("    ghi chú: " + g)


def chay(anh: list[str], do_kho: str, ho_tinh: bool) -> int:
    tong = DAT
    dem = {DAT: 0, KDG: 0, TRUOT: 0}
    for p in anh:
        kq = kiem_anh(p, do_kho, ho_tinh)
        in_ket_qua(kq, do_kho)
        dem[kq["ket_qua"]] += 1
        if HANG[kq["ket_qua"]] > HANG[tong]:
            tong = kq["ket_qua"]
    print("Tổng: %d ảnh — %d ĐẠT, %d KHÔNG ĐÁNH GIÁ, %d TRƯỢT → %s (%s); lõi A %s, B %s, ΔE00 < %g, thu nhỏ 50%% lọc hộp" % (
        len(anh), dem[DAT], dem[KDG], dem[TRUOT], tong, NHAN[tong], kg_mau.DAN_A, kg_mau.DAN_B, DUNG_SAI))
    return MA_THOAT[tong]


# ----------------------------------------------------------------------------------------------- tự kiểm bằng ảnh mẫu

def _dia(dr: ImageDraw.ImageDraw, x: float, y: float, r: float, loi: str) -> None:
    """Đĩa 3 vòng như tờ đạn (HUONG §6.1): vành mực, quầng điệp, lõi. `r` = bán kính hitbox (px ảnh); lõi = hitbox."""
    for rr, c in ((r + 6, kg_mau.MUC), (r + 3, kg_mau.DAN_VIEN), (r, loi)):
        dr.ellipse((x - rr, y - rr, x + rr, y + rr), fill=c)


def _anh_mau(ten: str, dan_ve: list, dan_json: list | None, k: float = 4.0, w: int = 1080, h: int = 2160) -> str:
    img = Image.new("RGB", (w, h), kg_mau.GIAY)
    dr = ImageDraw.Draw(img)
    dr.rectangle((0, h // 2, w, h), fill=kg_mau.CHAM)          # nửa dưới nước chàm (nền tối)
    dr.rectangle((0, 0, w, 160), fill=kg_mau.MUC)               # dải HUD
    for v in dan_ve:
        v[0](dr, *v[1:])
    p = os.path.join(DIR_MAU, ten + ".png")
    img.save(p)
    pj = os.path.splitext(p)[0] + ".json"
    if dan_json is None:
        if os.path.exists(pj):
            os.remove(pj)
    else:
        with open(pj, "w", encoding="utf-8") as f:
            json.dump({"anh": ten + ".png", "rong": w, "cao": h, "ti_le": k, "dan": dan_json}, f)
    return p


def tu_kiem() -> int:
    os.makedirs(DIR_MAU, exist_ok=True)
    A, B = kg_mau.DAN_A, kg_mau.DAN_B
    # (x, y, r, loai) theo px ảnh 1080 × 2160, k = 4 (Pixel 3): đạn 6/8/10 px logic → r hitbox 3 × 4 … (cỡ nhỏ nhất r = 12)
    tot = [(200, 600, 12, 0), (540, 800, 16, 1), (900, 1400, 20, 0), (300, 1700, 12, 1), (1075, 900, 12, 0), (-30, 500, 12, 0)]
    ve_tot = [(_dia, x, y, r, LOI[l]) for x, y, r, l in tot]
    mau = {
        "dat": (_anh_mau("dat", ve_tot, [list(t) for t in tot]), DAT),
        # #1 lõi 1 px (r 0,5) giữa quầng điệp → lọc hộp trộn mất lõi; #2 vẽ màu son (không dành riêng); #3 loại 0 mà vẽ lõi chanh
        "truot": (_anh_mau("truot", [(_dia, 200, 600, 12, A), (_dia, 540, 800, 0.5, A), (_dia, 700, 1500, 12, kg_mau.SON),
                                    (_dia, 300, 1700, 12, B)],
                          [[200, 600, 12, 0], [540, 800, 0.5, 0], [700, 1500, 12, 0], [300, 1700, 12, 0]]), TRUOT),
        "khong_json": (_anh_mau("khong_json", ve_tot, None), KDG),
        "json_rong": (_anh_mau("json_rong", [], []), KDG),
        "ngoai_anh": (_anh_mau("ngoai_anh", [], [[-40, 100, 12, 0], [1200, 300, 12, 1]]), KDG),
        "co_nho": (None, DAT),        # ảnh 540 × 1080 (co sau khi chụp) với json 1080 × 2160 → toạ độ nhân 0,5
    }
    nho = Image.open(mau["dat"][0]).resize((540, 1080), Image.Resampling.BOX)
    p = os.path.join(DIR_MAU, "co_nho.png")
    nho.save(p)
    with open(os.path.join(DIR_MAU, "co_nho.json"), "w", encoding="utf-8") as f:
        json.dump({"anh": "co_nho.png", "rong": 1080, "cao": 2160, "ti_le": 4.0, "dan": [list(t) for t in tot]}, f)
    mau["co_nho"] = (p, DAT)

    sai = 0
    for ten, (p, mong) in mau.items():
        kq = kiem_anh(p)
        in_ket_qua(kq, "thuong")
        if kq["ket_qua"] != mong:
            print("  !! %s: mong %s, ra %s" % (ten, mong, kq["ket_qua"]))
            sai += 1
    kq = kiem_anh(mau["truot"][0])
    if sorted(t["vien"] for t in kq["truot"]) != [1, 2, 3]:
        print("  !! truot: mong viên #1, #2, #3 trượt, ra %s" % [t["vien"] for t in kq["truot"]])
        sai += 1
    kq = kiem_anh(mau["dat"][0], "ac_mong", ho_tinh=True)
    in_ket_qua(kq, "ac_mong")
    if kq["ket_qua"] != KDG:
        print("  !! dat --ho-tinh: mong KHÔNG ĐÁNH GIÁ, ra %s" % kq["ket_qua"])
        sai += 1
    print("Tự kiểm: %s (%d sai) — ảnh mẫu ở %s" % ("ĐÚNG MONG ĐỢI" if sai == 0 else "LỆCH", sai, DIR_MAU))
    return 0 if sai == 0 else 1


def main(argv: list[str]) -> int:
    do_kho, ho_tinh, anh = "thuong", False, []
    for a in argv:
        if a == "--tu-kiem":
            return tu_kiem()
        if a.startswith("--do-kho="):
            do_kho = a.split("=", 1)[1]
            if do_kho not in DO_KHO:
                print("--do-kho phải là thuong hoặc ac_mong", file=sys.stderr)
                return 2
        elif a == "--ho-tinh":
            ho_tinh = True
        elif a in ("-h", "--help"):
            print(__doc__)
            return 0
        elif a.startswith("--"):
            print("cờ lạ: %s (xem --help)" % a, file=sys.stderr)
            return 2
        else:
            anh.append(a)
    if not anh:
        print("Cần ít nhất một ảnh PNG (xem --help). KHÔNG ĐÁNH GIÁ.", file=sys.stderr)
        return 2
    return chay(anh, do_kho, ho_tinh)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
