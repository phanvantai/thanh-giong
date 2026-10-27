#!/usr/bin/env python3
"""Kiểm khả thi sơ đồ phòng (đề xuất bổ sung cho test_phong.gd, docs/07 §6).

Chạy:  python3 kiem_phong.py            # in bảng kết quả 8 phòng mẫu
       python3 kiem_phong.py --json     # in JSON (ve_so_do.py dùng)
       python3 kiem_phong.py --hien-tai # chạy cùng bộ kiểm trên c1_01..c1_08 đang có trong assets/data/phong/
Luật nào là BẮT BUỘC (hỏng = sơ đồ bị loại) / CHỈ BÁO (con số để thiết kế cân) ghi ở THIET_KE_MAN.md §7.
"""
import json
import math
import sys
from collections import deque

from phong_mau import ROOMS

W, H, TILE = 16, 26, 16
BLOCK_WALK = set("#~|oxzTMC")       # chặn đi bộ (vật thể vỡ được coi như còn nguyên: trường hợp xấu nhất)
BLOCK_BULLET = set("#oxz")          # chặn đạn hai phía
SLOW = set(",tn")                   # nước nông, bãi triều (khi dâng), lưới
HAZARD = set("^x")
SPAWN = set("sbh")
BORDER_OK = set("#~D")


def cell_center(c):
    return ((c[0] + 0.5) * TILE, (c[1] + 0.5) * TILE)


def tiles(rows):
    """Lưới ký tự -> lưới loại ô; điểm hiện quy về sàn, trừ `b` nằm trên nước (>= 2 ô kề là ~) thì là nước."""
    g = [list(r) for r in rows]
    for y in range(H):
        for x in range(W):
            ch = rows[y][x]
            if ch in "PshB":
                g[y][x] = "."
            elif ch == "b":
                n = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                        if 0 <= x + dx < W and 0 <= y + dy < H and rows[y + dy][x + dx] == "~")
                g[y][x] = "~" if n >= 2 else "."
            elif ch == "D":
                g[y][x] = "."
    return g


def walkable(g, x, y):
    return 0 <= x < W and 0 <= y < H and g[y][x] not in BLOCK_WALK


def bfs(g, start, ok):
    seen = {start}
    q = deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n not in seen and ok(*n):
                seen.add(n)
                q.append(n)
    return seen


def los(g, a, b):
    """Đường đạn thẳng giữa hai điểm px có bị ô chặn đạn cắt không (lấy mẫu mỗi 2 px)."""
    ax, ay = a
    bx, by = b
    d = math.hypot(bx - ax, by - ay)
    n = max(1, int(d / 2))
    for i in range(1, n):
        t = i / n
        x = int((ax + (bx - ax) * t) // TILE)
        y = int((ay + (by - ay) * t) // TILE)
        if g[y][x] in BLOCK_BULLET:
            return False
    return True


def circle_free(g, px, py, r):
    x0, x1 = int((px - r) // TILE), int((px + r) // TILE)
    y0, y1 = int((py - r) // TILE), int((py + r) // TILE)
    for cy in range(y0, y1 + 1):
        for cx in range(x0, x1 + 1):
            if not walkable(g, cx, cy):
                nx = min(max(px, cx * TILE), cx * TILE + TILE)
                ny = min(max(py, cy * TILE), cy * TILE + TILE)
                if (nx - px) ** 2 + (ny - py) ** 2 < r * r:
                    return False
    return True


def move_circle(g, px, py, mx, my, r):
    """Đi một bước rồi đẩy tròn ra khỏi ô chặn theo pháp tuyến từ điểm gần nhất (như Grid.move_circle: trượt dọc tường, quanh góc)."""
    nx, ny = px + mx, py + my
    for _ in range(4):
        pushed = False
        x0, x1 = int((nx - r) // TILE), int((nx + r) // TILE)
        y0, y1 = int((ny - r) // TILE), int((ny + r) // TILE)
        for cy in range(y0, y1 + 1):
            for cx in range(x0, x1 + 1):
                if walkable(g, cx, cy):
                    continue
                qx = min(max(nx, cx * TILE), cx * TILE + TILE)
                qy = min(max(ny, cy * TILE), cy * TILE + TILE)
                dx, dy = nx - qx, ny - qy
                d2 = dx * dx + dy * dy
                if d2 < r * r - 1e-6:
                    d = math.sqrt(d2)
                    if d < 1e-6:
                        return px, py
                    nx += dx / d * (r - d)
                    ny += dy / d * (r - d)
                    pushed = True
        if not pushed:
            break
    if not circle_free(g, nx, ny, r - 0.01):
        return px, py
    return nx, ny


def _rot(v, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def steer_reach(g, start, target, r=8.0, step=3.0, max_steps=700, side=1, need="cham"):
    """Mô phỏng AI lái thẳng hiện tại (AIKit.move_first_free: thử hướng tới người chơi, rồi lệch ±45°, ±90°, trượt theo tường).
    need='cham': tới trong 20 px; need='ban': có đường bắn và trong 140 px. Trả True nếu tới được."""
    px, py = start
    tx, ty = target
    for _ in range(max_steps):
        dx, dy = tx - px, ty - py
        dist = math.hypot(dx, dy)
        if need == "cham" and dist <= 20:
            return True
        if need == "ban" and dist <= 140 and los(g, (px, py), (tx, ty)):
            return True
        d = (dx / dist, dy / dist)
        moved = False
        for dv in (d, _rot(d, 45 * side), _rot(d, -45 * side), _rot(d, 90 * side), _rot(d, -90 * side)):
            nx, ny = move_circle(g, px, py, dv[0] * step, dv[1] * step, r)
            if ((nx - px) * dv[0] + (ny - py) * dv[1]) >= 0.5 * step:
                px, py = nx, ny
                moved = True
                break
        if not moved:
            return False
    return False


def flow_field(g, target):
    """Trường dòng BFS (đề xuất cho quái đi bộ, THIET_KE_MAN.md §7.3): khoảng cách theo ô tới ô người chơi."""
    dist = {target: 0}
    q = deque([target])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n not in dist and walkable(g, *n):
                dist[n] = dist[(x, y)] + 1
                q.append(n)
    return dist


def flow_reach(g, start, target, field, r=8.0, step=3.0, max_steps=700):
    """Quái đi theo trường dòng: nhắm tâm ô kề có khoảng cách nhỏ nhất (chéo chỉ khi hai ô cạnh đều đi được)."""
    px, py = start
    tx, ty = target
    for _ in range(max_steps):
        if math.hypot(tx - px, ty - py) <= 20:
            return True
        c = (int(px // TILE), int(py // TILE))
        best, goal = field.get(c, 1e9), None
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            n = (c[0] + dx, c[1] + dy)
            if dx and dy and not (walkable(g, c[0] + dx, c[1]) and walkable(g, c[0], c[1] + dy)):
                continue
            if field.get(n, 1e9) < best:
                best, goal = field[n], n
        if goal is None or best == 0:
            aim = (tx, ty)
        else:
            aim = cell_center(goal)
        dx, dy = aim[0] - px, aim[1] - py
        dd = math.hypot(dx, dy) or 1.0
        dv = (dx / dd, dy / dd)
        nx, ny = move_circle(g, px, py, dv[0] * step, dv[1] * step, r)
        if ((nx - px) * dv[0] + (ny - py) * dv[1]) < 0.3 * step:
            return False
        px, py = nx, ny
    return False


def check(room):
    rows = room["luoi"]
    res = []   # (khóa, bắt_buộc, đạt, chi tiết)

    def add(k, must, ok, info):
        res.append(dict(khoa=k, bat_buoc=must, dat=bool(ok), chi_tiet=info))

    size_ok = len(rows) == H and all(len(r) == W for r in rows)
    add("kich_thuoc", True, size_ok, f"{len(rows)} hàng × {len(rows[0])} cột")
    if not size_ok:
        return res
    border = [(x, 0) for x in range(W)] + [(x, H - 1) for x in range(W)] + \
             [(0, y) for y in range(H)] + [(W - 1, y) for y in range(H)]
    bad = [c for c in border if rows[c[1]][c[0]] not in BORDER_OK]
    add("vien", True, not bad, "viền chỉ gồm # ~ D" if not bad else f"ô viền lạ {bad[:4]}")
    doors = [x for x in range(W) if rows[0][x] == "D"]
    ps = [(x, y) for y in range(H) for x in range(W) if rows[y][x] == "P"]
    add("cua_P", True, len(doors) == 3 and doors[-1] - doors[0] == 2 and len(ps) == 1, f"cửa cột {doors}, P {ps}")
    P = ps[0]
    g = tiles(rows)

    # 1. Liên thông đi bộ từ P (vật vỡ được coi như còn nguyên)
    reach = bfs(g, P, lambda x, y: walkable(g, x, y))
    allw = {(x, y) for y in range(H) for x in range(W) if walkable(g, x, y)}
    door_below = [(x, 1) for x in doors]
    lost = allw - reach
    add("lien_thong", True, not lost and all(c in reach for c in door_below),
        f"{len(reach)}/{len(allw)} ô đi được tới từ P; cửa tới được" if not lost else f"ô bị cô lập: {sorted(lost)[:6]}")

    # 2. Điểm hiện
    sp = [(x, y, rows[y][x]) for y in range(H) for x in range(W) if rows[y][x] in SPAWN]
    pc = cell_center(P)
    near = [s for s in sp if math.dist(cell_center(s[:2]), pc) < 48]
    bad_s = [s for s in sp if s[2] == "s" and (g[s[1]][s[0]] != "." or rows[s[1]][s[0]] in HAZARD)]
    add("diem_hien", True, len(sp) >= 8 and not near and not bad_s,
        f"{sum(1 for s in sp if s[2]=='s')} s + {sum(1 for s in sp if s[2]=='b')} b; gần P < 48 px: {len(near)}")

    # 3. Quái to (hb 8): đi theo ô thuộc ít nhất một khối 2×2 đi được, từ mọi điểm s tới vùng P
    big = set()
    for y in range(H - 1):
        for x in range(W - 1):
            blk = [(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)]
            if all(walkable(g, *c) for c in blk):
                big.update(blk)
    big_reach = bfs(g, P, lambda x, y: (x, y) in big)
    s_bad = [s[:2] for s in sp if s[2] == "s" and tuple(s[:2]) not in big_reach]
    add("quai_to_di_duoc", True, not s_bad, "mọi điểm s có lối ≥ 2 ô tới P" if not s_bad else f"điểm s kẹt: {s_bad}")

    # 4. Ngõ cụt và khe 1 ô (góc chết)
    dead, pinch = [], []
    for (x, y) in allw:
        nb = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if walkable(g, x + dx, y + dy))
        if nb <= 1 and y > 1:
            dead.append((x, y))
        lr = not walkable(g, x - 1, y) and not walkable(g, x + 1, y)
        ud = not walkable(g, x, y - 1) and not walkable(g, x, y + 1)
        if (lr or ud) and y > 0:
            pinch.append((x, y))
    add("goc_chet", True, not dead and not pinch,
        "không ngõ cụt, không khe 1 ô" if not (dead or pinch) else f"ngõ cụt {sorted(dead)[:4]} khe {sorted(pinch)[:4]}")

    # 5. Bãi né: số ô góc trên-trái của khối 5×5 sạch (đi được, không gai, không chậm) ngoài vùng vào phòng (hàng < 19)
    open5 = 0
    for y in range(1, 19 - 4):
        for x in range(1, W - 5):
            if all(g[y + j][x + i] == "." for j in range(5) for i in range(5)):
                open5 += 1
    add("bai_ne", True, open5 >= 1, f"{open5} khối 5×5 sạch ở nửa trận")

    # 6. Vùng vào phòng: 5×3 quanh P sạch, không vật nổ trong 3 ô
    safe = all(g[y][x] == "." for y in range(P[1] - 2, P[1] + 1) for x in range(P[0] - 2, P[0] + 3))
    xs = [(x, y) for y in range(H) for x in range(W) if rows[y][x] == "x"]
    x_near = [c for c in xs if math.dist(c, P) < 4]
    add("vung_vao", True, safe and not x_near, "5×3 quanh P sạch; vò nổ cách P ≥ 4 ô" if safe and not x_near else f"vật nổ gần P {x_near}")

    # 7. Chỉ báo: che chắn, đường bắn đầu phòng, tỉ lệ ô chậm, quái lái thẳng
    interior_block = {(x, y) for y in range(1, H - 1) for x in range(1, W - 1) if g[y][x] in BLOCK_BULLET}
    cover = sum(1 for (x, y) in allw if any((x + i, y + j) in interior_block for i in range(-2, 3) for j in range(-2, 3)))
    cover_pct = round(100 * cover / max(1, len(allw)))
    add("che_chan", False, 25 <= cover_pct <= 80, f"{cover_pct}% ô đi được có vật chặn đạn trong 2 ô (đích 25–80%)")
    s_los = [s for s in sp if los(g, cell_center(s[:2]), pc)]
    los_pct = round(100 * len(s_los) / max(1, len(sp)))
    add("ban_thang_dau_phong", False, los_pct <= 75, f"{los_pct}% điểm hiện nhìn thẳng thấy P lúc vào (đích ≤ 75%)")
    slow = sum(1 for (x, y) in allw if rows[y][x] in SLOW)
    slow_pct = round(100 * slow / max(1, len(allw)))
    add("o_cham", False, slow_pct <= 35, f"{slow_pct}% sàn có thể làm chậm (đích ≤ 35%)")

    # Lái thẳng: mỗi điểm s × mẫu vị trí người chơi (mỗi 3 ô một mẫu, chỉ ô sạch)
    targets = [(x, y) for (x, y) in sorted(allw) if x % 3 == 1 and y % 3 == 1 and g[y][x] == "."]
    sg = [s[:2] for s in sp if s[2] == "s"]
    fail_m = fail_b = fail_f = tot = 0
    fields = {t: flow_field(g, t) for t in targets}
    for s in sg:
        for t in targets:
            tot += 1
            if not flow_reach(g, cell_center(s), cell_center(t), fields[t]):
                fail_f += 1
            a, b = cell_center(s), cell_center(t)
            if not (steer_reach(g, a, b, side=1) or steer_reach(g, a, b, side=-1)):
                fail_m += 1
            if not (steer_reach(g, a, b, side=1, need="ban") or steer_reach(g, a, b, side=-1, need="ban")):
                fail_b += 1
    km = round(100 * fail_m / max(1, tot), 1)
    kb = round(100 * fail_b / max(1, tot), 1)
    add("lai_thang_cham", False, km <= 2, f"AI lái thẳng hiện tại: {km}% cặp (điểm s, chỗ người chơi) quái cận chiến KHÔNG tới được")
    add("lai_thang_ban", False, kb <= 2, f"AI lái thẳng hiện tại: {kb}% cặp quái bắn không tìm được đường bắn")
    kf = round(100 * fail_f / max(1, tot), 1)
    add("truong_dong", True, kf == 0, f"Quái đi bộ theo trường dòng BFS (đề xuất): {kf}% cặp không tới được")
    return res


def rooms_hien_tai():
    """Sơ đồ chương 1 đang có trong assets/data/phong/ (để so mốc)."""
    import glob
    import os
    here = os.path.dirname(os.path.abspath(__file__))
    out = []
    for f in sorted(glob.glob(os.path.join(here, "../../../assets/data/phong/c1_0*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        out.append(dict(id=d["id"], luoi=d["luoi"]))
    return out


def main():
    out = {}
    for r in (rooms_hien_tai() if "--hien-tai" in sys.argv else ROOMS):
        out[r["id"]] = check(r)
    if "--json" in sys.argv:
        print(json.dumps(out, ensure_ascii=False, indent=1))
        return
    for rid, res in out.items():
        bad = [x for x in res if x["bat_buoc"] and not x["dat"]]
        print(f"== {rid}: {'ĐẠT' if not bad else 'HỎNG'}")
        for x in res:
            mark = "OK " if x["dat"] else ("XX " if x["bat_buoc"] else "!! ")
            print(f"   {mark}{x['khoa']:<22} {x['chi_tiet']}")


if __name__ == "__main__":
    main()
