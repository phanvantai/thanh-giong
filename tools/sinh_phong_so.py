#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Phông số pixel 5 × 7 viền 1 px (05 §8, 06 §6) → godot/assets/phong/so.png + so.fnt (BMFont dạng chữ).

Ký tự: 0–9  + - / % × .  và đủ chữ cho "Né!" "Độn!" (N é ! Đ ộ n) + dấu cách.
Không làm phông pixel có dấu cho chữ dài — chữ dài dùng Be Vietnam Pro.
Chữ trắng ngà, viền den_than: tô màu bằng modulate (trắng / vàng chí mạng / xanh ngọc "Né!").
Lưới mỗi glyph: 8 hàng (0–6 chiều cao chữ hoa/số, hàng 7 dưới chân chữ cho dấu nặng);
chữ thường cao 5 (hàng 2–6), dấu chữ thường ở hàng 0–1. Ô ảnh = glyph + viền 1 px.

Bước tiến (xadvance) = glyph + 1: hai chữ liền nhau DÙNG CHUNG một cột viền (ô chồng nhau 1 cột) — giữ số gọn
("120/120" vừa HUD 270 px). Cột chung có cùng màu viền đặc nên khi vẽ đặc (modulate.a = 1) không lộ; nhưng khi
nhãn mờ (modulate.a < 1) Godot trộn từng glyph riêng → cột chung tô hai lần, sẫm hơn (vạch tối "13", báo cáo M0b).
Vì vậy nhãn dùng phông này KHÔNG mờ dần bằng alpha: đổi độ sáng (modulate.rgb) hoặc ẩn hẳn (giao-viec.md → F).
Bước tiến glyph + 2 (ô không chồng) đã thử: "120/120" rộng thêm 7 px, chữ "Phòng 20/20" chạm vỏ sò.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "sinh_hinh"))
import chung  # noqa: E402
from bang_mau import M  # noqa: E402

G: dict[str, list[str]] = {
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": [".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"],
    "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
    "+": ["...", "...", ".#.", "###", ".#.", "...", "..."],
    "-": ["...", "...", "...", "###", "...", "...", "..."],
    "/": ["...#", "...#", "..#.", ".#..", ".#..", "#...", "#..."],
    "%": ["##..#", "##..#", "...#.", "..#..", ".#...", "#..##", "#..##"],
    "×": ["...", "...", "#.#", ".#.", "#.#", "...", "..."],
    ".": [".", ".", ".", ".", ".", ".", "#"],
    "!": ["#", "#", "#", "#", "#", ".", "#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "Đ": [".###.", ".#..#", ".#..#", "###.#", ".#..#", ".#..#", ".###."],
    "n": ["....", "....", "###.", "#..#", "#..#", "#..#", "#..#"],
    "é": ["..#.", ".#..", ".##.", "#..#", "####", "#...", ".###"],
    "ộ": [".#..", "#.#.", ".##.", "#..#", "#..#", "#..#", ".##.", ".#.."],
    " ": ["..", "..", "..", "..", "..", "..", ".."],
}
CAO = 8          # hàng glyph
BASE = 1 + 7     # từ đỉnh ô (có viền) tới chân chữ
O_CAO = CAO + 2


def tao() -> tuple[np.ndarray, list[dict]]:
    o_list = []
    for ch, rows in G.items():
        rows = rows + ["." * len(rows[0])] * (CAO - len(rows))
        w = len(rows[0])
        a = chung.moi(w + 2, O_CAO)
        for y, r in enumerate(rows):
            for x, c in enumerate(r):
                if c == "#":
                    a[y + 1, x + 1] = M("trang_nga")
        if ch != " ":
            a = chung.vien(a, cheo=True)
        o_list.append((ch, a, w))
    # xếp atlas: cách nhau 1 px, rộng 128
    W = 128
    x = y = 0
    vi_tri = []
    for ch, a, w in o_list:
        if x + a.shape[1] > W:
            x = 0
            y += O_CAO + 1
        vi_tri.append((x, y))
        x += a.shape[1] + 1
    Hh = y + O_CAO
    Hh = 1 << (Hh - 1).bit_length()
    atlas = chung.moi(W, Hh)
    chars = []
    for (ch, a, w), (px, py) in zip(o_list, vi_tri):
        chung.chong(atlas, a, px, py)
        chars.append({"id": ord(ch), "x": px, "y": py, "width": a.shape[1], "height": O_CAO,
                      "xoffset": 0, "yoffset": 0, "xadvance": w + 1 if ch != " " else 3})
    return atlas, chars


def ghi_fnt(chars: list[dict], W: int, H: int, p: str) -> None:
    dong = [
        'info face="LLQ So" size=10 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 '
        'padding=0,0,0,0 spacing=1,1 outline=1',
        f"common lineHeight={O_CAO} base={BASE} scaleW={W} scaleH={H} pages=1 packed=0",
        'page id=0 file="so.png"',
        f"chars count={len(chars)}",
    ]
    for c in chars:
        dong.append("char id={id} x={x} y={y} width={width} height={height} xoffset={xoffset} "
                    "yoffset={yoffset} xadvance={xadvance} page=0 chnl=15".format(**c))
    with open(p, "w", encoding="utf-8") as f:
        f.write("\n".join(dong) + "\n")


def ve_chu(atlas: np.ndarray, chars: list[dict], s: str) -> np.ndarray:
    """Dựng một chuỗi bằng đúng số liệu .fnt (để xem thử)."""
    tra = {c["id"]: c for c in chars}
    w = sum(tra[ord(ch)]["xadvance"] for ch in s) + 2
    a = chung.moi(w, O_CAO)
    x = 0
    for ch in s:
        c = tra[ord(ch)]
        chung.chong(a, atlas[c["y"]:c["y"] + c["height"], c["x"]:c["x"] + c["width"]], x, 0)
        x += c["xadvance"]
    return a


def nhuom(a: np.ndarray, mau: tuple[int, int, int, int]) -> np.ndarray:
    b = a.astype(np.float32)
    b[:, :, :3] *= np.array(mau[:3], dtype=np.float32) / 255.0
    return b.clip(0, 255).astype(np.uint8)


def main() -> None:
    atlas, chars = tao()
    p = chung.luu(atlas, "phong/so.png")
    ghi_fnt(chars, atlas.shape[1], atlas.shape[0], os.path.join(os.path.dirname(p), "so.fnt"))
    chung.dang_ky("phong/so.png", loai="bmfont", fnt="phong/so.fnt", o_cao=O_CAO, base=BASE,
                  ky_tu="".join(G.keys()))
    chung.ghi_khung_json()
    vang = M("vang_hoa_hoe")
    muc = [("so.png", atlas, 6)]
    for s, mau in (("1234567890", None), ("+15 -8 72/120 50% ×2.5", None), ("Né!", M("ngoc")),
                   ("Độn!", None), ("999", vang)):
        a = ve_chu(atlas, chars, s)
        if mau:
            a = nhuom(a, mau)
        muc.append((s, chung.tren_nen(a, M("cat")), 4))
        muc.append((s + " (thật)", chung.tren_nen(a, M("bien_sau")), 1))
    print(chung.tong_hop("phong_so", muc))
    print(p)


if __name__ == "__main__":
    main()
