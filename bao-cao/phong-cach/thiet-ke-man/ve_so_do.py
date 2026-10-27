#!/usr/bin/env python3
"""Vẽ ảnh sơ đồ 8 phòng mẫu chương 1: trái = sơ đồ kỹ thuật (ký hiệu, điểm hiện, đường bắn lúc vào phòng),
phải = phác thảo không khí (sinh bằng code, supersampling 4×) để thấy phòng có cá tính thế nào. Cuối ảnh: chú giải, vì sao vui, kết quả kiểm.

Chạy: python3 ve_so_do.py   (ra c1_m*.png + c1_tong_hop.png cạnh file này)
Phác thảo KHÔNG phải asset game: nó minh họa quy tắc mỹ thuật màn ở THIET_KE_MAN.md §6, họa sĩ-code làm tile thật sau.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

import kiem_phong as K
from phong_mau import ROOMS

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_DIR = os.path.join(HERE, "../../../assets/phong")
F_B = os.path.join(FONT_DIR, "BeVietnamPro-Bold.ttf")
F_R = os.path.join(FONT_DIR, "BeVietnamPro-Regular.ttf")

C = 24              # px mỗi ô ở ảnh ra
SS = 4              # supersampling phác thảo
W, H = 16, 26

PAL = dict(
    giay="#EFE6CF", than="#1E1A16", son="#B23A2A", hoe="#E0A93A", cham="#3F6E6A",
    dong_toi="#4A3524", dong_xin="#8C6A3F", dong_sang="#C9A25A", dong_bong="#F0D58C", gi_dong="#4E8C7E",
    nga="#F7F3EA", xam_sang="#A9A39A", xam_toi="#5B5650",
    bien_sau="#12395B", bien="#1F6F8B", ngoc="#3FB5A8", bot="#CDEFE7", cat="#E3C98F", san_ho="#D97A63",
    tim_than="#3A2A5C",
)


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def font(path, size):
    return ImageFont.truetype(path, size)


# ---------------------------------------------------------------- sơ đồ kỹ thuật
def draw_schematic(room, checks):
    rows = room["luoi"]
    g = K.tiles(rows)
    S = 3
    cs = C * S
    im = Image.new("RGBA", (W * cs, H * cs), rgb("#F3EBD6"))
    d = ImageDraw.Draw(im, "RGBA")
    for y in range(H):
        for x in range(W):
            ch = rows[y][x]
            t = g[y][x]
            x0, y0 = x * cs, y * cs
            box = (x0, y0, x0 + cs, y0 + cs)
            cx, cy = x0 + cs / 2, y0 + cs / 2
            if t == "#":
                d.rectangle(box, fill=rgb(PAL["xam_toi"]))
            elif t == "~":
                d.rectangle(box, fill=rgb(PAL["bien"]))
                for k in range(2):
                    yy = y0 + cs * (0.35 + 0.35 * k)
                    d.arc((x0 + cs * 0.1, yy - cs * 0.12, x0 + cs * 0.5, yy + cs * 0.12), 180, 360, fill=rgb(PAL["bot"], 150), width=S * 2)
                    d.arc((x0 + cs * 0.5, yy - cs * 0.12, x0 + cs * 0.9, yy + cs * 0.12), 180, 360, fill=rgb(PAL["bot"], 150), width=S * 2)
            elif ch == "t":
                d.rectangle(box, fill=rgb("#DCEBE0"))
                for k in range(-1, 3):
                    d.line((x0 + k * cs / 2, y0 + cs, x0 + k * cs / 2 + cs / 2, y0), fill=rgb(PAL["ngoc"], 200), width=S * 2)
            elif ch == ",":
                d.rectangle(box, fill=rgb("#BFE3DA"))
            elif t == "D" or ch == "D":
                d.rectangle(box, fill=rgb(PAL["dong_sang"]))
            if t in ".^ntxoz|," or ch in "PsbD":
                pass
            if ch == "^":
                pts = []
                for k in range(16):
                    r = cs * (0.38 if k % 2 == 0 else 0.14)
                    a = k * math.pi / 8
                    pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
                d.polygon(pts, fill=rgb(PAL["tim_than"]))
            elif ch == "|":
                d.ellipse((cx - cs * 0.22, cy - cs * 0.22, cx + cs * 0.22, cy + cs * 0.22), fill=rgb(PAL["dong_xin"]), outline=rgb(PAL["than"]), width=S * 2)
            elif ch == "o":
                d.ellipse((cx - cs * 0.38, cy - cs * 0.38, cx + cs * 0.38, cy + cs * 0.38), fill=rgb(PAL["dong_xin"]), outline=rgb(PAL["than"]), width=S * 2)
            elif ch == "x":
                d.ellipse((cx - cs * 0.38, cy - cs * 0.38, cx + cs * 0.38, cy + cs * 0.38), fill=rgb(PAL["than"]), outline=rgb(PAL["son"]), width=S * 4)
                d.text((cx, cy), "!", font=font(F_B, cs // 2), fill=rgb(PAL["hoe"]), anchor="mm")
            elif ch == "z":
                d.pieslice((cx - cs * 0.42, cy - cs * 0.3, cx + cs * 0.42, cy + cs * 0.5), 180, 360, fill=rgb(PAL["bot"]), outline=rgb(PAL["cham"]), width=S * 2)
            elif ch == "n":
                for k in range(0, 4):
                    o = cs * k / 3
                    d.line((x0 + o, y0, x0, y0 + o), fill=rgb(PAL["than"], 150), width=S)
                    d.line((x0 + cs - o, y0 + cs, x0 + cs, y0 + cs - o), fill=rgb(PAL["than"], 150), width=S)
                    d.line((x0 + o, y0 + cs, x0, y0 + cs - o), fill=rgb(PAL["than"], 150), width=S)
                    d.line((x0 + cs - o, y0, x0 + cs, y0 + o), fill=rgb(PAL["than"], 150), width=S)
    # lưới ô
    for x in range(W + 1):
        d.line((x * cs, 0, x * cs, H * cs), fill=(0, 0, 0, 28), width=S)
    for y in range(H + 1):
        d.line((0, y * cs, W * cs, y * cs), fill=(0, 0, 0, 28), width=S)
    # đường bắn lúc vào phòng
    P = next((x, y) for y in range(H) for x in range(W) if rows[y][x] == "P")
    pc = K.cell_center(P)
    for y in range(H):
        for x in range(W):
            if rows[y][x] in "sb" and K.los(g, K.cell_center((x, y)), pc):
                a = K.cell_center((x, y))
                d.line((a[0] * S * C / 16, a[1] * S * C / 16, pc[0] * S * C / 16, pc[1] * S * C / 16), fill=rgb("#E0463C", 70), width=S * 2)
    # vùng điểm nhấn
    for dn in room["diem_nhan"]:
        x0, y0 = dn["x"] * cs, dn["y"] * cs
        x1, y1 = x0 + dn["w"] * cs, y0 + dn["h"] * cs
        for k in range(0, int((x1 - x0) / (S * 8)) + 1):
            xa = x0 + k * S * 8
            d.line((xa, y0, min(xa + S * 4, x1), y0), fill=rgb(PAL["son"]), width=S * 2)
            d.line((xa, y1, min(xa + S * 4, x1), y1), fill=rgb(PAL["son"]), width=S * 2)
        for k in range(0, int((y1 - y0) / (S * 8)) + 1):
            ya = y0 + k * S * 8
            d.line((x0, ya, x0, min(ya + S * 4, y1)), fill=rgb(PAL["son"]), width=S * 2)
            d.line((x1, ya, x1, min(ya + S * 4, y1)), fill=rgb(PAL["son"]), width=S * 2)
        d.text((x0 + S * 3, y0 + S * 2), dn["loai"], font=font(F_B, 9 * S), fill=rgb(PAL["son"]))
    # điểm hiện, P, cửa
    for y in range(H):
        for x in range(W):
            ch = rows[y][x]
            cx, cy = x * cs + cs / 2, y * cs + cs / 2
            if ch == "s":
                d.ellipse((cx - cs * 0.3, cy - cs * 0.3, cx + cs * 0.3, cy + cs * 0.3), fill=rgb("#E0463C"), outline=rgb(PAL["nga"]), width=S * 2)
                d.text((cx, cy - S), "s", font=font(F_B, int(cs * 0.42)), fill=rgb(PAL["nga"]), anchor="mm")
            elif ch == "b":
                d.polygon([(cx, cy - cs * 0.36), (cx + cs * 0.36, cy), (cx, cy + cs * 0.36), (cx - cs * 0.36, cy)], fill=rgb("#3C6FE0"), outline=rgb(PAL["nga"]))
                d.text((cx, cy - S), "b", font=font(F_B, int(cs * 0.42)), fill=rgb(PAL["nga"]), anchor="mm")
            elif ch == "P":
                d.ellipse((cx - cs * 0.42, cy - cs * 0.42, cx + cs * 0.42, cy + cs * 0.42), fill=rgb("#2E9E5B"), outline=rgb(PAL["nga"]), width=S * 2)
                d.text((cx, cy - S), "P", font=font(F_B, int(cs * 0.5)), fill=rgb(PAL["nga"]), anchor="mm")
            elif ch == "D":
                d.text((cx, cy - S), "D", font=font(F_B, int(cs * 0.5)), fill=rgb(PAL["than"]), anchor="mm")
    # vòng 48 px quanh P (vùng không hiện quái)
    r = 48 * S * C / 16
    d.ellipse((pc[0] * S * C / 16 - r, pc[1] * S * C / 16 - r, pc[0] * S * C / 16 + r, pc[1] * S * C / 16 + r), outline=rgb("#2E9E5B", 200), width=S * 2)
    return im.resize((W * C, H * C), Image.LANCZOS)


# ---------------------------------------------------------------- phác thảo không khí
def up(mask, f):
    return np.kron(mask.astype(np.float32), np.ones((f, f), np.float32))


def soft(mask_cells, f, sigma=0.28, thr=0.5):
    m = up(mask_cells, f)
    return ndimage.gaussian_filter(m, sigma * f) > thr


def blend(img, color, alpha):
    """img HxWx3 float; color (r,g,b) 0..255; alpha HxW 0..1"""
    c = np.array(color[:3], np.float32)
    a = np.clip(alpha, 0, 1)[..., None]
    return img * (1 - a) + c * a


def value_noise(h, w, cell, seed):
    rng = np.random.default_rng(seed)
    gh, gw = h // cell + 2, w // cell + 2
    grid = rng.random((gh, gw)).astype(np.float32)
    z = ndimage.zoom(grid, cell, order=3)[:h, :w]
    return z


def landmark_mask(room, kind, shape):
    m = np.zeros(shape, bool)
    for dn in room["diem_nhan"]:
        if dn["loai"] == kind:
            m[dn["y"]:dn["y"] + dn["h"], dn["x"]:dn["x"] + dn["w"]] = True
    return m


def draw_mood(room, seed=7):
    rows = room["luoi"]
    g = K.tiles(rows)
    f = C * SS
    Hh, Ww = H * f, W * f
    arr = np.array([[rows[y][x] for x in range(W)] for y in range(H)])
    tg = np.array(g)
    water = tg == "~"
    wall = tg == "#"
    border = np.zeros((H, W), bool)
    border[0, :] = border[-1, :] = border[:, 0] = border[:, -1] = True
    wall_border = wall & border
    # tường viền nối liền với viền (vách trong dính viền vẫn vẽ như vách)
    lab, _ = ndimage.label(wall)
    border_labels = set(np.unique(lab[wall_border])) - {0}
    wall_edge = np.isin(lab, list(border_labels)) & wall
    wall_in = wall & ~wall_edge
    tide = arr == "t"
    shallow = arr == ","
    pier = landmark_mask(room, "cau_tau", (H, W)) & ~water & ~wall
    bridge = landmark_mask(room, "cau_da", (H, W)) & ~water & ~wall

    # 1. nền theo loại sàn của phòng (cát / đá hang / tro xưởng rèn)
    san = room.get("san", "cat")
    img = np.zeros((Hh, Ww, 3), np.float32)
    img[:] = {"cat": rgb(PAL["cat"]), "hang": rgb("#8A7B68"), "tro": rgb("#9A8C78")}[san][:3]
    n1 = value_noise(Hh, Ww, f // 2, seed)
    n2 = value_noise(Hh, Ww, f * 3, seed + 1)
    img *= (0.94 + 0.08 * n1[..., None]) * (0.95 + 0.07 * n2[..., None])
    # vân cát gió (đường cong mảnh)
    yy, xx = np.mgrid[0:Hh, 0:Ww].astype(np.float32)
    ripple = np.sin((yy + 18 * np.sin(xx / (f * 1.3)) + 9 * n2 * f / 4) / (f * 0.23))
    if san == "cat":
        img = blend(img, rgb(PAL["dong_sang"]), (ripple > 0.93) * 0.22)
    else:
        slab = np.abs(value_noise(Hh, Ww, int(f * 0.9), seed + 11) - 0.5) < 0.03
        img = blend(img, rgb(PAL["dong_toi"]), slab * 0.55)
        soot = value_noise(Hh, Ww, int(f * 1.5), seed + 12)
        img = blend(img, rgb(PAL["than"]), np.clip(soot - 0.55, 0, 1) * (0.9 if san == "tro" else 0.5))
    # đốm vỏ ốc nhỏ
    rng = np.random.default_rng(seed + 3)
    shells = Image.new("L", (Ww, Hh), 0)
    sd = ImageDraw.Draw(shells)
    for _ in range(140 if san == "cat" else 30):
        px, py = rng.random() * Ww, rng.random() * Hh
        r = f * (0.03 + 0.03 * rng.random())
        sd.ellipse((px - r, py - r * 0.7, px + r, py + r * 0.7), fill=255)
    img = blend(img, rgb(PAL["nga"]), np.asarray(shells, np.float32) / 255 * 0.55)

    # 2. nước: mặt nạ bo tròn, màu theo độ sâu, sóng khắc gỗ, bọt bờ
    wsoft = soft(water, f, 0.22)
    dist_in = ndimage.distance_transform_edt(wsoft) / f
    dist_out = ndimage.distance_transform_edt(~wsoft) / f
    # cát ướt sát nước
    img = blend(img, (176, 140, 88), np.clip(1 - dist_out / 0.7, 0, 1) * 0.45 * (~wsoft))
    deep = np.clip(dist_in / 2.2, 0, 1)
    c_ngoc, c_bien, c_sau = [np.array(rgb(PAL[k])[:3], np.float32) for k in ("ngoc", "bien", "bien_sau")]
    wc = np.where(deep[..., None] < 0.35, c_ngoc + (c_bien - c_ngoc) * (deep[..., None] / 0.35),
                  c_bien + (c_sau - c_bien) * ((deep[..., None] - 0.35) / 0.65))
    img = np.where(wsoft[..., None], wc, img)
    # sóng vảy cá kiểu tranh khắc (hàng cung so le)
    waves = Image.new("L", (Ww, Hh), 0)
    wd = ImageDraw.Draw(waves)
    sp = f * 0.55
    for j in range(int(Hh / (sp * 0.5)) + 2):
        off = (j % 2) * sp / 2
        cy = j * sp * 0.5
        for i in range(-1, int(Ww / sp) + 2):
            cx = i * sp + off
            wd.arc((cx - sp / 2, cy - sp * 0.32, cx + sp / 2, cy + sp * 0.32), 200, 340, fill=255, width=max(2, int(f * 0.035)))
    wv = np.asarray(waves, np.float32) / 255
    img = blend(img, rgb(PAL["bot"]), wv * wsoft * (0.18 + 0.25 * (1 - deep)))
    # bóng Ngư Tinh dưới nước (chỉ là hình)
    for dn in room["diem_nhan"]:
        if dn["loai"] != "bong_ngu_tinh":
            continue
        sh = Image.new("L", (Ww, Hh), 0)
        sdw = ImageDraw.Draw(sh)
        x0, y0, x1, y1 = dn["x"] * f, dn["y"] * f, (dn["x"] + dn["w"]) * f, (dn["y"] + dn["h"]) * f
        vertical = dn["h"] > dn["w"]
        n = 14
        for k in range(n):
            t = k / (n - 1)
            if vertical:
                cx = (x0 + x1) / 2 + math.sin(t * 3.0) * (x1 - x0) * 0.18
                cy = y0 + t * (y1 - y0)
                r = (x1 - x0) * (0.42 * (1 - abs(t - 0.25) * 0.9))
            else:
                cx = x0 + t * (x1 - x0)
                cy = (y0 + y1) / 2 + math.sin(t * 3.0) * (y1 - y0) * 0.18
                r = (y1 - y0) * (0.42 * (1 - abs(t - 0.25) * 0.9))
            r = max(r, f * 0.25)
            sdw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
        sh = np.asarray(sh, np.float32) / 255
        sh = ndimage.gaussian_filter(sh, f * 0.25)
        img = blend(img, rgb("#081A2C"), sh * 0.75 * wsoft)
    # bọt bờ: viền ngoài + đường bọt thứ hai đứt quãng
    foam1 = (dist_in > 0) & (dist_in < 0.12)
    foam2 = (np.abs(dist_in - 0.38) < 0.045) & (np.sin(xx / (f * 0.18) + yy / (f * 0.4)) > -0.2)
    img = blend(img, rgb(PAL["nga"]), foam1 * 0.95 + foam2 * 0.6)

    # 3. bãi triều / nước nông
    tsoft = soft(tide | shallow, f, 0.2)
    img = blend(img, rgb(PAL["ngoc"]), tsoft * 0.22)
    hatch = (np.sin((xx + yy) / (f * 0.09)) > 0.82)
    img = blend(img, rgb(PAL["cham"]), tsoft * hatch * 0.28)
    tdist = ndimage.distance_transform_edt(tsoft) / f
    tline = (tdist > 0) & (tdist < 0.07) & (np.sin((xx - yy) / (f * 0.12)) > 0) & ~wsoft
    img = blend(img, rgb(PAL["nga"]), tline * 0.9)

    # 4. sàn gỗ cầu tàu, phiến cầu đá
    if pier.any():
        pm = up(pier, f) > 0
        hr = np.zeros((H, W), bool)
        for y in range(H):
            for x in range(W):
                if pier[y, x]:
                    run_h = sum(1 for k in range(-3, 4) if 0 <= x + k < W and pier[y, x + k])
                    run_v = sum(1 for k in range(-3, 4) if 0 <= y + k < H and pier[y + k, x])
                    hr[y, x] = run_h >= run_v
        hrm = up(hr, f) > 0
        wood = np.array(rgb(PAL["dong_xin"])[:3], np.float32) * (0.9 + 0.2 * n1[..., None])
        img = np.where(pm[..., None], wood, img)
        plank = np.where(hrm, (yy % (f * 0.33)) < f * 0.035, (xx % (f * 0.33)) < f * 0.035)
        img = blend(img, rgb(PAL["dong_toi"]), pm * plank * 0.8)
        nails = ((xx % (f * 0.5)) < f * 0.05) & ((yy % (f * 0.33)) > f * 0.1) & ((yy % (f * 0.33)) < f * 0.15)
        img = blend(img, rgb(PAL["dong_bong"]), pm * hrm * nails * 0.6)
    if bridge.any():
        bm = up(bridge, f) > 0
        img = np.where(bm[..., None], np.array(rgb(PAL["xam_sang"])[:3], np.float32) * (0.92 + 0.12 * n1[..., None]), img)
        joints = ((yy % (f * 0.75)) < f * 0.04) | (((xx + (yy // (f * 0.75)) * f * 0.4) % (f * 1.0)) < f * 0.04)
        img = blend(img, rgb(PAL["xam_toi"]), bm * joints * 0.8)

    # 5. bóng đổ của vật chặn (ánh sáng từ trên-trái)
    blockers = wall_in | np.isin(arr, list("oxz|"))
    bsoft = soft(blockers, f, 0.18).astype(np.float32)
    shadow = ndimage.shift(bsoft, (f * 0.3, f * 0.2), order=0)
    shadow = ndimage.gaussian_filter(shadow, f * 0.12)
    edge_sh = ndimage.gaussian_filter(soft(wall_edge, f, 0.1).astype(np.float32), f * 0.35)
    img = blend(img, rgb(PAL["than"]), np.clip(shadow * 0.38 + edge_sh * 0.3, 0, 0.55) * (1 - bsoft))

    # 6. vách trong: vật liệu theo điểm nhấn
    mat = np.full((H, W), "da", object)
    for kind, m in (("than_thuyen", "go"), ("san_ho_vong", "san_ho"), ("lo_ren", "gach"), ("de_ren", "sat"), ("mo_neo", "sat")):
        mat[landmark_mask(room, kind, (H, W))] = m
    colors = dict(da=(PAL["xam_toi"], PAL["xam_sang"]), go=(PAL["dong_toi"], PAL["dong_sang"]),
                  san_ho=(PAL["san_ho"], PAL["dong_bong"]), gach=(PAL["son"], PAL["dong_bong"]), sat=("#3B3A3A", PAL["xam_sang"]))
    for mname, (c_fill, c_hi) in colors.items():
        mm = wall_in & (mat == mname)
        if not mm.any():
            continue
        ms = ndimage.gaussian_filter(up(mm, f), 0.22 * f) + (value_noise(Hh, Ww, int(f * 0.3), seed + 21) - 0.5) * (0.35 if mname in ("da", "san_ho") else 0.08) > 0.47
        top = ms & ~ndimage.shift(ms, (f * 0.16, 0), order=0)
        bot = ms & ~ndimage.shift(ms, (-f * 0.12, 0), order=0)
        base = np.array(rgb(c_fill)[:3], np.float32) * (0.88 + 0.22 * n1[..., None])
        img = np.where(ms[..., None], base, img)
        if mname == "go":
            pl = ((xx - yy) % (f * 0.42)) < f * 0.05
            img = blend(img, rgb(PAL["than"]), ms * pl * 0.55)
        if mname == "san_ho":
            pores = value_noise(Hh, Ww, int(f * 0.18), seed + 9) > 0.72
            img = blend(img, rgb(PAL["son"]), ms * pores * 0.7)
        if mname == "gach":
            br = ((yy % (f * 0.33)) < f * 0.04) | ((((xx + (yy // (f * 0.33) % 2) * f * 0.3) % (f * 0.6)) < f * 0.04))
            img = blend(img, rgb(PAL["dong_toi"]), ms * br * 0.85)
        if mname == "da":
            cracks = np.abs(value_noise(Hh, Ww, int(f * 0.6), seed + 5) - 0.5) < 0.025
            img = blend(img, rgb(PAL["than"]), ms * cracks * 0.6)
        img = blend(img, rgb(c_hi), top * 0.85)
        img = blend(img, rgb(PAL["than"]), bot * 0.5)
        outline = ms & ~ndimage.binary_erosion(ms, iterations=max(2, int(f * 0.045)))
        img = blend(img, rgb(PAL["than"]), outline * 1.0)

    # 7. vách viền: đá tối + hoa văn răng cưa Đông Sơn ở mép trong
    ems = up(wall_edge, f) > 0
    img = np.where(ems[..., None], np.array(rgb(PAL["dong_toi"])[:3], np.float32) * (0.75 + 0.3 * n2[..., None]), img)
    inner = ems & ~ndimage.binary_erosion(ems, iterations=int(f * 0.22))
    img = blend(img, rgb(PAL["xam_toi"]), inner * 0.9)
    tooth = inner & (((xx + yy) % (f * 0.33)) < f * 0.17)
    img = blend(img, rgb(PAL["dong_xin"]), tooth * 0.9)
    eo = ems & ~ndimage.binary_erosion(ems, iterations=max(2, int(f * 0.04)))
    img = blend(img, rgb(PAL["than"]), eo * 1.0)

    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")
    ow = max(2, int(f * 0.045))

    # 8. vật thể
    stakes = [(x, y) for y in range(H) for x in range(W) if arr[y, x] == "|"]
    for (x, y) in stakes:
        for (x2, y2) in stakes:
            if (x2, y2) > (x, y) and max(abs(x2 - x), abs(y2 - y)) == 1:
                d.line(((x + .5) * f, (y + .5) * f, (x2 + .5) * f, (y2 + .5) * f), fill=rgb(PAL["dong_bong"]), width=int(f * 0.05))
    for y in range(H):
        for x in range(W):
            ch = arr[y, x]
            cx, cy = (x + .5) * f, (y + .5) * f
            if ch == "|":
                r = f * 0.22
                d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=rgb(PAL["dong_toi"]), outline=rgb(PAL["than"]), width=ow)
                d.ellipse((cx - r * 0.6, cy - r * 0.75, cx + r * 0.5, cy + r * 0.3), fill=rgb(PAL["dong_xin"]))
            elif ch == "n":
                x0, y0 = x * f, y * f
                for k in range(5):
                    o = f * k / 4
                    d.line((x0 + o, y0, x0 + o - f * 0.08, y0 + f), fill=rgb(PAL["than"], 150), width=int(f * 0.03))
                    d.line((x0, y0 + o, x0 + f, y0 + o + f * 0.06), fill=rgb(PAL["than"], 150), width=int(f * 0.03))
                d.ellipse((x0 + f * 0.05, y0 + f * 0.05, x0 + f * 0.22, y0 + f * 0.22), fill=rgb(PAL["son"]), outline=rgb(PAL["than"]), width=ow // 2)
            elif ch in "ox":
                r = f * 0.36
                body = PAL["dong_xin"] if ch == "o" else PAL["than"]
                d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=rgb(body), outline=rgb(PAL["than"]), width=ow)
                if ch == "o":
                    d.ellipse((cx - r * 0.45, cy - r * 0.55, cx + r * 0.45, cy + r * 0.1), fill=rgb(PAL["dong_toi"]))
                    d.arc((cx - r * 0.8, cy - r * 0.8, cx + r * 0.8, cy + r * 0.8), 200, 260, fill=rgb(PAL["dong_bong"]), width=ow)
                else:
                    d.ellipse((cx - r * 0.86, cy - r * 0.2, cx + r * 0.86, cy + r * 0.32), outline=rgb(PAL["son"]), width=int(f * 0.07))
                    fl = [(cx, cy - r * 1.25), (cx + r * 0.3, cy - r * 0.6), (cx, cy - r * 0.45), (cx - r * 0.3, cy - r * 0.6)]
                    d.polygon(fl, fill=rgb(PAL["hoe"]), outline=rgb(PAL["son"]))
            elif ch == "z":
                r = f * 0.42
                d.pieslice((cx - r, cy - r * 0.8, cx + r, cy + r * 1.1), 180, 360, fill=rgb(PAL["bot"]), outline=rgb(PAL["than"]), width=ow)
                for k in range(1, 6):
                    a = math.pi + k * math.pi / 6
                    d.line((cx, cy + r * 0.15, cx + r * 0.95 * math.cos(a), cy + r * 0.15 + r * 0.9 * math.sin(a)), fill=rgb(PAL["cham"]), width=ow // 2 + 1)
                d.ellipse((cx - r * 0.13, cy - r * 0.05, cx + r * 0.13, cy + r * 0.21), fill=rgb(PAL["nga"]))
            elif ch == "^":
                ember = room["id"] == "c1_m8"
                n = 14
                pts = []
                for k in range(n * 2):
                    rr = f * (0.4 if k % 2 == 0 else 0.16)
                    a = k * math.pi / n + 0.2
                    pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
                if ember:
                    d.ellipse((cx - f * 0.4, cy - f * 0.32, cx + f * 0.4, cy + f * 0.36), fill=rgb(PAL["than"]), outline=rgb(PAL["than"]))
                    d.ellipse((cx - f * 0.22, cy - f * 0.16, cx + f * 0.22, cy + f * 0.2), fill=rgb(PAL["son"]))
                    d.ellipse((cx - f * 0.1, cy - f * 0.06, cx + f * 0.12, cy + f * 0.1), fill=rgb(PAL["hoe"]))
                else:
                    d.polygon(pts, fill=rgb(PAL["tim_than"]), outline=rgb(PAL["than"]))
                    d.ellipse((cx - f * 0.12, cy - f * 0.12, cx + f * 0.12, cy + f * 0.12), fill=rgb("#6B4C8F"))

    # 8b. điểm màu nhỏ trên cát: sao biển, vỏ ốc (chỉ phòng sàn cát, tránh vật thể và nước)
    if room.get("san", "cat") == "cat":
        rng2 = np.random.default_rng(seed + 31)
        placed = 0
        for _ in range(200):
            x, y = int(rng2.integers(1, W - 1)), int(rng2.integers(1, H - 1))
            if arr[y, x] not in ".sP" or any(arr[min(H - 1, max(0, y + j)), min(W - 1, max(0, x + i))] in "#~|oxz^nt" for i in (-1, 0, 1) for j in (-1, 0, 1)):
                continue
            cx, cy = (x + rng2.random()) * f, (y + rng2.random()) * f
            rr = f * (0.13 + 0.05 * rng2.random())
            rot = rng2.random() * math.pi
            pts = [(cx + (rr if k % 2 == 0 else rr * 0.42) * math.cos(rot + k * math.pi / 5), cy + (rr if k % 2 == 0 else rr * 0.42) * math.sin(rot + k * math.pi / 5)) for k in range(10)]
            d.polygon(pts, fill=rgb(PAL["san_ho"]), outline=rgb(PAL["son"]))
            placed += 1
            if placed >= 5:
                break

    # 9. điểm nhấn vẽ chồng
    for dn in room["diem_nhan"]:
        x0, y0 = dn["x"] * f, dn["y"] * f
        x1, y1 = x0 + dn["w"] * f, y0 + dn["h"] * f
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        k = dn["loai"]
        if k == "mo_neo":
            s = (x1 - x0) * 0.5
            col, colh = rgb(PAL["dong_xin"]), rgb(PAL["dong_bong"])
            d.line((cx, cy - s * 0.85, cx, cy + s * 0.75), fill=col, width=int(f * 0.22))
            d.arc((cx - s * 0.8, cy - s * 0.3, cx + s * 0.8, cy + s * 0.85), 20, 160, fill=col, width=int(f * 0.2))
            d.line((cx - s * 0.5, cy - s * 0.45, cx + s * 0.5, cy - s * 0.45), fill=col, width=int(f * 0.16))
            d.ellipse((cx - s * 0.22, cy - s * 1.05, cx + s * 0.22, cy - s * 0.65), outline=col, width=int(f * 0.1))
            d.line((cx - s * 0.05, cy - s * 0.8, cx - s * 0.05, cy + s * 0.6), fill=colh, width=int(f * 0.05))
            for i in range(7):  # xích
                ex, ey = cx + s * 0.25 + i * f * 0.28, cy - s * 0.95 - math.sin(i * 0.6) * f * 0.2
                d.ellipse((ex - f * 0.12, ey - f * 0.08, ex + f * 0.12, ey + f * 0.08), outline=col, width=int(f * 0.05))
        elif k == "than_thuyen":
            # vết răng ở hai đầu khe cắn
            for (tx, ty, dirn) in ((7.6, 9.9, 1), (9.4, 12.0, -1)):
                for i in range(4):
                    bx, by = tx * f + i * f * 0.3 * dirn, ty * f - i * f * 0.3 * dirn
                    d.polygon([(bx, by), (bx + f * 0.18, by + f * 0.05 * dirn), (bx + f * 0.06, by + f * 0.3 * dirn)], fill=rgb(PAL["than"]))
            d.line((5.2 * f, 4.6 * f, 3.5 * f, 3.0 * f), fill=rgb(PAL["dong_toi"]), width=int(f * 0.12))  # cột buồm gãy
        elif k == "cau_da":
            pass
        elif k == "tia_sang":
            beams = Image.new("L", im.size, 0)
            bd = ImageDraw.Draw(beams)
            for i in range(3):
                bx = x0 + (x1 - x0) * (0.15 + 0.32 * i)
                bd.polygon([(bx, y0 - f * 2), (bx + f * 0.7, y0 - f * 2), (bx + f * 1.8, y1), (bx + f * 0.6, y1)], fill=90)
            beams = beams.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(f * 0.3))
            glow = Image.new("RGBA", im.size, rgb(PAL["dong_bong"]))
            glow.putalpha(beams)
            im.alpha_composite(glow)
            d = ImageDraw.Draw(im, "RGBA")
        elif k == "ngoc_trai":
            glow = Image.new("L", im.size, 0)
            gd = ImageDraw.Draw(glow)
            gd.ellipse((cx - f * 1.6, cy - f * 1.6, cx + f * 1.6, cy + f * 1.6), fill=150)
            glow = glow.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(f * 0.6))
            gl = Image.new("RGBA", im.size, rgb(PAL["bot"]))
            gl.putalpha(glow)
            im.alpha_composite(gl)
            d = ImageDraw.Draw(im, "RGBA")
            d.ellipse((cx - f * 0.35, cy - f * 0.35, cx + f * 0.35, cy + f * 0.35), fill=rgb(PAL["nga"]), outline=rgb(PAL["than"]), width=ow)
            d.ellipse((cx - f * 0.18, cy - f * 0.22, cx - f * 0.02, cy - f * 0.06), fill=(255, 255, 255, 255))
            d.pieslice((cx - f * 0.7, cy - f * 0.2, cx + f * 0.7, cy + f * 0.75), 0, 180, fill=rgb(PAL["xam_sang"]), outline=rgb(PAL["than"]), width=ow)
        elif k == "thuyen_thung":
            r = (x1 - x0) * 0.42
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=rgb(PAL["dong_xin"]), outline=rgb(PAL["than"]), width=ow)
            d.ellipse((cx - r * 0.78, cy - r * 0.78, cx + r * 0.78, cy + r * 0.78), fill=rgb(PAL["dong_toi"]))
            for i in range(10):
                a = i * math.pi / 5
                d.line((cx + r * 0.78 * math.cos(a), cy + r * 0.78 * math.sin(a), cx + r * math.cos(a), cy + r * math.sin(a)), fill=rgb(PAL["dong_sang"]), width=ow // 2 + 1)
            d.line((cx - r * 0.3, cy - r * 0.2, cx + r * 0.9, cy - r * 1.2), fill=rgb(PAL["dong_toi"]), width=ow)  # mái chèo
        elif k == "lo_ren":
            mx = cx
            d.rounded_rectangle((mx - f * 0.6, y1 - f * 0.75, mx + f * 0.6, y1 - f * 0.05), radius=f * 0.3, fill=rgb(PAL["than"]))
            d.rounded_rectangle((mx - f * 0.42, y1 - f * 0.55, mx + f * 0.42, y1 - f * 0.12), radius=f * 0.2, fill=rgb(PAL["son"]))
            d.ellipse((mx - f * 0.22, y1 - f * 0.45, mx + f * 0.22, y1 - f * 0.18), fill=rgb(PAL["hoe"]))
            glow = Image.new("L", im.size, 0)
            ImageDraw.Draw(glow).ellipse((mx - f * 1.3, y1 - f * 0.9, mx + f * 1.3, y1 + f * 1.2), fill=80)
            glow = glow.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(f * 0.5))
            gl = Image.new("RGBA", im.size, rgb(PAL["hoe"]))
            gl.putalpha(glow)
            im.alpha_composite(gl)
            d = ImageDraw.Draw(im, "RGBA")
        elif k == "de_ren":
            d.polygon([(x0 + f * 0.3, y0 + f * 0.5), (x1 - f * 0.1, y0 + f * 0.5), (x1 - f * 0.6, y0 + f * 1.0),
                       (x0 + f * 1.2, y0 + f * 1.0)], fill=rgb(PAL["xam_sang"]), outline=rgb(PAL["than"]))
            d.rectangle((x0 + f * 1.5, y0 + f * 1.15, x0 + f * 2.6, y0 + f * 1.4), fill=rgb(PAL["son"]), outline=rgb(PAL["than"]))  # khối sắt nung
            d.rectangle((x0 + f * 1.6, y0 + f * 1.2, x0 + f * 2.2, y0 + f * 1.28), fill=rgb(PAL["hoe"]))

    # 10. cửa đồng
    doors = [x for x in range(W) if rows[0][x] == "D"]
    if doors:
        x0, x1 = doors[0] * f, (doors[-1] + 1) * f
        d.rectangle((x0 - f * 0.2, 0, x1 + f * 0.2, f * 1.0), fill=rgb(PAL["dong_toi"]), outline=rgb(PAL["than"]), width=ow)
        d.rectangle((x0, f * 0.12, x1, f * 0.95), fill=rgb(PAL["dong_xin"]), outline=rgb(PAL["than"]), width=ow)
        cx, cy, r = (x0 + x1) / 2, f * 0.53, f * 0.36
        for i in range(14):
            a = i * math.pi / 7
            d.line((cx + r * 0.55 * math.cos(a), cy + r * 0.55 * math.sin(a), cx + r * math.cos(a), cy + r * math.sin(a)), fill=rgb(PAL["dong_bong"]), width=ow)
        d.ellipse((cx - r * 0.42, cy - r * 0.42, cx + r * 0.42, cy + r * 0.42), fill=rgb(PAL["dong_bong"]), outline=rgb(PAL["than"]), width=ow // 2 + 1)

    # 11. người chơi (bóng tham chiếu cỡ người)
    P = next((x, y) for y in range(H) for x in range(W) if rows[y][x] == "P")
    cx, cy = (P[0] + .5) * f, (P[1] + .5) * f
    d.ellipse((cx - f * 0.35, cy + f * 0.15, cx + f * 0.35, cy + f * 0.45), fill=(0, 0, 0, 70))
    d.ellipse((cx - f * 0.3, cy - f * 0.35, cx + f * 0.3, cy + f * 0.3), fill=rgb(PAL["ngoc"]), outline=rgb(PAL["than"]), width=ow)
    d.ellipse((cx - f * 0.17, cy - f * 0.62, cx + f * 0.17, cy - f * 0.28), fill=rgb(PAL["dong_toi"]), outline=rgb(PAL["than"]), width=ow)

    # 12. ánh sáng: nền trời (bãi biển) hoặc tối + vũng sáng (hang, xưởng rèn). Chỉ lớp nền — đạn/HUD không bao giờ bị tối.
    a = np.asarray(im, np.float32)
    light = 1.06 - 0.12 * (xx / Ww * 0.4 + yy / Hh * 0.6)
    amb = room.get("toi", 1.0)
    if amb < 1.0:
        lm = np.zeros((Hh, Ww), np.float32)
        lights = []
        for dn in room["diem_nhan"]:
            if dn["loai"] == "tia_sang":
                for i in range(3):
                    lights.append(((dn["x"] + dn["w"] * (0.2 + 0.32 * i) + 0.8) * f, (dn["y"] + dn["h"]) * f - f * 0.6, 2.2, 1.0))
            if dn["loai"] == "lo_ren":
                lights.append(((dn["x"] + dn["w"] / 2) * f, (dn["y"] + dn["h"]) * f, 3.2, 1.0))
        for y in range(H):
            for x in range(W):
                if arr[y, x] == "^":
                    lights.append(((x + .5) * f, (y + .5) * f, 1.3, 0.6))
                if arr[y, x] == "D":
                    lights.append(((x + .5) * f, f * 1.0, 2.5, 0.7))
        for (lx, ly, rr, st) in lights:
            lm += st * np.exp(-(((xx - lx) ** 2 + (yy - ly) ** 2) / (2 * (rr * f) ** 2)))
        light = light * (amb + (1.15 - amb) * np.clip(lm, 0, 1))
    vig = 1 - 0.22 * np.clip(((xx / Ww - 0.5) ** 2 + (yy / Hh - 0.5) ** 2) * 2.2 - 0.12, 0, 1)
    a[..., :3] *= (light * vig)[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    return im.resize((W * C, H * C), Image.LANCZOS)


# ---------------------------------------------------------------- ghép trang
LEGEND = [
    ("#", "vách / đá / san hô: chặn đi + đạn"), ("~", "nước sâu: chặn đi, đạn bay qua"), ("t", "bãi triều: khô / nước nông theo triều"),
    (",", "nước nông: chậm 25%"), ("|", "cọc đáy: chặn đi, KHÔNG chặn đạn"), ("o", "vò: chặn, vỡ sau 3 đòn, rơi vỏ sò"),
    ("x", "vò dầu rái: vỡ, cháy 0,6 s, nổ r 28"), ("z", "sò tai tượng: mở/khép, thưởng"), ("n", "lưới chài: chậm 40% (cả quái)"),
    ("^", "nhím biển / than hồng: gai"), ("s b", "điểm hiện đất / bay"), ("P D", "chỗ vào / cửa"),
]


def wrap(text, fnt, width, draw):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=fnt) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def page(room, checks, sch, mood):
    M = 24
    PW = W * C
    width = M * 3 + PW * 2
    head = 92
    tmp = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    fr, fb, fs = font(F_R, 15), font(F_B, 15), font(F_R, 13)
    note_lines = []
    for v in room["vi_sao_vui"]:
        ls = wrap("• " + v, fr, width - 2 * M, tmp)
        note_lines += ls
    must = [c for c in checks if c["bat_buoc"]]
    ok = sum(1 for c in must if c["dat"])
    cd = {c["khoa"]: c for c in checks}
    kiem = (f"Kiểm (kiem_phong.py): {ok}/{len(must)} luật bắt buộc đạt · {cd['che_chan']['chi_tiet'].split(' ô')[0]} ô có che chắn · "
            f"{cd['ban_thang_dau_phong']['chi_tiet'].split(' điểm')[0]} điểm hiện thấy P lúc vào · "
            f"AI lái thẳng hiện tại kẹt {cd['lai_thang_cham']['chi_tiet'].split(': ')[1].split('%')[0]}%, trường dòng BFS {cd['truong_dong']['chi_tiet'].split(': ')[1].split('%')[0]}%")
    kiem_lines = wrap(kiem, fs, width - 2 * M, tmp)
    leg_rows = math.ceil(len(LEGEND) / 3)
    foot = 30 + leg_rows * 24 + 16 + len(note_lines) * 22 + 12 + len(kiem_lines) * 19 + M
    height = head + H * C + 26 + foot
    im = Image.new("RGBA", (width, height), rgb(PAL["giay"]))
    d = ImageDraw.Draw(im)
    d.text((M, 16), f"{room['id']} · {room['ten']}", font=font(F_B, 26), fill=rgb(PAL["than"]))
    d.text((M, 52), f"Cấp {room['cap']} · {room['dung_cho']} · {room['hinh_dang']}", font=fr, fill=rgb(PAL["xam_toi"]))
    y0 = head
    im.alpha_composite(sch, (M, y0))
    im.alpha_composite(mood, (M * 2 + PW, y0))
    d.rectangle((M - 1, y0 - 1, M + PW, y0 + H * C), outline=rgb(PAL["than"]), width=2)
    d.rectangle((M * 2 + PW - 1, y0 - 1, M * 2 + PW * 2, y0 + H * C), outline=rgb(PAL["than"]), width=2)
    y = y0 + H * C + 6
    d.text((M, y), "Sơ đồ: vạch đỏ = đường bắn tới P lúc vào", font=fs, fill=rgb(PAL["xam_toi"]))
    d.text((M * 2 + PW, y), "Phác thảo không khí (sinh bằng code, không phải asset)", font=fs, fill=rgb(PAL["xam_toi"]))
    y += 30
    colw = (width - 2 * M) / 3
    for i, (k, v) in enumerate(LEGEND):
        cx, cy = M + (i % 3) * colw, y + (i // 3) * 24
        d.text((cx, cy), k, font=fb, fill=rgb(PAL["son"]))
        d.text((cx + 34, cy), v, font=fs, fill=rgb(PAL["than"]))
    y += leg_rows * 24 + 16
    for ln in note_lines:
        d.text((M, y), ln, font=fr, fill=rgb(PAL["than"]))
        y += 22
    y += 12
    for ln in kiem_lines:
        d.text((M, y), ln, font=fs, fill=rgb(PAL["cham"]))
        y += 19
    return im.convert("RGB")


def main():
    moods = []
    for room in ROOMS:
        checks = K.check(room)
        sch = draw_schematic(room, checks)
        mood = draw_mood(room)
        pg = page(room, checks, sch, mood)
        out = os.path.join(HERE, room["file"] + ".png")
        pg.save(out, optimize=True)
        moods.append((room, mood))
        print("ghi", out, pg.size)
    # tờ tổng hợp: 8 phác thảo, 4 × 2
    M, PW, PH = 16, W * C, H * C
    sheet = Image.new("RGB", (M + 4 * (PW + M), 56 + 2 * (PH + 40 + M)), rgb(PAL["giay"])[:3])
    d = ImageDraw.Draw(sheet)
    d.text((M, 14), "Chương 1 — Biển Ngư Tinh: 8 phòng mẫu (phác thảo không khí, sinh bằng code)", font=font(F_B, 22), fill=rgb(PAL["than"]))
    for i, (room, mood) in enumerate(moods):
        x = M + (i % 4) * (PW + M)
        y = 56 + (i // 4) * (PH + 40 + M)
        sheet.paste(mood.convert("RGB"), (x, y))
        d.rectangle((x - 1, y - 1, x + PW, y + PH), outline=rgb(PAL["than"]), width=2)
        d.text((x, y + PH + 8), f"{room['id']} {room['ten']} · cấp {room['cap']}", font=font(F_B, 16), fill=rgb(PAL["than"]))
    out = os.path.join(HERE, "c1_tong_hop.png")
    sheet.save(out, optimize=True)
    print("ghi", out, sheet.size)
    # dữ liệu cùng lược đồ assets/data/phong/<id>.json (+ trường đề xuất) để luồng lập trình chép vào khi duyệt
    import json
    data = []
    for room in ROOMS:
        data.append({
            "id": room["id"], "chuong": 1, "loai": "chien_dau", "ten": room["ten"], "cap": room["cap"],
            "san": room.get("san", "cat"), "toi": room.get("toi", 1.0), "diem_nhan": room["diem_nhan"],
            "luoi": room["luoi"], "quai_cho_phep": [], "gioi_han": {}, "uu_tien": {},
        })
    out = os.path.join(HERE, "mau_phong_c1.json")
    with open(out, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)
    print("ghi", out)


if __name__ == "__main__":
    main()
