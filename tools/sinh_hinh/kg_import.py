#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đặt tham số nhập cho texture HD: mipmap (06 §0.3: lọc Linear + mipmap; view thu ×0,25 nên KHÔNG có mipmap thì răng cưa/nhấp nháy)
và NÉN VRAM (HUONG §11; review 19/10 mục 8: tờ của D ~39 MB RGBA + mip, Pixel 3 khựng 120–216 ms lần Hóa Rồng đầu).

1. `mipmaps/generate=true` cho mọi tờ HD (mục khung_hinh.json có `ti_le`) — D và D2.
2. `compress/mode=2` (VRAM) + `compress/high_quality=true` (BPTC trên máy tính, ASTC 4×4 trên điện thoại; project.godot đã bật
   `import_etc2_astc`) cho tờ HD trong NEN_VRAM_THU_MUC (thư mục của luồng D), TRỪ `dan/` (đạn: view cắt từng khung thành ImageTexture
   — nén không lợi gì, còn làm lệch màu lõi đạn dành riêng). 8 bit/px thay vì 32 → bộ nhớ texture ÷ 4. Đọc pixel lúc chạy: view đã
   `decompress()` (bullet_view, world_view, test_giao_dien_m1). D2 muốn nén tờ của mình: thêm thư mục vào NEN_VRAM_THU_MUC.
File `.import` do Godot tạo khi nhập lần đầu → quy trình:
    GODOT --headless --path . --import          # nhập ảnh mới (tạo .import)
    python3 tools/sinh_hinh/kg_import.py            # bật mipmap (in số file đã sửa)
    GODOT --headless --path . --import          # nhập lại với mipmap
3. Nền phòng nướng sẵn `nen_phong/<map_id>/nen.png` (D2, không có mục khung_hinh.json): `compress/mode=1` (WebP lossy,
   `compress/lossy_quality=0.9`). Lossless cũ ~3,2 MB/tấm, 12 tấm = 40% APK (94,6 MB > 80 MB của 07 §10, Pixel 3 lượt 2) → ~1,3 MB/tấm
   kể cả mip; APK debug 67,7 → ~70 MB, release ~68 MB. So 100% / 33% / 300%: không thấy vệt khối ở mực phẳng hay vân giấy.
   CÁI GIÁ (chờ trưởng nhóm / 06 §2 chốt): WebP lossy lấy mẫu sắc độ 4:2:0 → vài trăm–4.700 px lẻ (≤ 0,15%) ở mép nước xám-lam / mực
   cách lõi đạn A chỉ ΔE00 13,9 (luật 1 của kiem_mau đòi ≥ 20; q 1,0 vẫn 13,9). kiem_mau quét PNG gốc nên vẫn ĐẠT; luật 2 (tách nền
   bằng vành mực / quầng) trên bản đã giải vẫn ≥ 33. Pha song tuyến ½ px của bản lossless cũng đã xuống 14,8 (trieu.png).
   Lớp nhỏ (`dao_cu`, `truoc`, `trieu`, `trieu_bot`) GIỮ lossless: `dao_cu` phải trùng từng pixel với nền, `trieu` sát lõi A nhất (20,5).
   Bộ nhớ lúc chạy không đổi (giải về RGBA như lossless).
4. M2 (tồn M1: Pixel 3 PSS 432 MB > 250, Graphics 257 MB): `nen.png` NÉN VRAM (`compress/mode=2`, `high_quality=false` → ETC2 RGB
   4 bit/px trên điện thoại / S3TC DXT1 trên máy tính): 12,1 MB RGBA → 1,5 MB mỗi tấm trong bộ nhớ (WebP lossy giải về RGBA nên
   KHÔNG bớt bộ nhớ). APK +0,6 MB mỗi phòng (ETC2 lưu thô 1,52 MB so với WebP 0,92). `dao_cu` (tờ mảnh 2048 × 284–600, RGBA 2,3–5 MB)
   cũng ETC2 RGBA 8 bit/px (÷ 4 RAM, APK +0,27 MB/phòng; cùng kiểu nén khối với nền nên mép mảnh khớp; world_view `decompress()` trước
   khi đọc alpha). `truoc`, `trieu`, `trieu_bot` GIỮ lossless: ETC2 cả ba thì APK thêm ≈ 0,8 MB/phòng (24 sơ đồ ≈ +19 MB, 07 §10 APK
   ≤ 80 MB) mà chỉ bớt ≈ 1–3 MB RAM; `trieu` sát lõi đạn A nhất (20,5). kiem_mau quét PNG gốc.
   Thư mục `tranh/`, `thu_tich/` (HD, D2) cũng nén VRAM chất lượng cao như `ui/`.
5. Review chéo M2: ETC2 của nền kéo lõi đạn A từ ΔE00 26,6 (PNG) xuống 14,8 trên BẢN ĐÃ GIẢI (1.270–14.975 px < 20 mỗi tấm) — kiem_mau quét
   PNG gốc nên không thấy. Nay nen.png / dao_cu.png CHỌN KIỂU NÉN THEO BẢN ĐÃ GIẢI (`chon_kieu_nen`): thử ETC2 (4 bit/px RGB, 8 RGBA) →
   nếu trượt thì ASTC 4×4 (`high_quality=true`, 8 bit/px) → nếu vẫn trượt thì LOSSLESS (32 bit/px). "Trượt" = `kiem_mau.kiem_tep` (luật 1 lõi
   A/B cả sau Ác Mộng + luật 2 tách nền, ngưỡng 20, ΔE00 thuần) có ≥ 1 điểm ảnh dưới ngưỡng. Thử nén bằng Godot headless
   (`giai_vram.gd thu`, cùng etcpak / astcenc với trình nhập); kết quả nhớ theo md5 PNG + md5 luật (kiem_mau.py, kg_mau.py, giai_vram.gd: `_khoa_luat`) trong tools/out/vram_nen.json. Không có Godot (CI)
   → GIỮ nguyên kiểu nén trong .import. tests/test_hinh_kg.gd::test_nen_phong_vram_giai giải .ctex đã nhập và kiểm lại.
6. Story 007 (07 §10 APK ≤ 80 MB; APK debug 270 MB, 230 MB là texture lưu THÔ — .ctex không được zip nén trong APK): tờ HD nén VRAM chuyển
   sang **Basis Universal UASTC** (`compress/mode=4`, `uastc_level` / `rdo_quality_loss` = BASIS_*). Trên điện thoại Godot chuyển mã
   UASTC → ASTC 4×4 lúc nạp: CÙNG bộ nhớ GPU như ASTC (8 bit/px), nhưng tệp nhỏ hơn 3–10 lần (khối RDO + zstd; vùng trong suốt gần
   như 0 byte). Chất lượng (PSNR premultiplied so với PNG gốc): moc_tinh 44,3 dB, chon_chuong 44,0, dao_cu c1_07 41,4 — trên 40 dB là
   mắt không thấy. Nền phòng (mục 5) có thêm kiểu "basis" trong bộ chọn theo bản đã giải: dao_cu thử basis → ETC2 → ASTC → lossless,
   nen.png thử ETC2 (4 bit/px, nhỏ nhất) → basis → ASTC → lossless. Thử basis phải qua trình nhập thật (Image.compress không có
   Basis): `_thu_basis` dựng project tạm, `--import`, giải .ctex bằng giai_vram.gd (mode 4: CompressedTexture2D → BC7 trên Mac — UASTC
   → BC7 / ASTC đều là chuyển mã gần như không mất của cùng khối).
7. Story 007 vòng 2 (chủ dự án 30/10: app ≤ 150 MB; APK release 185 MB, nen.png ~100 MB): nen.png nhập bằng trình nhập riêng `llq.astc8`
   (addons/llq_astc8/: ASTC 8×8 = 2 bit/px, 0,76 MB mỗi tấm trong APK và GPU) + VÁ KHỐI giữ luật màu đạn trên bản đã giải — do
   `kgd_astc8.py` tính và ghi .import (importer="llq.astc8", params va / md5). Bước này (mục 5–6) BỎ QUA mọi .import đã là llq.astc8.
   Tấm mà kgd_astc8 không làm đạt thì vẫn qua bộ chọn ETC2 / basis / ASTC / lossless như cũ.
Mã thoát 0; in "cần nhập lại" nếu có file vừa sửa. Dùng chung cho D2 (tờ HD nào có `ti_le` trong khung_hinh.json đều được bật).
Đề nghị luồng A: đặt mặc định nhập texture trong project.godot (`importer_defaults/texture` › mipmaps/generate=true) thì không cần bước này.
"""
from __future__ import annotations

import json
import os
import re
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DIR)

import chung  # noqa: E402


def danh_sach_hd() -> list[str]:
    if not os.path.exists(chung.FILE_KHUNG):
        return []
    with open(chung.FILE_KHUNG, encoding="utf-8") as f:
        k = json.load(f)
    return sorted(rel for rel, e in k.items() if isinstance(e, dict) and "ti_le" in e)


# Pixel 3 lượt 2 (PSS 403–500 MB, Graphics 286 > 250): thêm `ui/` (thẻ, bánh xe Ngũ hành, HUD ~17 MB RGBA) và `vat_the/` (cửa, vò, lưới)
# — không view nào đọc pixel của hai thư mục này (get_image chỉ ở dan/ và nen_phong/*/dao_cu).
NEN_VRAM_THU_MUC = ("nhan_vat", "quai", "trum", "fx", "ho_ve", "vat_pham", "ui", "vat_the", "tranh", "thu_tich")


def can_nen(rel: str) -> bool:
    return rel.split("/", 1)[0] in NEN_VRAM_THU_MUC


# Mục 6 (story 007): Basis Universal UASTC. uastc_level 2 = mặc định của basisu; RDO 1,0 = mất rất ít (đo: −0,3 dB) mà tệp nhỏ thêm ~10%.
BASIS_UASTC_LEVEL = "2"
BASIS_RDO = "1.0"


def dat_basis(s: str) -> str:
    """Tham số .import → Basis Universal UASTC (mục 6)."""
    s = re.sub(r"compress/mode=\d+", "compress/mode=4", s)
    s = re.sub(r"compress/uastc_level=\d+", "compress/uastc_level=" + BASIS_UASTC_LEVEL, s)
    return re.sub(r"compress/rdo_quality_loss=[\d.]+", "compress/rdo_quality_loss=" + BASIS_RDO, s)


def _xoa_md5(s: str) -> None:
    """Xoá .md5 của bản nhập cũ để `--import` nhập lại ngay (Godot không luôn nhận ra .import vừa đổi tham số)."""
    for m in re.finditer(r'path(?:\.\w+)?="res://(\.godot/imported/[^"]+?)(?:\.(?:s3tc|etc2|bptc|astc))?\.ctex"', s):
        p = os.path.join(os.path.dirname(chung.DIR_ASSETS), m.group(1) + ".md5")
        if os.path.exists(p):
            os.remove(p)


def bat_mipmap(rels: list[str]) -> tuple[int, list[str]]:
    sua, thieu = 0, []
    for rel in rels:
        if rel.startswith("ui/man/"):   # D2 tự đặt (kgd_man.nhap_man: tắt mipmap, tờ kín ETC2) — chạy kg_import.py riêng lẻ không được đè
            continue
        if rel.startswith(("tranh/", "thu_tich/")):
            # Story 005 (tồn): tranh truyện / trang Thư Tịch nhập như t1 (lossless, không mipmap — tests/test_tranh_hinh.gd) do kgd_tranh tự
            # đặt; bước này từng ghi đè thành mipmap + nén VRAM mỗi lần tat_ca.py chạy (phải khôi phục từ git).
            continue
        p = os.path.join(chung.DIR_ASSETS, rel + ".import")
        if not os.path.exists(p):
            thieu.append(rel)
            continue
        s = open(p, encoding="utf-8").read()
        moi = s.replace("mipmaps/generate=false", "mipmaps/generate=true")
        if can_nen(rel):
            moi = dat_basis(moi)   # mục 6: trước là mode=2 + high_quality=true (ASTC 4×4 thô trong APK)
        if moi != s:
            open(p, "w", encoding="utf-8").write(moi)
            _xoa_md5(s)
            sua += 1
    return sua, thieu


NEN_PHONG_CHAT_LUONG = "0.9"


def danh_sach_nen_phong() -> list[str]:
    goc = os.path.join(chung.DIR_ASSETS, "nen_phong")
    if not os.path.isdir(goc):
        return []
    return sorted(f"nen_phong/{d}/{f}" for d in os.listdir(goc) if os.path.isdir(os.path.join(goc, d))
                  for f in os.listdir(os.path.join(goc, d)) if f.endswith(".png"))


def la_nen_lossy(rel: str) -> bool:
    return os.path.basename(rel) == "nen.png"


def la_lop_nen_vram(rel: str) -> bool:
    """Lớp nền phòng được cân nhắc nén VRAM (mục 4–5): nen.png, dao_cu.png."""
    return os.path.basename(rel) in ("nen.png", "dao_cu.png")


GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
FILE_CHON = os.path.join(chung.DIR_OUT, "vram_nen.json")
KIEU_THU = ("etc2", "astc")    # (cũ) thứ tự thử; hết thì lossless
# Mục 6: thứ tự thử theo cỡ tệp trong APK (nhỏ trước). nen.png kín: ETC2 RGB 1,5 MB < basis 1,8–2,0 < ASTC 3,0; dao_cu (alpha): basis 0,2–0,5
# < ETC2 RGBA 0,6–1,3 < ASTC.
KIEU_THU_LOP = {"nen.png": ("etc2", "basis", "astc"), "dao_cu.png": ("basis", "etc2", "astc")}
PHIEN_BAN_CHON = 3             # 2: thử nén có fix_alpha_edges (khớp trình nhập process/fix_alpha_border); 3: thêm kiểu "basis" (mục 6)


def _md5(p: str) -> str:
    import hashlib
    with open(p, "rb") as f:
        return hashlib.md5(f.read()).hexdigest()


def _khoa_luat() -> str:
    """md5 gộp của mã quyết định "đạt / trượt" (kiem_mau.py, kg_mau.py, giai_vram.gd) — một phần khoá cache vram_nen.json."""
    import hashlib
    h = hashlib.md5()
    for p in (os.path.join(chung.DIR_TOOLS, "kiem_mau.py"), os.path.join(DIR, "kg_mau.py"), os.path.join(DIR, "giai_vram.gd")):
        try:
            with open(p, "rb") as f:
                h.update(f.read())
        except OSError:
            h.update(b"-")
    return h.hexdigest()


def _thu_nen(rels: list[str], kieu: str, ra: str) -> dict[str, dict]:
    """Nén thử `rels` bằng Godot headless (giai_vram.gd thu) rồi kiem_mau.kiem_tep bản đã giải → {rel: kết quả}. Lỗi Godot → {}."""
    import subprocess
    sys.path.insert(0, chung.DIR_TOOLS)
    import kiem_mau
    ds = os.path.join(ra, f"ds_{kieu}.txt")
    with open(ds, "w", encoding="utf-8") as f:
        f.write("\n".join(os.path.join(chung.DIR_ASSETS, r) for r in rels))
    lenh = [GODOT, "--headless", "--path", os.path.dirname(chung.DIR_ASSETS), "-s", os.path.join(DIR, "giai_vram.gd"), "--", "thu", ra, kieu, "@" + ds]
    try:
        subprocess.run(lenh, check=False, capture_output=True, timeout=900)
    except (OSError, subprocess.TimeoutExpired) as e:
        print(f"  kg_import: không chạy được Godot để thử nén ({e}) — giữ kiểu nén cũ")
        return {}
    kq = {}
    for r in rels:
        p = os.path.join(ra, kieu, r)
        if os.path.exists(p):
            kq[r] = kiem_mau.kiem_tep(p, nen=True)
    return kq


def _thu_basis(rels: list[str], ra: str) -> dict[str, dict]:
    """Mục 6: nhập thử `rels` bằng Basis UASTC qua TRÌNH NHẬP THẬT trong project tạm (Image.compress không có Basis), giải .ctex bằng
    giai_vram.gd rồi kiem_mau.kiem_tep bản đã giải → {rel: kết quả}. Lỗi Godot → {}."""
    import shutil
    import subprocess
    sys.path.insert(0, chung.DIR_TOOLS)
    import kiem_mau
    goc_repo = os.path.dirname(chung.DIR_ASSETS)
    pj = os.path.join(ra, "pj_basis")
    os.makedirs(os.path.join(pj, "tools"), exist_ok=True)
    with open(os.path.join(goc_repo, "project.godot"), encoding="utf-8") as f:
        cfg = f.read()
    keep = [l for l in cfg.splitlines() if l.startswith(("config_version", "textures/vram_compression", "[rendering]", "renderer/"))]
    with open(os.path.join(pj, "project.godot"), "w", encoding="utf-8") as f:
        f.write("config_version=5\n[application]\nconfig/name=\"kg_import_basis\"\n[rendering]\n" +
                "\n".join(l for l in keep if not l.startswith(("config_version", "[rendering]"))) + "\n")
    shutil.copy(os.path.join(DIR, "giai_vram.gd"), os.path.join(pj, "tools", "giai_vram.gd"))
    for r in rels:
        src = os.path.join(chung.DIR_ASSETS, r)
        dst = os.path.join(pj, "assets", r)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy(src, dst)
        with open(src + ".import", encoding="utf-8") as f:
            imp = f.read()
        imp = "\n".join(l for l in imp.splitlines() if not l.startswith(("path", "dest_files", "uid=")))
        imp = dat_basis(imp).replace("mipmaps/generate=true", "mipmaps/generate=false")
        with open(dst + ".import", "w", encoding="utf-8") as f:
            f.write(imp + "\n")
    try:
        subprocess.run([GODOT, "--headless", "--path", pj, "--import"], check=False, capture_output=True, timeout=3600)
        subprocess.run([GODOT, "--headless", "--path", pj, "-s", "res://tools/giai_vram.gd", "--", "ctex", os.path.join(ra, "basis")]
                       + ["res://assets/" + r for r in rels], check=False, capture_output=True, timeout=1800)
    except (OSError, subprocess.TimeoutExpired) as e:
        print(f"  kg_import: không chạy được Godot để thử Basis ({e}) — bỏ kiểu basis")
        return {}
    kq = {}
    for r in rels:
        p = os.path.join(ra, "basis", r)
        if os.path.exists(p):
            kq[r] = kiem_mau.kiem_tep(p, nen=True)
    return kq


def chon_kieu_nen(rels: list[str]) -> dict[str, str]:
    """Mục 5–6: rel → "etc2" | "basis" | "astc" | "lossless" theo bản ĐÃ GIẢI (kiem_mau luật 1 + 2). Nhớ theo md5 PNG (tools/out/vram_nen.json).
    Rel không quyết được (không có Godot) thì không có trong kết quả."""
    import shutil
    import tempfile
    try:
        with open(FILE_CHON, encoding="utf-8") as f:
            nho = json.load(f)
    except (OSError, ValueError):
        nho = {}
    luat = _khoa_luat()
    if nho.get("_phien_ban") != PHIEN_BAN_CHON or nho.get("_luat") != luat:
        # đổi cách thử nén (vd. thêm fix_alpha_edges như trình nhập) HOẶC đổi luật kiểm (kiem_mau.py, màu đạn kg_mau.py, giai_vram.gd)
        # → thử lại hết (review chéo M2: kiem_mau đổi 05:01 mà cache chỉ nhớ md5 PNG → c1_03/dao_cu giữ ASTC đã trượt luật mới)
        nho = {}
    nho["_phien_ban"] = PHIEN_BAN_CHON
    nho["_luat"] = luat
    md5 = {r: _md5(os.path.join(chung.DIR_ASSETS, r)) for r in rels if os.path.exists(os.path.join(chung.DIR_ASSETS, r))}
    chon = {r: nho[r]["kieu"] for r in md5 if r in nho and nho[r].get("md5") == md5[r]}
    can = [r for r in md5 if r not in chon]
    if can and not os.path.exists(GODOT):
        print(f"  kg_import: không có Godot ({GODOT}; đặt biến GODOT) — {len(can)} lớp nền giữ kiểu nén cũ")
        can = []
    ra = tempfile.mkdtemp(prefix="kg_import_vram_")
    try:
        for buoc in range(3):
            if not can:
                break
            # mỗi bước: mỗi lớp thử kiểu thứ `buoc` của nó (KIEU_THU_LOP); gom theo kiểu để một lần Godot cho mỗi kiểu
            theo_kieu: dict[str, list[str]] = {}
            for r in can:
                ds_k = KIEU_THU_LOP.get(os.path.basename(r), KIEU_THU)
                if buoc < len(ds_k):
                    theo_kieu.setdefault(ds_k[buoc], []).append(r)
            kq = {}
            for kieu, ds in theo_kieu.items():
                kq_k = _thu_basis(ds, ra) if kieu == "basis" else _thu_nen(ds, kieu, ra)
                kq.update({r: (kieu, v) for r, v in kq_k.items()})
            if not kq:
                can = []
                break
            for r, (kieu, v) in kq.items():
                if v.get("dat"):
                    chon[r] = kieu
                if nho.get(r, {}).get("md5") != md5[r]:
                    nho[r] = {}
                nho[r].update({"md5": md5[r], "kieu": chon.get(r, "lossless"), kieu: {k: v.get(k) for k in ("px_truot", "a", "b", "a_am", "tach")}})
            can = [r for r in can if r not in chon]
        for r in can:
            chon[r] = "lossless"
    finally:
        shutil.rmtree(ra, ignore_errors=True)
    for r in md5:
        if r in chon:
            nho.setdefault(r, {})
            nho[r].update({"md5": md5[r], "kieu": chon[r]})
    os.makedirs(os.path.dirname(FILE_CHON), exist_ok=True)
    with open(FILE_CHON, "w", encoding="utf-8") as f:
        json.dump(nho, f, ensure_ascii=False, indent=1, sort_keys=True)
    return chon


def _la_astc8(rel: str) -> bool:
    p = os.path.join(chung.DIR_ASSETS, rel + ".import")
    return os.path.exists(p) and 'importer="llq.astc8"' in open(p, encoding="utf-8").read()


def nen_lossy(rels: list[str]) -> tuple[int, list[str]]:
    """Nền phòng: `nen.png` + `dao_cu.png` nén theo kiểu `chon_kieu_nen` (mục 5–6: ETC2 / basis / ASTC / lossless, theo bản đã giải), lớp khác
    lossless — tên hàm giữ cho nơi gọi cũ. TẮT mipmap mọi lớp."""
    sua, thieu = 0, []
    chon = chon_kieu_nen([r for r in rels if la_lop_nen_vram(r) and not _la_astc8(r)])
    for rel in rels:
        p = os.path.join(chung.DIR_ASSETS, rel + ".import")
        if not os.path.exists(p):
            thieu.append(rel)
            continue
        s = open(p, encoding="utf-8").read()
        if 'importer="llq.astc8"' in s:
            continue              # mục 7: ASTC 8×8 + vá khối (kgd_astc8.py) — không ghi đè
        if la_lop_nen_vram(rel):
            kieu = chon.get(rel)
            if kieu is None:          # không quyết được (không có Godot): giữ kiểu nén cũ
                moi = s
            elif kieu == "lossless":
                moi = re.sub(r"compress/mode=\d+", "compress/mode=0", s)
            elif kieu == "basis":
                moi = dat_basis(s)
            else:
                moi = re.sub(r"compress/mode=\d+", "compress/mode=2", s)
                hq = "true" if kieu == "astc" else "false"
                moi = re.sub(r"compress/high_quality=\w+", "compress/high_quality=" + hq, moi)
        else:
            moi = re.sub(r"compress/mode=\d+", "compress/mode=0", s)
        # D lượt 2 (PSS Pixel 3 > 250 MB): nền phòng đứng yên, vẽ 1 : 1 trên máy 1080 (ti_le 0,25 × 4) → mipmap chỉ tốn +33% VRAM
        moi = moi.replace("mipmaps/generate=true", "mipmaps/generate=false")
        if moi != s:
            open(p, "w", encoding="utf-8").write(moi)
            _xoa_md5(s)
            sua += 1
    return sua, thieu


def main() -> int:
    sua, thieu = bat_mipmap(danh_sach_hd())
    sua_n, thieu_n = nen_lossy(danh_sach_nen_phong())
    sua += sua_n
    thieu += thieu_n
    print(f"kg_import: sửa tham số nhập (mipmap / Basis UASTC / nền phòng ETC2·basis·ASTC·lossless theo bản đã giải) {sua} file" + (" — cần nhập lại (GODOT --headless --path . --import)" if sua else ""))
    if thieu:
        print("  chưa có .import (chạy --import trước):", ", ".join(thieu))
    return 0


if __name__ == "__main__":
    sys.exit(main())
