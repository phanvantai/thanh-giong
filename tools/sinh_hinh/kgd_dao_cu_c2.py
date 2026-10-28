#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Đạo cụ cảnh CHƯƠNG 2 kiểu khắc gỗ (luồng D2; docs/03 §4, docs/06 §2 nhóm "Chương 2 Long Biên", THIET_KE_MAN §4.3):
làng Long Biên đêm và hang cáo — bụi tre, cổng làng tre mái thuyền treo đèn dầu đất nung, hàng rào tre thưa `|`, cỏ lau `^`, măng đá `^` (hang),
gốc đa, tường đình đổ, mái ngói vỡ, ổ rơm, lửa cáo trang trí, cầu tre, cầu dây đứt, trăng phản mặt nước, vết chân cáo chín ngón,
cành tre tiền cảnh, đạo cụ bẹp rải sàn (tre đổ, bó rơm, mảnh gốm).

Cùng quy ước kgd_dao_cu: vẽ lên `tr` (kg_khac.Tranh) tại toạ độ px texture; `k` = px texture / px logic (4); (cx, cy) = giữa
CHÂN vật. Vật CÓ LUẬT (chặn, gây hại) có viền mực + bóng gạch; trang trí thuần không viền khép, in mờ (THIET_KE_MAN §3.3–3.5).
Không thêm màu mới (06 §0.1 luật bản sắc): tre = giấy ố + mực, đèn lồng = son + nghệ, lửa cáo trang trí = chàm nhạt + trắng điệp
(THIET_KE_MAN §4.3: lửa ma trơi trang trí xanh nhạt, KHÔNG xanh chanh của đạn).
"""
from __future__ import annotations

import math
import random

from kg_hinh import Hinh, bong_dat
from kg_khac import Bien, khoi_tron, muot, tron
from kg_mau import CHAM_NHAT, GIAY, GIAY_TOI, MUC, NGHE, NGHE_NHAT, SON, SON_NHAT, TRANG

from kgd_dao_cu import _bb, bong_gach, coc_tre


# ---------------------------------------------------------------- mảnh dùng chung

def _la_tre(H, x, y, goc, dai=7.0, rong=1.25):
    """Một lá tre mực (thuôn hai đầu, hơi cong)."""
    c, s = math.cos(goc), math.sin(goc)
    pts = [(x + c * dai * t - s * 0.8 * math.sin(math.pi * t), y + s * dai * t + c * 0.8 * math.sin(math.pi * t)) for t in (0, 0.33, 0.66, 1.0)]
    H.net(pts, 0, wfn=lambda u: rong * math.sin(math.pi * min(1.0, u * 1.08)) ** 0.7 + 0.12, muot_n=2)


def _chum_la(H, x, y, rnd, n=5, huong=-math.pi / 2, toa=1.3, dai=7.0):
    for _ in range(n):
        _la_tre(H, x, y, huong + rnd.uniform(-toa, toa), dai * rnd.uniform(0.75, 1.15), rnd.uniform(1.0, 1.4))


def den_long(H, x, y, co=1.0):
    """Đèn lồng son treo dây (tâm thân đèn ở (x, y) cục bộ): vành mực trên/dưới, lõi nghệ, tua."""
    H.net([(x, y - 5.5 * co), (x, y - 9 * co)], 0.45)
    H.phan(muot([(x - 3.2 * co, y - 3.6 * co), (x + 3.2 * co, y - 3.6 * co), (x + 3.9 * co, y), (x + 3.2 * co, y + 3.6 * co),
                 (x - 3.2 * co, y + 3.6 * co), (x - 3.9 * co, y)], 2, kin=True), SON, vien=0.7)
    H.nen(tron(x - 0.4 * co, y - 0.2 * co, 1.7 * co, 2.2 * co, n=10), NGHE)
    H.khoi([(x - 2.2 * co, y - 3.6 * co), (x + 2.2 * co, y - 3.6 * co), (x + 1.8 * co, y - 5.2 * co), (x - 1.8 * co, y - 5.2 * co)])
    H.khoi([(x - 2.0 * co, y + 3.4 * co), (x + 2.0 * co, y + 3.4 * co), (x + 1.6 * co, y + 4.8 * co), (x - 1.6 * co, y + 4.8 * co)])
    H.net([(x, y + 4.8 * co), (x + 0.3, y + 8 * co)], 0.5, 0.2)
    H.sang([(x - 2.2 * co, y - 1.6 * co), (x - 2.4 * co, y + 1.2 * co)], 0.45, 0.2)


def _than_tre(H, x, y0, cao, rong=2.4, nghieng=0.0):
    """Thân tre dựng: mảng giấy ố viền mực, đốt mực, nét đục sáng một bên."""
    x1 = x + nghieng
    P = [(x - rong / 2, y0), (x + rong / 2, y0), (x1 + rong * 0.4, y0 - cao), (x1 - rong * 0.4, y0 - cao)]
    H.phan(P, GIAY_TOI, vien=0.55)
    n = max(2, int(cao / 7))
    for i in range(1, n + 1):
        t = i / (n + 0.4)
        xx = x + nghieng * t
        H.net([(xx - rong * 0.55, y0 - cao * t), (xx + rong * 0.55, y0 - cao * t + 0.3)], 0.55)
    H.gach(P, khoang=0.9, day=0.35, tu=0.55)


# ---------------------------------------------------------------- khối chặn (ô `#`)

def bui_tre(tr, cx, cy, rong_u, k=4.0, seed=0, vai=False, cao=1.0):
    """Bụi tre đêm phủ một cụm ô `#` (chặn đi + chặn đạn): gò đất gốc tre, 5–9 thân tre cao thấp, chùm lá mực ở ngọn, măng
    và bẹ khô dưới gốc. vai=True: buộc dải vải son (bụi tre già cụt ngọn, c2_02). (cx, cy) = giữa đáy cụm ô; rong_u px logic."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 18, 9), (-w2 + 12, 10)]), khoang=7, day=2.4, a=0.7, seed=seed)
    H = Hinh(T, 0.85, seed)
    n = max(4, int(rong_u / 6.0))     # duyệt mỹ thuật 28/10 mục 6: thưa ~30% (trước rong_u / 4,2) — mỗi bụi một khối bóng rõ
    than = []
    for i in range(n):
        x = -w2 + 2.5 + (rong_u - 5) * (i + rnd.uniform(-0.25, 0.25)) / max(1, n - 1)
        h = rnd.uniform(26, 40) * cao * (0.62 if vai and abs(x) < w2 * 0.45 else 1.0)
        than.append((x, h, rnd.uniform(-5, 5), rnd.uniform(2.0, 2.8)))
    # thân sau (cao) trước, thân trước (thấp) sau
    for (x, h, ng, r) in sorted(than, key=lambda t: -t[1]):
        _than_tre(H, x, -1.0, h, r, ng)
    for (x, h, ng, r) in than:
        _chum_la(H, x + ng, -1.0 - h, rnd, n=rnd.randint(4, 7), huong=-math.pi / 2 + ng * 0.06, toa=1.5, dai=8.0)
        if rnd.random() < 0.5:
            _chum_la(H, x + ng * 0.6, -1.0 - h * 0.6, rnd, n=3, huong=-math.pi / 2 + (1.0 if ng > 0 else -1.0), toa=0.6, dai=6.5)
    # gò gốc
    go = muot([(-w2 - 1.5, 1.5), (-w2 + 1, -3.5), (-w2 * 0.3, -5.0), (w2 * 0.4, -4.6), (w2 - 0.5, -3.0), (w2 + 1.5, 1.5)], 3, kin=True)
    H.phan(go, GIAY_TOI, vien=0.8)
    H.gach(go, khoang=1.0, day=0.4, tu=0.45)
    for i in range(int(rong_u / 6)):
        x = -w2 + 3 + i * 6 + rnd.uniform(-1, 1)
        H.khac([(x, -3.8), (x + rnd.uniform(-1.5, 1.5), 0.5)], 0.4)
    for _ in range(2):    # măng
        x = rnd.uniform(-w2 + 2, w2 - 2)
        H.phan([(x - 1.4, -2.5), (x + 1.4, -2.5), (x + 0.2, -9.5)], NGHE_NHAT, vien=0.55)
    if vai:
        x = rnd.choice(than)[0]
        y = -14.0
        H.phan([(x - 2.0, y - 1.0), (x + 2.2, y - 1.4), (x + 2.2, y + 0.6), (x - 2.0, y + 1.0)], SON, vien=0.5)
        H.phan([(x + 1.8, y - 0.6), (x + 9.5, y + 3.0), (x + 8.0, y + 5.0), (x + 1.6, y + 0.8)], SON, vien=0.5)
    H.in_len(tr)


def den_dau(H, x, y, co=1.0):
    """Đèn dầu ĐẤT NUNG treo dây (thời Hùng Vương — thay đèn lồng giấy): ba dây quang buộc vào vành, bát gốm son nhạt khắc vạch,
    ngọn lửa nghệ lõi trắng điệp trên miệng bát. (x, y) = tâm miệng bát (cục bộ)."""
    for dx in (-2.6, 0.0, 2.6):
        H.net([(x + dx * co, y - 0.3 * co), (x, y - 9.5 * co)], 0.35)
    H.net([(x, y - 9.5 * co), (x, y - 12.5 * co)], 0.45)
    bat = muot([(x - 3.4 * co, y - 0.6 * co), (x + 3.4 * co, y - 0.6 * co), (x + 2.6 * co, y + 2.2 * co), (x + 1.0 * co, y + 3.3 * co),
                (x - 1.0 * co, y + 3.3 * co), (x - 2.6 * co, y + 2.2 * co)], 2, kin=True)
    H.phan(bat, SON_NHAT, vien=0.6)
    for i in range(4):
        xx = x + (-1.8 + i * 1.2) * co
        H.khac([(xx, y + 0.4 * co), (xx + 0.1, y + 2.2 * co)], 0.25, het=True)
    lua = muot([(x - 1.5 * co, y - 0.7 * co), (x - 0.9 * co, y - 3.4 * co), (x + 0.2 * co, y - 6.0 * co), (x + 0.9 * co, y - 3.0 * co),
                (x + 1.5 * co, y - 0.7 * co)], 2, kin=True)
    H.phan(lua, NGHE, vien=0.4)
    H.sang_poly(muot([(x - 0.6 * co, -0.8 * co + y), (x + 0.1 * co, y - 3.6 * co), (x + 0.6 * co, y - 0.8 * co)], 2, kin=True))


def cong_lang(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Cổng làng tre trên bờ đất (khối `#`) kiểu ĐÔNG SƠN (duyệt mỹ thuật 28/10 mục 3, 06 §4.6): hai cột tre đôi, hai xà ngang CHỈ NẰM
    GIỮA hai cột (buộc lạt, không chìa ngoài cột — tránh hình torii), mái thuyền yên ngựa nóc võng hai đầu hồi vút có đầu chim (cùng hàm
    mái nhà sàn của tranh t3/t4, kgd_man.mai_yen_ngua), đèn dầu đất nung treo dây giữa xà. Trả toạ độ px tâm đèn (quầng in vòng)."""
    from kgd_man import mai_yen_ngua      # nhập trễ: kgd_man nhập kgd_canh / kgd_dao_cu
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 20, 10), (-w2 + 14, 11)]), seed=seed)
    H = Hinh(T, 0.85, seed)
    # bờ đất + rào tre thấp hai bên
    bo = muot([(-w2 - 1, 1.5), (-w2, -4.5), (w2, -4.5), (w2 + 1, 1.5)], 2, kin=True)
    H.phan(bo, GIAY_TOI, vien=0.8)
    H.gach(bo, khoang=1.0, day=0.4, tu=0.4)
    for i in range(int(rong_u / 3.4)):
        x = -w2 + 1.6 + i * 3.4
        if abs(x) < w2 * 0.42:
            continue
        coc_tre(H, x, -3.5, -13 - rnd.uniform(0, 3), nghieng=rnd.uniform(-0.6, 0.6), rong=1.5)
    H.net([(-w2 + 0.5, -9.5), (-w2 * 0.42, -10.5)], 0.9)
    H.net([(w2 * 0.42, -10.5), (w2 - 0.5, -9.5)], 0.9)
    # cột cổng (đôi), mép trong cột
    cot = w2 * 0.42
    trong = cot - 1.3 - 1.3          # mép trong của cột chính
    for s in (-1, 1):
        coc_tre(H, s * cot - 1.3 * s, -3.5, -36, nghieng=0.0, rong=2.6)
        coc_tre(H, s * cot + 1.5 * s, -3.5, -33, nghieng=0.0, rong=2.2)
    # xà CHỈ giữa hai cột + lạt buộc (vòng lạt ôm mép cột, không thò ra ngoài)
    for y in (-29.5, -24.5):
        H.phan([(-trong, y - 1.1), (trong, y - 1.3), (trong, y + 0.9), (-trong, y + 1.1)], GIAY_TOI, vien=0.6)
        for s in (-1, 1):
            H.phan([(s * trong - 1.6 * s, y - 1.8), (s * trong + 0.4 * s, y - 1.8), (s * trong + 0.4 * s, y + 1.6), (s * trong - 1.6 * s, y + 1.6)],
                   NGHE, vien=0.35)
    # mái thuyền Đông Sơn trên đầu cột: nóc võng, hai đầu hồi vút, đầu chim; lợp rơm (nghệ nhạt) như nhà sàn tranh t3/t4
    mai_yen_ngua(H, -cot - 3.0, cot + 3.0, -34.5, 9.0, vuot=5.5)     # khối mực đục sọc lợp trắng — y như mái nhà sàn tranh t3/t4
    den_dau(H, 0.0, -17.5, 1.15)
    H.in_len(tr)
    return T(0.0, -19.0)


def goc_da(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Gốc đa già (khối `#`): thân to nhiều múi, rễ phụ buông, rễ nổi bò ra đất, tán mực cắt ở mép trên."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 24, 12), (-w2 + 14, 13)]), seed=seed)
    H = Hinh(T, 0.9, seed)
    # rễ nổi
    for s in (-1, 1):
        for j in range(2):
            x0 = s * w2 * (0.3 + 0.25 * j)
            H.phan(muot([(x0 - 2, -3), (x0 + s * (w2 * 0.5 + 3), 0.5), (x0 + s * (w2 * 0.55 + 4), 1.8), (x0 + 2, -1)], 2, kin=True), GIAY_TOI,
                   vien=0.6)
    than = muot([(-w2 * 0.62, 0.5), (-w2 * 0.5, -14), (-w2 * 0.38, -30), (-w2 * 0.55, -40), (w2 * 0.55, -40), (w2 * 0.4, -30), (w2 * 0.5, -14),
                 (w2 * 0.66, 0.5)], 3, kin=True)
    H.phan(than, GIAY_TOI, vien=0.95)
    for i in range(6):     # múi thân
        x = -w2 * 0.45 + i * w2 * 0.18
        H.net([(x, -1.0), (x + rnd.uniform(-1.5, 1.5), -18), (x + rnd.uniform(-2, 2), -38)], 0.55, 0.3, muot_n=2)
    H.gach(than, khoang=0.9, day=0.42, tu=0.5)
    # hốc cây
    H.khoi(muot(tron(-w2 * 0.12, -15, 2.6, 4.0, n=10), 2, kin=True))
    # tán (mực đặc, đục lá)
    tan = muot(khoi_tron(0, -46, w2 * 1.05, 10, 12, 0.3, seed), 3, kin=True)
    H.khoi(tan)
    for _ in range(26):
        x, y = rnd.uniform(-w2 * 0.9, w2 * 0.9), -46 + rnd.uniform(-7, 6)
        a = rnd.uniform(0, 6.28)
        H.khac([(x, y), (x + math.cos(a) * 2.6, y + math.sin(a) * 1.6)], 0.5, 0.2)
    # rễ phụ buông
    for i in range(7):
        x = -w2 * 0.85 + i * w2 * 0.28 + rnd.uniform(-1, 1)
        H.net([(x, -38), (x + rnd.uniform(-1, 1), -38 + rnd.uniform(12, 26))], 0.45, 0.2)
    H.in_len(tr)


def tuong_dinh(tr, cx, cy, rong_u, cao_u, k=4.0, seed=0, ngoi=True):
    """Tường đình làng đổ (khối `#`): tường trát vữa bong lộ gạch, mép trên gãy, hàng ngói âm dương còn sót, chân bệ đá."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 22, 11), (-w2 + 12, 12)]), seed=seed)
    H = Hinh(T, 0.9, seed)
    H.phan([(-w2 - 1, 1.5), (w2 + 1, 1.5), (w2 + 0.5, -3.0), (-w2 - 0.5, -3.0)], GIAY_TOI)
    dinh = [(-w2, -3.0)]
    n = 7
    for i in range(n + 1):
        x = -w2 + rong_u * i / n
        y = -cao_u + (rnd.uniform(0, 9) if 0 < i < n else rnd.uniform(0, 3))
        dinh.append((x, y))
    dinh.append((w2, -3.0))
    H.phan(dinh, GIAY, vien=0.95)
    # mảng vữa bong lộ gạch
    for _ in range(3):
        x, y = rnd.uniform(-w2 * 0.7, w2 * 0.7), rnd.uniform(-cao_u * 0.7, -cao_u * 0.25)
        P = muot(khoi_tron(x, y, rnd.uniform(4, 6.5), rnd.uniform(3, 4.5), 8, 0.35, rnd.randint(0, 99)), 2, kin=True)
        H.phan(P, SON_NHAT, vien=0.5)
        for r in range(3):
            yy = y - 3 + r * 2.6
            H.net([(x - 5, yy), (x + 5, yy)], 0.3)
    H.gach(dinh, khoang=1.0, day=0.4, tu=0.62)
    for _ in range(4):     # vết nứt
        x = rnd.uniform(-w2 * 0.8, w2 * 0.8)
        H.net([(x, -cao_u * 0.85), (x + rnd.uniform(-3, 3), -cao_u * 0.55), (x + rnd.uniform(-3, 3), -cao_u * 0.3)], 0.45, 0.2)
    if ngoi:
        # hàng ngói sót trên mép tường (âm dương: vòng cung mực + vạch đục)
        x = -w2 + 2
        while x < w2 * 0.3:
            y = -cao_u + 1.5 + rnd.uniform(-1, 1)
            H.phan(muot([(x - 2.4, y + 1.5), (x - 2.0, y - 1.2), (x + 2.0, y - 1.2), (x + 2.4, y + 1.5)], 2, kin=True), SON_NHAT, vien=0.6)
            H.khac([(x - 1.2, y), (x + 1.2, y)], 0.3)
            x += 4.6
    H.in_len(tr)


def mai_ngoi(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Đống mái ngói vỡ (khối `#`): kèo gỗ gãy chéo, lớp ngói vảy cá trượt xuống, mảnh vỡ dưới chân."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    bong_gach(tr, T.ds([(-w2, -2), (w2, -2), (w2 + 18, 9), (-w2 + 12, 10)]), seed=seed)
    H = Hinh(T, 0.9, seed)
    mai = muot([(-w2 - 1, 1), (-w2 * 0.6, -16), (w2 * 0.2, -22), (w2 + 1, -8), (w2 + 1, 1)], 2, kin=True)
    H.phan(mai, SON_NHAT, vien=0.95)
    for r in range(6):      # vảy ngói
        y = -2 - r * 3.4
        for i in range(int(rong_u / 4) + 1):
            x = -w2 + i * 4 + (2 if r % 2 else 0)
            H.net([(x - 1.9, y), (x, y + 1.6), (x + 1.9, y)], 0.4, 0.4)
    H.gach(mai, khoang=0.95, day=0.42, tu=0.5)
    for s in (-1, 1):       # kèo gãy
        H.phan([(s * w2 * 0.3 - 1.2, -6), (s * w2 * 0.3 + 1.2, -6), (s * w2 * 0.7 + 1.2, -26), (s * w2 * 0.7 - 1.0, -26.5)], GIAY_TOI, vien=0.6)
    for _ in range(5):
        x = rnd.uniform(-w2, w2)
        H.phan(tron(x, rnd.uniform(-1, 1.5), rnd.uniform(1.5, 2.6), 1.1, n=6, goc=rnd.uniform(0, 3)), SON_NHAT, vien=0.45)
    H.in_len(tr)


def o_rom(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Ổ rơm cáo trên bệ đá thấp (khối `#`): vành rơm nghệ nhạt nét mực rối, lòng tối, xương gà trắng."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    H = Hinh(T, 0.8, seed)
    o = muot(khoi_tron(0, -9, w2 * 0.92, 7.5, 12, 0.2, seed), 3, kin=True)
    H.phan(o, NGHE_NHAT, vien=0.85)
    H.khoi(muot(khoi_tron(0, -10, w2 * 0.55, 3.8, 10, 0.2, seed + 1), 2, kin=True))
    for _ in range(40):
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(0.6, 0.95)
        x, y = math.cos(a) * w2 * 0.92 * r, -9 + math.sin(a) * 7.5 * r
        b = a + rnd.uniform(1.0, 2.0)
        H.net([(x, y), (x + math.cos(b) * 3.5, y + math.sin(b) * 2.2)], 0.3, 0.2)
    for _ in range(3):
        x, y = rnd.uniform(-w2 * 0.4, w2 * 0.4), -10 + rnd.uniform(-1.5, 1.5)
        a = rnd.uniform(-0.6, 0.6)
        dx, dy = math.cos(a) * 3.0, math.sin(a) * 3.0
        H.sang([(x - dx, y - dy), (x + dx, y + dy)], 0.7)
        H.sang_poly(tron(x - dx, y - dy, 0.8, 0.8, n=6))
        H.sang_poly(tron(x + dx, y + dy, 0.8, 0.8, n=6))
    H.in_len(tr)


def lua_ma(tr, cx, cy, k=4.0, seed=0, co=1.0):
    """Lửa cáo / ma trơi TRANG TRÍ (đỉnh cột, đầm): ba lưỡi lửa chàm nhạt viền mực, lõi trắng điệp — nướng tĩnh, không nhấp,
    không trùng màu đạn (THIET_KE_MAN §4.3). (cx, cy) = chân lửa."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.6, seed)
    for j, (dx, h) in enumerate(((-2.6, 7.5), (0.0, 11.0), (2.8, 8.0))):
        x = dx * co
        hh = h * co * rnd.uniform(0.9, 1.1)
        P = muot([(x - 2.0 * co, 0), (x - 1.6 * co, -hh * 0.5), (x + rnd.uniform(-1, 1), -hh), (x + 1.6 * co, -hh * 0.45), (x + 2.0 * co, 0)], 3,
                 kin=True)
        H.phan(P, CHAM_NHAT, vien=0.55)
    H.sang_poly(muot([(-1.2 * co, 0), (-0.8 * co, -4.5 * co), (0.3, -7.0 * co), (1.0 * co, -4.0 * co), (1.2 * co, 0)], 2, kin=True))
    H.in_len(tr)


def thach_nhu_rong(tr, cx, cy, k=4.0, seed=0, rong=1.0):
    """Măng đá hang chương 2 KHOÉT TRONG (duyệt mỹ thuật 28/10 mục 6: khối đen đặc che mất quái): chân măng mực đặc (1/4 dưới), thân là
    viền mực dày + ruột giấy ố gạch thưa, vân dọc đục — đọc rõ là đá nhọn mà nhẹ hình, quái đứng sau không bị nuốt (nhìn xuyên của F
    vẫn vẽ bản sao viền ngà khi bị che ≥ 30%). cy = chân. Cùng ba măng, cùng cỡ như kgd_dao_cu.thach_nhu (chương 1 giữ nguyên)."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-12 * rong, 0), (12 * rong, 0), (24, 8), (0, 9)]))
    H = Hinh(T, 0.9, seed)
    for j, (dx, h, w) in enumerate(((-6, 26, 6), (3, 34, 7), (10, 18, 5))):
        x = dx * rong
        P = muot([(x - w, 0), (x - w * 0.6, -h * 0.5), (x - 1.2, -h), (x + 1.2, -h), (x + w * 0.6, -h * 0.5), (x + w, 0)], 3, kin=True)
        H.phan(P, GIAY_TOI, vien=1.1)
        H.gach(P, khoang=1.5, day=0.35, tu=0.45)
        chan = muot([(x - w, 0), (x - w * 0.85, -h * 0.22), (x + w * 0.85, -h * 0.25), (x + w, 0)], 2, kin=True)
        H.khoi(chan)
        for i in range(2):
            xx = x + rnd.uniform(-w * 0.4, w * 0.4)
            H.net([(xx, -h * rnd.uniform(0.45, 0.7)), (xx + rnd.uniform(-0.8, 0.8), -h * 0.24)], 0.45, 0.2)
        H.sang([(x - w * 0.45, -h * 0.3), (x - 0.8, -h * 0.85)], 0.5, 0.2)
    H.in_len(tr)


def be_da(tr, cx, cy, rong_u, k=4.0, seed=0):
    """Bệ đá ổ Hồ Tinh (khối `#`, c2_tru): xương người + áo lông chim trắng vương trên mặt bệ, hai nhũ đá nhỏ."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    w2 = rong_u / 2
    H = Hinh(T, 0.8, seed)
    # áo lông chim trắng
    ao = muot([(-w2 * 0.5, -16), (-w2 * 0.1, -20), (w2 * 0.25, -17), (w2 * 0.15, -11.5), (-w2 * 0.4, -12.5)], 2, kin=True)
    H.phan(ao, GIAY, vien=0.6)
    for i in range(7):
        x = -w2 * 0.42 + i * w2 * 0.1
        H.net([(x, -18.5 + abs(i - 3) * 0.4), (x + 1.2, -12.5)], 0.3, 0.2)
    # xương
    for _ in range(4):
        x, y = rnd.uniform(w2 * 0.2, w2 * 0.8), -12 - rnd.uniform(0, 5)
        a = rnd.uniform(-0.8, 0.8)
        dx, dy = math.cos(a) * 3.2, math.sin(a) * 1.8
        H.sang([(x - dx, y - dy), (x + dx, y + dy)], 0.75)
        H.sang_poly(tron(x - dx, y - dy, 0.9, 0.9, n=6))
        H.sang_poly(tron(x + dx, y + dy, 0.9, 0.9, n=6))
    H.sang_poly(muot(khoi_tron(-w2 * 0.75, -13.5, 2.4, 2.0, 8, 0.15, seed), 2, kin=True))   # sọ
    H.khoi(tron(-w2 * 0.75 - 0.8, -13.8, 0.5, 0.6, n=6))
    H.khoi(tron(-w2 * 0.75 + 0.8, -13.8, 0.5, 0.6, n=6))
    H.in_len(tr)


# ---------------------------------------------------------------- ô luật (`|`, `^`)

def rao_tre(tr, cx, cy, k=4.0, seed=0, trai=False, phai=False):
    """Hàng rào tre đan THƯA `|` (chặn đi, KHÔNG chặn đạn — THIET_KE_MAN §3.3: thấp, mảnh, nhìn xuyên): 2 cọc tre, 2 nẹp ngang
    nối sang ô rào kề (trai/phai), lạt buộc nghệ. (cx, cy) = giữa đáy ô."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-7, 0), (7, 0), (16, 8), (2, 9)]), khoang=6, day=2.0, a=0.55)
    bong_dat(tr, cx, cy, 8 * k, 2.2 * k, a=0.25)
    H = Hinh(T, 0.8, seed)
    x0 = -8.0 if trai else -5.5
    x1 = 8.0 if phai else 5.5
    for y in (-14.0, -7.5):
        H.phan([(x0, y - 0.9), (x1, y - 1.1), (x1, y + 0.8), (x0, y + 1.0)], GIAY_TOI, vien=0.5)
    for x in (-3.4, 3.2):
        coc_tre(H, x, 0.5, -19 - rnd.uniform(0, 3), nghieng=rnd.uniform(-0.8, 0.8), rong=2.0)
        H.phan([(x - 1.4, -15.3), (x + 1.4, -15.3), (x + 1.4, -13.0), (x - 1.4, -13.0)], NGHE, vien=0.35)
    H.in_len(tr)


def bui_lau(tr, cx, cy, k=4.0, seed=0):
    """Cỏ lau gai `^` (gây hại — có viền, nhọn đọc được): 7–9 lá lau sắc mực xòe, 2–3 bông lau trắng điệp."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_dat(tr, cx, cy, 7 * k, 2.2 * k, a=0.3)
    H = Hinh(T, 0.7, seed)
    for i in range(rnd.randint(7, 9)):
        a = -math.pi / 2 + rnd.uniform(-0.95, 0.95)
        L = rnd.uniform(8, 13)
        x0 = rnd.uniform(-3, 3)
        q = (x0 + math.cos(a) * L, -0.5 + math.sin(a) * L)
        m = ((x0 + q[0]) / 2 + rnd.uniform(-1, 1), (q[1] - 0.5) / 2)
        H.net([(x0, -0.5), m, q], 0, wfn=lambda u: 1.3 * (1 - u) + 0.1)
    for j in range(rnd.randint(2, 3)):
        x = rnd.uniform(-3, 3)
        h = rnd.uniform(13, 17)
        H.net([(x, -1), (x + rnd.uniform(-1.5, 1.5), -h)], 0.45, 0.3)
        bong = muot([(x - 1.3, -h + 1), (x - 1.6, -h - 3), (x + rnd.uniform(-1, 1), -h - 6.5), (x + 1.6, -h - 3), (x + 1.3, -h + 1)], 2, kin=True)
        H.phan(bong, GIAY, vien=0.45)
    H.in_len(tr)


def mang_da(tr, cx, cy, k=4.0, seed=0):
    """Măng đá nhọn `^` (hang; gây hại): 2–3 chóp đá mực nhọn, vân đục dọc, đỉnh trắng."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    bong_gach(tr, T.ds([(-6, 0), (6, 0), (12, 6), (2, 7)]), khoang=6, day=2.0, a=0.55)
    H = Hinh(T, 0.8, seed)
    for dx in sorted(rnd.sample([-4.0, -1.0, 2.0, 4.5], rnd.randint(2, 3))):
        h = rnd.uniform(7, 12)
        w = rnd.uniform(2.0, 3.0)
        P = [(dx - w, 0.5), (dx - 0.4, -h), (dx + 0.4, -h), (dx + w, 0.5)]
        H.phan(P, GIAY_TOI, vien=0.65)
        H.gach(P, khoang=0.8, day=0.4, tu=0.45)
        H.sang([(dx - 0.2, -h + 0.5), (dx - w * 0.4, -h * 0.4)], 0.35, 0.15)
    H.in_len(tr)


# ---------------------------------------------------------------- bẹp (sàn, nước) — không viền khép

def cau_tre(tr, x0, y0, x1, y1, k=4.0, seed=0, den=False, bo_tren=True):
    """Cầu tre bắc NGANG qua lạch (ô `.` giữa hai bờ): sàn bó cây tre dọc nhịp cầu, nẹp ngang buộc lạt, cọc chân hai đầu,
    tay vịn tre một bên (trên). den=True: treo đèn lồng ở giữa tay vịn. Trả toạ độ px tâm đèn (hoặc None)."""
    rnd = random.Random(seed)
    T = Bien(x0, y0, 1.0)
    H = Hinh(T, 0.0, seed)
    w, h = x1 - x0, y1 - y0
    sy0, sy1 = h * 0.18, h * 0.82
    # sàn: các cây tre chạy theo nhịp (ngang)
    n = 7
    for i in range(n):
        y = sy0 + (sy1 - sy0) * (i + 0.5) / n
        r = (sy1 - sy0) / n * 0.46
        P = [(2, y - r), (w - 2, y - r + rnd.uniform(-1, 1)), (w - 2, y + r), (2, y + r)]
        H.phan(P, GIAY_TOI, vien=0.55 * k)
        for j in range(1, 5):
            x = w * j / 5 + rnd.uniform(-6, 6)
            H.net([(x, y - r), (x, y + r)], 0.5 * k)
    # nẹp ngang + lạt
    for x in (10, w * 0.5, w - 10):
        H.phan([(x - 5, sy0 - 4), (x + 5, sy0 - 4), (x + 5, sy1 + 4), (x - 5, sy1 + 4)], GIAY_TOI, vien=0.6 * k)
        for y in (sy0 + 6, sy1 - 6):
            H.phan([(x - 7, y - 3), (x + 7, y - 3), (x + 7, y + 3), (x - 7, y + 3)], NGHE, vien=0.35 * k)
    H.gach([(0, sy1 - 6), (w, sy1 - 6), (w, sy1 + 2), (0, sy1 + 2)], khoang=1.0 * k, day=0.4 * k)
    H.in_len(tr, nen_giay=False)
    den_xy = None
    if bo_tren:
        # tay vịn: hai cọc đầu cầu + sào ngang võng (vẽ ở mép trên — không che sàn đi)
        H2 = Hinh(Bien(x0, y0, 1.0), 0.0, seed + 1)
        yv = sy0 - 0.35 * h
        for x in (6, w * 0.5, w - 6):
            H2.net([(x, sy0 + 4), (x + rnd.uniform(-3, 3), yv - 6)], 2.4 * k, 2.0 * k)
        H2.net([(4, yv), (w * 0.5, yv + 8), (w - 4, yv)], 1.8 * k, muot_n=3)
        H2.in_len(tr, nen_giay=False)
        if den:
            H3 = Hinh(Bien(x0 + w * 0.5, y0 + yv + 8 + 16 * k / 4, k), 0.0, seed + 2)
            den_dau(H3, 0, 2.0, 1.0)      # đèn dầu đất nung (duyệt mỹ thuật 28/10: bỏ đèn lồng giấy)
            H3.in_len(tr)
            den_xy = (x0 + w * 0.5, y0 + yv + 8 + 16 * k / 4)
    return den_xy


def cau_day_dut(tr, x0, y0, x1, y1, k=4.0, seed=0):
    """Cầu dây đứt ở miệng vực: hai cọc gỗ đầu cầu trên bờ, dây thừng chùng buông xuống vực, vài tấm ván lủng lẳng."""
    rnd = random.Random(seed)
    w = x1 - x0
    H = Hinh(Bien(x0, y0, 1.0), 0.0, seed)
    for s, x in ((-1, 6 * k), (1, w - 6 * k)):
        H.phan([(x - 2.4 * k, 2 * k), (x + 2.4 * k, 2 * k), (x + 2.0 * k, -12 * k), (x - 2.0 * k, -12 * k)], GIAY_TOI, vien=0.8 * k)
        H.gach([(x - 2.4 * k, 2 * k), (x + 2.4 * k, 2 * k), (x + 2.0 * k, -12 * k), (x - 2.0 * k, -12 * k)], khoang=1.0 * k, day=0.4 * k, tu=0.5)
        # dây thừng chùng thả xuống vực
        L = rnd.uniform(16, 22) * k
        xs = x + s * -1 * rnd.uniform(4, 8) * k
        H.net([(x, -9 * k), (x + (xs - x) * 0.5, -2 * k), (xs, -9 * k + L)], 0.75 * k, 0.5 * k, muot_n=3)
        H.net([(x, -4 * k), (x + (xs - x) * 0.6, 2 * k), (xs + s * 2 * k, -4 * k + L * 0.9)], 0.6 * k, 0.45 * k, muot_n=3)
        for j in range(2):
            t = 0.55 + j * 0.25
            px = x + (xs - x) * t
            py = -9 * k + L * t * 0.9
            P = [(px - 4 * k, py), (px + 4 * k, py + 1.2 * k), (px + 4 * k, py + 3.6 * k), (px - 4 * k, py + 2.4 * k)]
            H.phan(P, GIAY_TOI, vien=0.6 * k)
    H.in_len(tr, nen_giay=False)


def trang_nuoc(tr, cx, cy, r, k=4.0, seed=0):
    """Trăng phản mặt nước đen (ao / ruộng / đầm) IN BẰNG VÁN (duyệt mỹ thuật 28/10 mục 5): không đĩa sáng phẳng — một cột VỆT NGANG
    đứt khúc trắng điệp, dài nhất ở giữa, ngắn và thưa dần lên/xuống (bóng trăng vỡ trên gợn nước), mép thuôn như nét dao."""
    rnd = random.Random(seed)

    def vet(v):
        n = 9
        for i in range(n):
            t = (i - (n - 1) / 2) / ((n - 1) / 2)                   # −1..1
            y = cy + t * r * 1.05 + rnd.uniform(-1.5, 1.5)
            dai = r * (1.25 - 0.85 * abs(t)) * rnd.uniform(0.85, 1.1)
            day = 4.2 - 2.2 * abs(t)
            x = cx - dai
            while x < cx + dai:                                   # mỗi hàng 1–3 khúc
                L = rnd.uniform(0.35, 0.8) * dai
                x1 = min(cx + dai, x + L)
                v.net([(x, y), ((x + x1) / 2, y + rnd.uniform(-1, 1)), (x1, y)], 0, wfn=lambda u, d=day: d * math.sin(math.pi * u) ** 0.5)
                x = x1 + rnd.uniform(4, 9)
    tr.sang(vet, (cx - r * 1.6, cy - r * 1.4, cx + r * 1.6, cy + r * 1.4), mau=GIAY, a=0.78)

    def le(v):
        for _ in range(6):
            y = cy + r * rnd.uniform(-1.5, 1.6)
            x = cx + rnd.uniform(-1, 1) * r * 1.9
            L = rnd.uniform(0.2, 0.45) * r
            v.net([(x - L, y), (x + L, y)], 0, wfn=lambda t: 2.0 * math.sin(math.pi * t))
    tr.sang(le, (cx - r * 3, cy - r * 2.2, cx + r * 3, cy + r * 2.2), mau=GIAY, a=0.45)


def suong(tr, x0, y0, x1, y1, seed=0, a=0.22):
    """Sương là là (đầm): vệt dài trắng điệp mảnh, rất mờ — không bao giờ đặc thành mảng che đạn (THIET_KE_MAN §3.5)."""
    rnd = random.Random(seed)

    def f(v):
        for i in range(9):
            y = y0 + (y1 - y0) * (i + rnd.uniform(0, 0.6)) / 9
            xa = x0 + rnd.uniform(0, 0.3) * (x1 - x0)
            xb = x1 - rnd.uniform(0, 0.3) * (x1 - x0)
            v.net([(xa, y), ((xa + xb) / 2, y - rnd.uniform(4, 10)), (xb, y)], 0, wfn=lambda t: 5.0 * math.sin(math.pi * t) ** 0.6)
    tr.sang(f, (x0 - 10, y0 - 20, x1 + 10, y1 + 20), mau=GIAY, a=a)


def vet_cao(v, cx, cy, goc, co=1.0):
    """Một dấu chân cáo CHÍN NGÓN (03 §4.3 "vết chân cáo chín ngón"): đệm gan + chín chấm ngón xếp vòng cung (bút Ve)."""
    v.elip(cx, cy, 5.0 * co, 4.2 * co)
    for i in range(9):
        a = goc - 1.15 + i * 2.3 / 8
        v.elip(cx + math.cos(a) * 10 * co, cy + math.sin(a) * 9 * co, 1.7 * co, 1.7 * co)


def tre_do(tr, cx, cy, k=4.0, goc=0.0, dai=1.0, seed=0):
    """Cây tre đổ nằm trên đất (trang trí bẹp): ống tre giấy ố mép mực hở, đốt mực, vài lá khô."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k, False, goc)
    H = Hinh(T, 0.0, seed)
    L = 14 * dai
    H.phan([(-L, -1.2), (L, -1.0), (L, 1.0), (-L, 1.2)], GIAY_TOI, vien=0.0)
    H.net([(-L, 1.2), (L, 1.0)], 0.5)
    for i in range(1, 5):
        x = -L + 2 * L * i / 5
        H.net([(x, -1.3), (x, 1.3)], 0.5)
    for _ in range(3):
        _la_tre(H, rnd.uniform(-L, L), rnd.uniform(-2, 3), rnd.uniform(0, 6.28), 5.5, 0.9)
    H.in_len(tr, nen_giay=False, a_mau=0.75)


def bo_rom(tr, cx, cy, k=4.0, goc=0.0, seed=0):
    """Bó rơm rã (trang trí bẹp): sợi rơm nghệ nhạt + nét mực mảnh, dây buộc."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k, False, goc)
    H = Hinh(T, 0.0, seed)
    H.nen(muot([(-9, -2.5), (9, -3), (10, 2.5), (-9, 3)], 2, kin=True), NGHE_NHAT)
    for _ in range(18):
        y = rnd.uniform(-2.6, 2.6)
        H.net([(-10 + rnd.uniform(0, 3), y), (10 - rnd.uniform(0, 3), y + rnd.uniform(-1.2, 1.2))], 0.25, 0.2)
    H.net([(-1, -3.2), (0, 3.2)], 0.6)
    H.in_len(tr, nen_giay=False, a_mau=0.7)


def manh_gom(tr, cx, cy, k=4.0, seed=0, n=5):
    """Mảnh nồi đất vỡ (trang trí bẹp): mảnh cong son nhạt, vành mực hở."""
    rnd = random.Random(seed)
    T = Bien(cx, cy, k)
    H = Hinh(T, 0.0, seed)
    for _ in range(n):
        x, y = rnd.uniform(-8, 8), rnd.uniform(-4, 4)
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(2.2, 3.8)
        P = [(x + math.cos(a + t) * r, y + math.sin(a + t) * r * 0.7) for t in (0, 0.8, 1.6, 2.2)]
        H.nen(P + [(x, y)], SON_NHAT)
        H.net(P, 0.45, 0.3)
    H.in_len(tr, nen_giay=False, a_mau=0.7)


def canh_tre(tr, x, y, k=4.0, goc=-0.6, dai=60, seed=0, cong=0.35):
    """Cành tre tiền cảnh (thay lá dừa chương 1 ở lớp trước): sào mảnh có đốt, chùm lá mực thuôn mọc xen hai bên. Cùng chữ ký
    D.la_dua để _lop_truoc dùng chung đường đặt."""
    rnd = random.Random(seed)
    T = Bien(x, y, k, False, goc)
    H = Hinh(T, 0.0, seed)
    spine = [(i / 12 * dai, cong * (i / 12 * dai) ** 2 / dai) for i in range(13)]
    H.net(spine, 1.6, 0.6, muot_n=3)
    S = muot(spine, 4)
    for i in range(2, len(S) - 1, 2):
        p = S[i]
        t = i / len(S)
        a0 = math.atan2(S[i + 1][1] - p[1], S[i + 1][0] - p[0])
        H.net([(p[0] - 1.5 * math.sin(a0), p[1] + 1.5 * math.cos(a0)), (p[0] + 1.5 * math.sin(a0), p[1] - 1.5 * math.cos(a0))], 0.6)
        if i % 4 == 0 or t > 0.5:
            for s in (-1, 1):
                for j in range(rnd.randint(1, 2)):
                    a = a0 + s * rnd.uniform(0.35, 0.9)
                    L = rnd.uniform(11, 17) * (1 - 0.25 * t)
                    H.net([p, (p[0] + math.cos(a) * L * 0.5, p[1] + math.sin(a) * L * 0.5 + 1.2), (p[0] + math.cos(a) * L, p[1] + math.sin(a) * L + 2)],
                          0, wfn=lambda u: 2.0 * math.sin(math.pi * min(1, u * 1.08)) ** 0.7 + 0.12, muot_n=2)
    H.in_len(tr, nen_giay=False, lo=0.25)


