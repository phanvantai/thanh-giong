#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Nền phòng ASTC 8×8 + VÁ KHỐI giữ luật màu đạn (story 007 vòng 2; docs/07 §10 app ≤ 150 MB — chủ dự án 30/10).

Vì sao: nen.png (45 phòng × 1216 × 2496) là ~100 MB của APK 185 MB (ETC2 1,5 MB / basis ~2 MB / ASTC 4×4 3 MB mỗi tấm). ASTC 8×8 = 2 bit/px
= 0,76 MB mỗi tấm trong APK VÀ trong bộ nhớ GPU. Trình nhập của Godot chỉ có ASTC 4×4 → trình nhập riêng `llq.astc8`
(addons/llq_astc8/). Đo 30/10 bằng bản đã giải: chương 2 đạt luật màu đạn nguyên vẹn; chương 1 / 3 / phòng chung trượt 3–3.196 px mỗi tấm
(khối 8 × 8 nội suy giữa son / giấy ra hồng gần lõi A, giữa lục / sáng ra gần lõi B). Dịch bảng màu kiểu kgd_vram (vòng 1) không hội tụ
với khối 8 × 8 (thử c1_01: dịch 83 màu tới 46,6 ΔE76 vẫn trượt) → VÁ TỪNG KHỐI:

1. Nén ASTC 8×8 cả tấm (giai_vram.gd astc8 — cùng hàm với trình nhập), giải, tìm điểm ảnh trượt luật kiem_mau (luật 1 lõi A/B thường + Ác
   Mộng theo chương của phòng, luật 2 tách nền; kgd_vram.truot_px) → các khối 8 × 8 chứa chúng.
2. Mỗi khối trượt dựng vài BIẾN THỂ của khối gốc (PNG): giữ 4 / 3 / 2 màu nhiều nhất (màu còn lại về màu giữ gần nhất trong Lab), bỏ từng
   màu có ở chỗ trượt (về màu gần nhất còn lại trong khối), một màu (màu nhiều nhất). Mọi biến thể dùng MÀU CỦA BẢNG gốc (đã qua luật màu).
3. Xếp mọi biến thể thành một ảnh thử (mỗi biến thể một khối 8 × 8), nén ASTC 8×8 một lần, giải. Khối ASTC nén độc lập → khối của biến thể
   trong ảnh thử = khối nó sẽ là trong tấm. Chọn biến thể ĐẠT luật có sai khác nhỏ nhất (ΔE76 trung bình so với khối gốc). Một màu luôn đạt
   (khối hằng → void-extent, giải đúng màu bảng).
4. Ghi `.import`: importer="llq.astc8", [params] va = base64(u32 chỉ số khối + 16 byte khối) mỗi khối vá, md5 = md5 PNG. Ghép vá vào bản nén,
   giải (giai_vram.gd giai_bin) rồi kiem_mau.kiem_tep lần cuối — trượt thì KHÔNG ghi (giữ kiểu nén cũ).
Kết quả nhớ theo md5 PNG + md5 luật trong tools/out/astc8_nen.json (bỏ qua tấm đã tính). Không có Godot → không làm gì.

    python3 tools/sinh_hinh/kgd_astc8.py                 # mọi nen_phong/*/nen.png
    python3 tools/sinh_hinh/kgd_astc8.py c1_01 c3_03     # vài phòng
    python3 tools/sinh_hinh/kgd_astc8.py --thu c1_01     # chỉ in, không ghi .import
Sau đó: GODOT --headless --path . --import (nhập lại tấm đã đổi). kg_import.py không ghi đè .import có importer="llq.astc8".
"""
from __future__ import annotations

import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)
sys.path.insert(0, os.path.dirname(DIR))

import chung  # noqa: E402
import kgd_vram as KV  # noqa: E402
import kiem_mau as KM  # noqa: E402

GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
GOC = os.path.dirname(chung.DIR_ASSETS)
K = 8                     # cạnh khối
TILE_COT = 64             # ảnh thử: 64 khối mỗi hàng
FILE_NHO = os.path.join(chung.DIR_OUT, "astc8_nen.json")
PHIEN_BAN = 1


def _md5(p: str) -> str:
    with open(p, "rb") as f:
        return hashlib.md5(f.read()).hexdigest()


def _khoa_luat() -> str:
    h = hashlib.md5()
    for p in (os.path.join(chung.DIR_TOOLS, "kiem_mau.py"), os.path.join(DIR, "kg_mau.py"), os.path.join(DIR, "kgd_vram.py"),
              os.path.join(GOC, "addons", "llq_astc8", "astc8.gd"), os.path.abspath(__file__)):
        with open(p, "rb") as f:
            h.update(f.read())
    return h.hexdigest()


def _godot(args: list[str], timeout: int = 1800) -> None:
    subprocess.run([GODOT, "--headless", "--path", GOC, "-s", os.path.join(DIR, "giai_vram.gd"), "--"] + args,
                   check=False, capture_output=True, timeout=timeout)


def _dat_ac_mong(rel: str) -> None:
    ch = KM.chuong_cua_tep(rel)
    KV.BO_AC_MONG = [KM.ac_mong_theo_chuong().get(ch, (KM.AC_MONG_GIAM_BAO_HOA, KM.AC_MONG_NHAN))] if ch is not None else KM._bo_ac_mong()


def _truot(rgba: np.ndarray) -> np.ndarray:
    """(H, W, 4) → mặt nạ điểm trượt luật màu đạn (chỉ điểm alpha ≥ 128, như kiem_tep)."""
    m = KV.truot_px(np.ascontiguousarray(rgba[..., :3]))
    return m & (rgba[..., 3] >= 128)


def _lab(rgb: np.ndarray) -> np.ndarray:
    return KM.srgb_lab(rgb.reshape(-1, 3).astype(np.float64)).reshape(rgb.shape[:-1] + (3,))


def bien_the(S: np.ndarray, bad_cols: set) -> list[np.ndarray]:
    """Biến thể của khối gốc S (8, 8, 4) uint8 — chỉ dùng màu có trong S."""
    px = S.reshape(-1, 4)
    key = (px[:, 0].astype(np.int64) << 24) | (px[:, 1].astype(np.int64) << 16) | (px[:, 2].astype(np.int64) << 8) | px[:, 3]
    mau, idx, dem = np.unique(key, return_inverse=True, return_counts=True)
    mau_px = np.stack([(mau >> 24) & 255, (mau >> 16) & 255, (mau >> 8) & 255, mau & 255], axis=-1).astype(np.uint8)
    lab = KM.srgb_lab(mau_px[:, :3].astype(np.float64)) + 0.0
    # alpha khác nhau thì xa nhau (không gộp điểm trong suốt với điểm đặc)
    lab = np.concatenate([lab, (mau_px[:, 3:4].astype(np.float64)) * 0.5], axis=1)
    thu_tu = np.argsort(-dem, kind="stable")
    out = []

    def giu(ds: np.ndarray) -> np.ndarray:
        d = np.linalg.norm(lab[:, None, :] - lab[None, ds, :], axis=2)
        ve = ds[np.argmin(d, axis=1)]
        return mau_px[ve[idx]].reshape(S.shape)

    for k in (4, 3, 2):
        if len(mau) > k:
            out.append(giu(thu_tu[:k]))
    for c in sorted(bad_cols):
        if c in mau and len(mau) > 1:
            j = int(np.nonzero(mau == c)[0][0])
            out.append(giu(np.array([i for i in range(len(mau)) if i != j])))
    out.append(giu(thu_tu[:1]))
    return out


def tinh(rels: list[str], ra: str) -> dict[str, dict]:
    """Tính vá cho `rels` (tương đối assets/) → {rel: {dat, va, md5, so_khoi_va, px_truot_truoc, sai_tb, kq}}."""
    abs_ = [os.path.join(chung.DIR_ASSETS, r) for r in rels]
    ds = os.path.join(ra, "ds.txt")
    with open(ds, "w", encoding="utf-8") as f:
        f.write("\n".join(abs_))
    _godot(["astc8", os.path.join(ra, "goc"), "@" + ds])
    tt: dict[str, dict] = {}
    thu_ds = []
    for r in rels:
        dec_p = os.path.join(ra, "goc", r)
        if not os.path.exists(dec_p):
            tt[r] = {"dat": False, "loi": "Godot nén ASTC 8×8 lỗi"}
            continue
        _dat_ac_mong(r)
        src = np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, r)).convert("RGBA"))
        dec = np.asarray(Image.open(dec_p).convert("RGBA"))
        m = _truot(dec)
        h, w = src.shape[:2]
        bx = (w + K - 1) // K
        ys, xs = np.nonzero(m)
        khoi = sorted(set(zip((ys // K).tolist(), (xs // K).tolist())))
        info = {"px_truot_truoc": int(m.sum()), "khoi": khoi, "bx": bx, "w": w, "h": h, "bien": []}
        tiles = []
        for (by, bxi) in khoi:
            S = src[by * K:(by + 1) * K, bxi * K:(bxi + 1) * K]
            if S.shape[:2] != (K, K):    # khối lẻ ở mép (nền phòng chia hết cho 8 — phòng hờ): đệm chép mép
                S = np.pad(S, ((0, K - S.shape[0]), (0, K - S.shape[1]), (0, 0)), mode="edge")
            mb = m[by * K:(by + 1) * K, bxi * K:(bxi + 1) * K]
            sb = src[by * K:(by + 1) * K, bxi * K:(bxi + 1) * K][mb]
            bad = {int(p[0]) << 24 | int(p[1]) << 16 | int(p[2]) << 8 | int(p[3]) for p in sb}
            bt = bien_the(S, bad)
            info["bien"].append((len(tiles), len(bt)))
            tiles.extend(bt)
        info["tiles"] = tiles
        tt[r] = info
        if tiles:
            n = len(tiles)
            hang = (n + TILE_COT - 1) // TILE_COT
            anh = np.zeros((hang * K, TILE_COT * K, 4), np.uint8)
            anh[..., 3] = 255
            for i, t in enumerate(tiles):
                y0, x0 = (i // TILE_COT) * K, (i % TILE_COT) * K
                anh[y0:y0 + K, x0:x0 + K] = t
            co_alpha = bool((src[..., 3] < 255).any())
            p = os.path.join(ra, "thu", r.replace("/", "__"))   # tên riêng mỗi tấm (giai_vram ghi theo tên tệp khi ngoài assets/)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            Image.fromarray(anh if co_alpha else anh[..., :3], "RGBA" if co_alpha else "RGB").save(p)
            thu_ds.append(p)
    if thu_ds:
        with open(ds, "w", encoding="utf-8") as f:
            f.write("\n".join(thu_ds))
        _godot(["astc8", os.path.join(ra, "thu_kq"), "@" + ds])
    # chọn biến thể, ghép vá
    ghep = []
    for r in rels:
        info = tt[r]
        if "loi" in info:
            continue
        _dat_ac_mong(r)
        src = np.asarray(Image.open(os.path.join(chung.DIR_ASSETS, r)).convert("RGBA"))
        goc_bin = bytearray(open(os.path.join(ra, "goc", r + ".bin"), "rb").read())
        va = bytearray()
        sai = []
        if info["khoi"]:
            pth = os.path.join(ra, "thu_kq", r.replace("/", "__"))
            tdec = np.asarray(Image.open(pth).convert("RGBA"))
            tbin = open(pth + ".bin", "rb").read()
            tm = _truot(tdec)
            for (by, bxi), (i0, n) in zip(info["khoi"], info["bien"]):
                S = src[by * K:(by + 1) * K, bxi * K:(bxi + 1) * K]
                lab_s = _lab(S[..., :3])
                best, best_e = None, None
                for i in range(i0, i0 + n):
                    y0, x0 = (i // TILE_COT) * K, (i % TILE_COT) * K
                    if tm[y0:y0 + K, x0:x0 + K].any():
                        continue
                    d = tdec[y0:y0 + K, x0:x0 + K]
                    e = float(np.mean(np.linalg.norm(_lab(d[..., :3]) - lab_s, axis=-1)))
                    if best is None or e < best_e:
                        best, best_e = i, e
                if best is None:
                    continue    # không biến thể nào đạt (không xảy ra: một màu luôn đạt) — kiểm cuối sẽ trượt
                kb = by * info["bx"] + bxi
                blk = tbin[best * 16:(best + 1) * 16]
                va += kb.to_bytes(4, "little") + blk
                goc_bin[kb * 16:(kb + 1) * 16] = blk
                sai.append(best_e)
        info["va"] = base64.b64encode(bytes(va)).decode("ascii")
        info["so_khoi_va"] = len(va) // 20
        info["sai_tb"] = round(float(np.mean(sai)), 2) if sai else 0.0
        info["sai_max"] = round(float(np.max(sai)), 2) if sai else 0.0
        p = os.path.join(ra, "cuoi", r + ".bin")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "wb") as f:
            f.write(goc_bin)
        ghep.append(p)
    # kiểm cuối trên bản đã vá + giải
    by_size: dict[str, list[str]] = {}
    for r in rels:
        if "va" in tt[r]:
            by_size.setdefault("%dx%d" % (tt[r]["w"], tt[r]["h"]), []).append(os.path.join(ra, "cuoi", r + ".bin"))
    for wh, ps in by_size.items():
        _godot(["giai_bin", wh] + ps)
    for r in rels:
        info = tt[r]
        if "va" not in info:
            continue
        p = os.path.join(ra, "cuoi", r + ".png")
        kq = KM.kiem_tep(p, nen=True) if os.path.exists(p) else {"dat": False, "loi": "không giải được bản vá"}
        info["kq"] = {k: kq.get(k) for k in ("dat", "px_truot", "a", "b", "a_am", "b_am", "tach")}
        info["dat"] = bool(kq.get("dat"))
        info["md5"] = _md5(os.path.join(chung.DIR_ASSETS, r))
        for k in ("tiles", "bien", "khoi"):
            info.pop(k, None)
    return tt


def ghi_import(rel: str, va: str, md5: str) -> None:
    """Đặt `.import` của `rel` sang trình nhập llq.astc8 (giữ uid; Godot ghi lại path / dest_files khi nhập). Xoá .md5 cũ để --import nhập lại."""
    p = os.path.join(chung.DIR_ASSETS, rel + ".import")
    cu = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    m = re.search(r'uid="([^"]+)"', cu)
    for mm in re.finditer(r'"res://(\.godot/imported/[^"]+?)\.ctex"', cu):
        md = os.path.join(GOC, re.sub(r"\.(s3tc|etc2|bptc|astc)$", "", mm.group(1)) + ".md5")
        if os.path.exists(md):
            os.remove(md)
    s = "[remap]\n\nimporter=\"llq.astc8\"\ntype=\"CompressedTexture2D\"\n" + (f"uid=\"{m.group(1)}\"\n" if m else "") + \
        f"\n[deps]\n\nsource_file=\"res://assets/{rel}\"\n\n[params]\n\nva=\"{va}\"\nmd5=\"{md5}\"\n"
    with open(p, "w", encoding="utf-8") as f:
        f.write(s)


def main(argv: list[str]) -> int:
    if not os.path.exists(GODOT):
        print(f"kgd_astc8: không có Godot ({GODOT}) — bỏ qua")
        return 0
    ids = [a for a in argv if not a.startswith("--")]
    goc = os.path.join(chung.DIR_ASSETS, "nen_phong")
    if not ids:
        ids = sorted(d for d in os.listdir(goc) if os.path.exists(os.path.join(goc, d, "nen.png")))
    rels = [f"nen_phong/{i}/nen.png" for i in ids]
    try:
        nho = json.load(open(FILE_NHO, encoding="utf-8"))
    except (OSError, ValueError):
        nho = {}
    luat = _khoa_luat()
    if nho.get("_luat") != luat or nho.get("_phien_ban") != PHIEN_BAN:
        nho = {"_luat": luat, "_phien_ban": PHIEN_BAN}
    can = [r for r in rels if nho.get(r, {}).get("md5") != _md5(os.path.join(chung.DIR_ASSETS, r))]
    ra = tempfile.mkdtemp(prefix="kgd_astc8_")
    try:
        for i in range(0, len(can), 8):     # mỗi lượt 8 tấm (bộ nhớ Godot / numpy)
            kq = tinh(can[i:i + 8], ra)
            for r, v in kq.items():
                nho[r] = v
                print(r, {k: v.get(k) for k in ("dat", "px_truot_truoc", "so_khoi_va", "sai_tb", "sai_max", "loi")}, flush=True)
    finally:
        shutil.rmtree(ra, ignore_errors=True)
    os.makedirs(os.path.dirname(FILE_NHO), exist_ok=True)
    with open(FILE_NHO, "w", encoding="utf-8") as f:
        json.dump(nho, f, ensure_ascii=False, indent=1, sort_keys=True)
    if "--thu" in argv:
        return 0
    doi = 0
    for r in rels:
        v = nho.get(r, {})
        if v.get("dat") and v.get("md5") == _md5(os.path.join(chung.DIR_ASSETS, r)):
            p = os.path.join(chung.DIR_ASSETS, r + ".import")
            cu = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
            if f'va="{v["va"]}"' not in cu or 'importer="llq.astc8"' not in cu:
                ghi_import(r, v["va"], v["md5"])
                doi += 1
    print(f"kgd_astc8: {sum(1 for r in rels if nho.get(r, {}).get('dat'))}/{len(rels)} tấm ASTC 8×8 đạt; ghi {doi} .import"
          + (" — cần nhập lại (GODOT --headless --path . --import)" if doi else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
