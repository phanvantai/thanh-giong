# -*- coding: utf-8 -*-
"""Nhạc (06 §7.2). M1: `nh_c1` (Biển Đông Dậy Sóng) và `nh_trum` (Trừ Yêu, 2 lớp). Story 004: `nh_lang` (Làng Ven Biển)
và hai đoạn ngắn không lặp `st_thang`, `st_thua` (KHONG_LAP). Story 005: `nh_c2` (Hang Cáo Đêm, điệu Oán).
Story 006: `nh_c3` (Rừng Thiêng, chiêng Mường) và `nh_ket` (Rồng Tiên, lời kết — bản lặp).
Bản 1.1 "Bọc trăm trứng" (docs/10 §4 #15): `nh_c4` (Bến Phong Châu, chương 4 — xoay quanh Cống, dây gảy chạy như nước).
Bản 1.2 "Ngựa sắt" (docs/11 §2 #17): `nh_c5` (Trâu Sơn, chương 5 — xoay quanh Xang, trống trận + vó ngựa, chiêng).

Lặp không vấp (06 §7.2): độ dài bản = số nguyên ô nhịp, điểm lặp ở đầu ô nhịp 1. Mọi nốt được dựng trên bộ đệm dài
hơn bản; phần ngân vượt cuối bản được **cộng vòng** vào đầu bản (như khi bản lặp lại thật), nền sóng/nhiễu tạo tuần
hoàn đúng chu kỳ bản → mẫu cuối nối mẫu đầu liền mạch, không cần cắt/trộn chéo (mạnh hơn trộn chéo 50 ms). Các xử lý
sau đó (khuếch đại, méo mềm) đều không nhớ trạng thái nên giữ nguyên tính tuần hoàn; lọc thì lọc trên bản nối vòng.

Ghi giai điệu bằng chuỗi: "G4:1^ A4:.5 C5:.5 D5:1~ - :.5 C5:2v" — mỗi mục `nốt:phách[dấu]`, `-:phách` là lặng.
Dấu luyến láy của đàn bầu: `^` vuốt lên từ dưới 2 nửa cung, `v` buông xuống 2 nửa cung cuối nốt, `~` nhấn (lên 1 nửa
cung rồi về), `/` trượt tới nốt sau (luyến), `!` nhấn mạnh (lực lớn hơn).
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np
from scipy import signal

import nhac_cu as nc
from chung import SR, bao_hoa_mem, hz, lufs, midi, nhieu_tuan_hoan, so_mau, tu_db


# ---------------------------------------------------------------------------
# Bộ dựng bản nhạc lặp
# ---------------------------------------------------------------------------
@dataclass
class BanNhac:
    id: str
    ten: str
    nhip: float          # BPM
    so_o: int            # số ô nhịp (4/4)
    lop: dict            # tên lớp → bộ đệm

    @property
    def phach_giay(self) -> float:
        return 60.0 / self.nhip

    @property
    def n(self) -> int:
        return so_mau(self.so_o * 4 * self.phach_giay)


class BoDung:
    """Đặt nốt theo phách vào các lớp; `xong()` cộng vòng phần ngân → các lớp dài đúng n mẫu."""

    DUOI = 6.0  # giây ngân tối đa vượt cuối bản

    def __init__(self, id: str, ten: str, nhip: float, so_o: int, seed: int):
        self.ban = BanNhac(id, ten, nhip, so_o, {})
        self.rng = np.random.default_rng(seed)
        self._dem: dict[str, np.ndarray] = {}

    def mau(self, phach: float) -> int:
        return so_mau(phach * self.ban.phach_giay)

    def giay(self, phach: float) -> float:
        return phach * self.ban.phach_giay

    def dat(self, lop: str, phach: float, x: np.ndarray, he_so: float = 1.0, lech_ms: float = 0.0) -> None:
        if lop not in self._dem:
            self._dem[lop] = np.zeros(self.ban.n + so_mau(self.DUOI))
        b = self._dem[lop]
        i = self.mau(phach) + so_mau(lech_ms / 1000.0)
        i = max(0, i)
        k = min(len(x), len(b) - i)
        if k > 0:
            b[i:i + k] += he_so * x[:k]

    def dat_nen(self, lop: str, x: np.ndarray, he_so: float = 1.0) -> None:
        """Nền đã tuần hoàn sẵn (dài đúng n mẫu)."""
        assert len(x) == self.ban.n, "nền phải dài đúng một vòng bản"
        self.dat(lop, 0.0, x, he_so)

    def xong(self, vong: bool = True, tat_cuoi: float = 0.3) -> BanNhac:
        """`vong=True` (bản lặp): cộng vòng phần ngân vào đầu bản. `vong=False` (đoạn ngắn st_*, không lặp): cắt ở n mẫu,
        tắt dần `tat_cuoi` giây cuối (nửa cos) để mẫu cuối về 0, vào dần 3 ms — không tiếng tách khi đoạn bắt đầu/hết."""
        n = self.ban.n
        for ten, b in self._dem.items():
            y = b[:n].copy()
            if vong:
                duoi = b[n:]
                # cộng vòng (có thể dài hơn n nếu bản ngắn — cộng nhiều vòng)
                for i in range(0, len(duoi), n):
                    doan = duoi[i:i + n]
                    y[:len(doan)] += doan
            else:
                k = min(n, so_mau(tat_cuoi))
                y[n - k:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, math.pi, k))
                k = so_mau(0.003)                # 3 ms vào: tiếng gảy đàn bầu ở mẫu 0 không thành tiếng tách
                y[:k] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, math.pi, k))
            self.ban.lop[ten] = y
        return self.ban

    # --- giai điệu đàn bầu / sáo bằng chuỗi -------------------------------------------------
    def giai_dieu(self, lop: str, bat_dau: float, chuoi: str, nhac_cu: str = "dan_bau", he_so: float = 1.0,
                  dich: int = 0, ngan: float | None = None, oan: bool = False) -> float:
        """Đặt một câu giai điệu; trả về phách kết thúc. `dich`: dịch nửa cung (chuyển giọng/quãng 8).
        `oan=True` (điệu Oán, 06 §7.1 — nh_c2): mọi nốt Xự (D) và Cống (A) — bậc 2 và 5 — hát hơi non và nhấn rung
        (xem `_truot_oan`); các nốt khác giữ nguyên."""
        muc = []
        for tk in chuoi.split():
            if tk == "|":
                continue
            ten, _, con = tk.partition(":")
            dau = ""
            while con and con[-1] in "^v~/!":
                dau = con[-1] + dau
                con = con[:-1]
            dai = float(con) if con else 1.0
            muc.append((ten, dai, dau))
        p = bat_dau
        for i, (ten, dai, dau) in enumerate(muc):
            if ten == "-":
                p += dai
                continue
            m = midi(ten) + dich
            g = self.giay(dai)
            truot = [(0.0, 0.0)]
            if "^" in dau:
                truot = [(0.0, -2.0), (min(0.09, g * 0.4), 0.0)]
            if "~" in dau:
                truot = [(0.0, 0.0), (g * 0.3, 0.0), (g * 0.5, 1.0), (g * 0.75, 0.0)]
            if "v" in dau:
                truot = truot + [(g * 0.6, 0.0), (g * 1.05, -2.0)]
            if "/" in dau and i + 1 < len(muc) and muc[i + 1][0] != "-":
                buoc = midi(muc[i + 1][0]) + dich - m
                truot = truot + [(g * 0.65, 0.0), (g * 0.98, buoc)]
            oan_not = oan and int(round(m)) % 12 in (2, 9)
            if oan_not:
                truot = _truot_oan(g, truot)
            luc = 1.0 if "!" in dau else 0.82
            luc *= float(self.rng.uniform(0.94, 1.0))
            if nhac_cu == "dan_bau":
                x = nc.dan_bau(m, g, luc, truot=truot, rung=g > 0.25, tat=1.2,
                               ngan=ngan if ngan is not None else min(0.5, 0.15 + g * 0.5), rng=self.rng)
            elif nhac_cu == "sao":
                x = nc.sao_truc(m, g * 0.97, luc, self.rng, truot=truot if (dau or oan_not) else None)
            elif nhac_cu == "tu_va":
                x = nc.tu_va(m, g, luc, self.rng)
            elif nhac_cu == "dan_da":
                x = nc.dan_da(m, luc)
            else:
                raise ValueError(nhac_cu)
            self.dat(lop, p, x, he_so, lech_ms=float(self.rng.uniform(0.0, 6.0)))
            p += dai
        return p


OAN_NON = -0.3        # nửa cung: bậc 2 và 5 của điệu Oán "hơi non" (thấp ≈ 30 cent)
OAN_RUNG = 0.3        # nửa cung: biên độ nhấn rung (rộng gấp ~2 lần rung tự nhiên của sáo/đàn bầu)
OAN_RUNG_HZ = 4.5     # rung chậm hơn rung thường (5–5,5 Hz) → "than", "oán"


def _truot_oan(g: float, truot: list[tuple[float, float]]) -> list[tuple[float, float]]:
    """Đường cao độ cho nốt bậc 2/5 của điệu Oán dài `g` giây: vào non (OAN_NON), nhấn lên rồi về non, rồi rung rộng
    chậm tới cuối nốt. Giữ phần đuôi của dấu luyến láy cũ (`v` buông, `/` trượt — các điểm sau 0,6 g), dời theo độ non."""
    duoi = [(t, v + OAN_NON) for t, v in truot if t >= g * 0.6 and (t, v) != (0.0, 0.0)]
    ra = [(0.0, OAN_NON), (g * 0.15, OAN_NON + 0.6), (g * 0.32, OAN_NON)]
    het = min([g * 0.98] + [t for t, _ in duoi])
    t, dau = g * 0.32 + 0.5 / OAN_RUNG_HZ, 1.0
    while t < het:
        ra.append((t, OAN_NON + dau * OAN_RUNG))
        t += 0.5 / OAN_RUNG_HZ
        dau = -dau
    return ra + duoi


def _loc_vong(x: np.ndarray, sos) -> np.ndarray:
    """Lọc tuần hoàn: lọc bản nối 2 vòng, lấy vòng sau → trạng thái lọc ở đầu khớp đuôi."""
    y = signal.sosfilt(sos, np.concatenate([x, x]))
    return y[len(x):]


def tron_lop(ban: BanNhac, he_so: dict[str, float], ten_lop: list[str] | None = None) -> np.ndarray:
    ra = np.zeros(ban.n)
    for ten, x in ban.lop.items():
        if ten_lop is not None and ten not in ten_lop:
            continue
        ra += he_so.get(ten, 1.0) * x
    return ra


def hoan_thien(x: np.ndarray, muc_lufs: float = -18.0, vong: bool = True) -> tuple[np.ndarray, float]:
    """Lọc cao 30 Hz (tuần hoàn nếu `vong`), đưa về `muc_lufs`. Trả (tín hiệu, hệ số khuếch đại đã dùng).
    `vong=False` (đoạn ngắn không lặp): lọc thường từ trạng thái 0, đo LUFS không nối vòng."""
    sos = signal.butter(2, 30.0 / (SR / 2), btype="highpass", output="sos")
    x = _loc_vong(x, sos) if vong else signal.sosfilt(sos, x)
    l = lufs(x, vong=vong)
    g = tu_db(muc_lufs - l)
    return x * g, g


# ---------------------------------------------------------------------------
# Trống: các khuôn nhịp
# ---------------------------------------------------------------------------
def _trong_dong(b: BoDung, phach: float, luc: float, f0: float = 72.0, lop: str = "trong", kim: float = 0.9) -> None:
    b.dat(lop, phach, nc.trong_dong(luc, f0, kim, f_kl=300.0 + 20 * b.rng.uniform(), rng=b.rng), 1.0,
          lech_ms=float(b.rng.uniform(0, 4)))


def _com(b: BoDung, phach: float, cao: bool, luc: float, lop: str = "trong", than: float = 1.0, go: float = 0.6) -> None:
    b.dat(lop, phach, nc.trong_com(cao, luc * float(b.rng.uniform(0.85, 1.0)), b.rng, than, go), 1.0,
          lech_ms=float(b.rng.uniform(0, 5)))


def _phach(b: BoDung, phach: float, luc: float, lop: str = "go") -> None:
    b.dat(lop, phach, nc.phach(luc * float(b.rng.uniform(0.8, 1.0)), b.rng), 1.0, lech_ms=float(b.rng.uniform(0, 4)))


def _mo(b: BoDung, phach: float, luc: float, f: float = 820.0, lop: str = "go") -> None:
    b.dat(lop, phach, nc.mo(f, luc, b.rng), 1.0, lech_ms=float(b.rng.uniform(0, 3)))


def _bass(b: BoDung, phach: float, ten: str, dai_phach: float, luc: float = 1.0) -> None:
    b.dat("tram", phach, nc.day_gay(ten, b.giay(dai_phach) + 0.15, luc, 0.35, b.rng), 1.0)


# ---------------------------------------------------------------------------
# nh_c1 — Biển Đông Dậy Sóng: 110 BPM, 36 ô (≈ 78,5 s), ngũ cung C D F G A
# ---------------------------------------------------------------------------
RIFF_A = "G4:1^ A4:.5 C5:.5 D5:1~ C5:.5 A4:.5 | G4:1.5v -:.5 D5:.5 C5:.5 A4:1"
RIFF_A2 = "G4:1^ A4:.5 C5:.5 D5:1~ F5:.5 D5:.5 | C5:2~ -:1 A4:.5/ C5:.5"
RIFF_B = "D5:.5 F5:.5 G5:1~ A5:.5 G5:.5 F5:1/ | D5:1.5 C5:.5 D5:1~ -:1"
RIFF_B2 = "D5:.5 F5:.5 G5:1~ A5:.5 C6:.5 A5:1v | G5:1 F5:.5 D5:.5 C5:2~"
SAO_1 = "C6:2~ A5:1 G5:1 | A5:1.5 G5:.5 F5:1 D5:1 | F5:2 G5:1 A5:1 | G5:4"
SAO_2 = "A5:1 C6:1 D6:2~ | C6:1 A5:1 G5:2 | F5:1 G5:1 A5:1 C6:1 | D6:3 -:1"
BAU_DOC = "C5:2^ D5:1/ F5:1 | G5:3~ -:1 | F5:1 D5:1 C5:1/ D5:1 | C5:4v"


def nh_c1(seed: int = 101) -> tuple[BanNhac, dict]:
    b = BoDung("nh_c1", "Biển Đông Dậy Sóng", 110.0, 36, seed)
    goc = {0: "C2", 1: "C2", 2: "F2", 3: "G2"}       # vòng hòa âm 4 ô
    nam = {"C2": "G2", "F2": "C3", "G2": "D3"}

    for o in range(36):
        p = o * 4
        cau = o // 4          # câu (0–8)
        vt = o % 4
        g = goc[vt] if cau not in (6,) else ("A1" if vt in (1, 2) else goc[vt])
        # --- trống đồng + trống cơm ---
        if cau == 0:
            _trong_dong(b, p, 0.9)
            if vt == 3:
                _com(b, p + 3, False, 0.6)
                _com(b, p + 3.5, True, 0.5)
        elif cau == 6:   # câu nghỉ: chỉ trống đồng thưa + đàn bầu độc tấu
            _trong_dong(b, p, 0.8)
            if vt % 2 == 1:
                _trong_dong(b, p + 2.5, 0.5)
        else:
            _trong_dong(b, p, 1.0)
            _trong_dong(b, p + 2.5, 0.65)
            _com(b, p + 1, True, 0.7)
            _com(b, p + 1.5, False, 0.55)
            _com(b, p + 3, True, 0.7)
            _com(b, p + 3.75, True, 0.4)
            if vt == 3 and cau in (2, 4, 7):      # dồn cuối câu
                for k in range(4):
                    _com(b, p + 2 + k * 0.25, k % 2 == 0, 0.45 + 0.1 * k)
            if o == 35:                           # câu cuối dồn về đầu bản
                for k in range(8):
                    _com(b, p + 2 + k * 0.25, k % 2 == 1, 0.4 + 0.07 * k)
        # --- phách / mõ ---
        if cau >= 1 and cau != 6:
            for k in range(8):
                _phach(b, p + k * 0.5, 0.55 if k % 2 else 0.3)
        if cau in (0, 6):
            _mo(b, p + 3.5, 0.35, 900.0)
        # --- bè trầm (dây gảy) ---
        if cau >= 1 and cau != 6:
            _bass(b, p, g, 1.0, 0.9)
            _bass(b, p + 1.5, nam[g], 0.5, 0.6)
            _bass(b, p + 2, g, 1.0, 0.8)
            _bass(b, p + 3, g.replace("2", "3"), 0.5, 0.55)
            _bass(b, p + 3.5, nam[g], 0.5, 0.6)
        elif cau == 6 and vt == 0:
            _bass(b, p, "C2", 4.0, 0.7)
        # --- cồng nhỏ mở mỗi đoạn 8 ô ---
        if o in (4, 12, 20, 28):
            b.dat("kim", p, nc.cong(196.0, 0.5, 2.2, b.rng), 1.0)
        if o == 0:
            b.dat("kim", p, nc.cong(131.0, 0.7, 2.6, b.rng), 1.0)

    # --- giai điệu ---
    # câu 0: sáo gọi từ xa
    b.giai_dieu("sao", 4, "G5:2^ A5:2~ | C6:3 -:1", "sao", 0.5)
    for c, (r1, r2) in {1: (RIFF_A, RIFF_A), 2: (RIFF_A, RIFF_A2), 3: (RIFF_B, RIFF_B2),
                        7: (RIFF_A, RIFF_A2), 8: (RIFF_B, RIFF_B2)}.items():
        p = c * 16
        b.giai_dieu("bau", p, r1)
        b.giai_dieu("bau", p + 8, r2)
    # câu 4–5: sáo dẫn, đàn bầu đáp thấp
    b.giai_dieu("sao", 64, SAO_1, "sao", 0.9)
    b.giai_dieu("sao", 80, SAO_2, "sao", 0.9)
    b.giai_dieu("bau", 64, "-:2 G4:1~ A4:1 | -:4 | -:2 C5:1/ D5:1 | -:4", "dan_bau", 0.7)
    b.giai_dieu("bau", 80, "-:2 A4:1^ C5:1 | -:4 | -:2 G4:1 A4:1 | -:4", "dan_bau", 0.7)
    # câu 6: đàn bầu độc tấu — trượt dài (chữ ký)
    b.giai_dieu("bau", 96, BAU_DOC, "dan_bau", 1.0, ngan=0.9)
    b.giai_dieu("dada", 96, "C6:1 -:3 | -:4 | A5:1 -:3 | -:4", "dan_da", 0.5)
    # câu 8: sáo bè trên
    b.giai_dieu("sao", 128, "A5:4~ | G5:4 | C6:4~ | A5:2 G5:2", "sao", 0.45)

    # --- nền sóng (tuần hoàn, mỗi 2 ô một con sóng) ---
    n = b.ban.n
    b.dat_nen("song", nc.song_nen(n, b.rng, n / 18.0))
    ban = b.xong()
    he_so = {"bau": 0.95, "sao": 0.55, "trong": 0.9, "tram": 0.45, "go": 0.9, "kim": 0.45, "song": 0.3, "dada": 0.9}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_trum — Trừ Yêu: 132 BPM, 36 ô (≈ 65,5 s), xoay quanh Xự (D F G A C)
# Lớp 2 (`nh_trum_lop2`, cùng độ dài, phát đồng bộ): trống dồn gấp đôi, bật khi trùm < 30% máu
# ---------------------------------------------------------------------------
TRUM_A = "D5:1^! F5:.5 G5:.5 A5:1~ G5:.5 F5:.5 | D5:1.5v C5:.5 D5:2~"
TRUM_A2 = "D5:1^! F5:.5 G5:.5 A5:1~ C6:.5 A5:.5 | G5:1 F5:.5 G5:.5 A5:2v"
TRUM_B = "A5:.5 C6:.5 D6:1~! C6:.5 A5:.5 G5:1/ | A5:1 G5:.5 F5:.5 D5:2~"
TRUM_B2 = "A5:.5 C6:.5 D6:1~! F6:.5 D6:.5 C6:1v | A5:1.5 G5:.5 D6:2~!"
TRUM_THAP = "D4:2^ F4:1/ G4:1 | A4:3~ -:1 | C5:1 A4:1 G4:1/ F4:1 | D4:4v"


def nh_trum(seed: int = 202) -> tuple[BanNhac, dict]:
    b = BoDung("nh_trum", "Trừ Yêu", 132.0, 36, seed)
    goc = ["D2", "D2", "C2", "A1", "D2", "D2", "F2", "G2"]

    for o in range(36):
        p = o * 4
        cau = o // 4
        g = goc[o % 8]
        nghi = cau == 4                       # câu nửa nhịp (trống trận chậm lại) cho người chơi thở
        # --- lớp 1: trống trận ---
        if nghi:
            _trong_dong(b, p, 1.0, 66.0)
            _trong_dong(b, p + 2, 0.8, 66.0)
            _com(b, p + 3, False, 0.6)
        else:
            for k in range(4):
                _trong_dong(b, p + k, 1.0 if k % 2 == 0 else 0.75, 70.0)
            for k in (0.5, 1.5, 2.5, 3.5):
                _com(b, p + k, True, 0.7)
            _com(b, p + 1.75, False, 0.45)
            _com(b, p + 3.25, False, 0.45)
            if o % 2 == 1:   # dồn cuối mỗi 2 ô
                for k in range(4):
                    _com(b, p + 3 + k * 0.25, k % 2 == 0, 0.5 + 0.1 * k)
        for k in range(8):
            if not nghi or k % 2 == 0:
                _phach(b, p + k * 0.5, 0.6 if k % 2 else 0.35)
        # --- bè trầm chạy móc ---
        if not nghi:
            for k in range(8):
                ten = g if k not in (3, 6) else {"D2": "A2", "C2": "G2", "A1": "A2", "F2": "C3", "G2": "D3"}[g]
                _bass(b, p + k * 0.5, ten, 0.5, 0.9 if k % 2 == 0 else 0.6)
        elif o % 4 == 0:
            _bass(b, p, "D2", 8.0, 0.8)
        # --- cồng mỗi 4 ô ---
        if o % 4 == 0:
            b.dat("kim", p, nc.cong(110.0 if o % 8 == 0 else 147.0, 0.8, 2.6, b.rng), 1.0)

        # --- lớp 2: trống dồn gấp đôi (16 phách móc mỗi ô) ---
        # Thân lớp 2 nằm ở dải trung (trống cơm "tình" 240 Hz + nhiễu 0,3–2,2 kHz, phách 2–5 kHz, mõ 1 kHz, vệt kim
        # loại trống đồng) chứ không ở 60–80 Hz: loa điện thoại/MacBook cắt dưới ~200–400 Hz, lớp 2 dồn trầm sẽ
        # "vô hình" đúng trên thiết bị đích. Lớp này còn lọc cao 200 Hz + nén đỉnh mềm khi xuất (LOC_CAO_LOP, TRAN_LOP).
        for k in range(16):
            ph = p + k * 0.25
            if k % 4 != 0:
                _com(b, ph, True, 0.5 + (0.3 if k % 4 == 2 else 0.0), lop="lop2", than=0.2, go=1.0)
            _phach(b, ph, 0.6 + (0.4 if k % 2 == 1 else 0.0), lop="lop2")
        for k in (0.5, 1.5, 2.5, 3.5):
            _mo(b, p + k, 0.8, 980.0, lop="lop2")
        for k in (0.75, 1.75, 2.75, 3.75):
            _trong_dong(b, p + k, 0.4, 82.0, lop="lop2", kim=3.0)
        if o % 2 == 1:
            for k in range(8):
                _com(b, p + 2 + k * 0.25, True, 0.45 + 0.06 * k, lop="lop2", than=0.2, go=1.0)
                _mo(b, p + 2 + k * 0.25 + 0.125, 0.3 + 0.05 * k, 1180.0, lop="lop2")

    # --- giai điệu ---
    b.giai_dieu("tuva", 0, "D4:3 -:1 | A4:3 -:1 | D4:2 F4:2 | D5:4", "tu_va", 0.55)
    for c, (r1, r2) in {1: (TRUM_A, TRUM_A2), 2: (TRUM_A, TRUM_B), 3: (TRUM_B, TRUM_B2),
                        5: (TRUM_A, TRUM_A2), 6: (TRUM_B, TRUM_B2), 7: (TRUM_A, TRUM_A2), 8: (TRUM_B, TRUM_B2)}.items():
        p = c * 16
        b.giai_dieu("bau", p, r1)
        b.giai_dieu("bau", p + 8, r2)
    # câu 4: đàn bầu trầm trượt dài + tù và
    b.giai_dieu("bau", 64, TRUM_THAP, "dan_bau", 1.0, ngan=0.8)
    b.giai_dieu("tuva", 72, "A3:3 -:1 | D4:4", "tu_va", 0.45)
    # câu 6–7: bè đàn bầu quãng 8 trên đáp
    b.giai_dieu("bau2", 96, "-:4 | -:2 D6:1~ C6:1 | -:4 | -:2 A5:1~ G5:1", "dan_bau", 0.5)
    b.giai_dieu("bau2", 112, "-:4 | -:2 F6:1~ D6:1 | -:4 | -:2 C6:1 D6:1~", "dan_bau", 0.5)

    ban = b.xong()
    he_so = {"bau": 1.0, "bau2": 0.8, "tuva": 0.5, "trong": 0.85, "tram": 0.45, "go": 0.8, "kim": 0.45, "lop2": 1.7}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_lang — Làng Ven Biển (06 §7.2): 72 BPM, 20 ô (≈ 66,7 s), ngũ cung C D F G A — Khởi động, Làng, Miếu, Chợ
# 06 ghi 64 s, nhưng 64 s × 72 BPM = 19,2 ô (không lặp ở đầu ô được) → 20 ô = 5 câu × 4 ô (như nh_c1: 80 → 78,5 s).
# Nhẹ, thưa, thở: đàn bầu hát chậm, sáo đáp, trống cơm vỗ khẽ, sóng nền rõ hơn nhạc chương; không trống đồng, không phách.
# ---------------------------------------------------------------------------
LANG_A = "C5:2^ D5:1 F5:1 | G5:3~ F5:1 | D5:1.5 C5:.5 A4:1 C5:1/ | D5:4v"
LANG_A2 = "C5:2^ D5:1 F5:1 | G5:2~ A5:1 G5:1 | F5:1 D5:1 C5:1/ D5:1 | C5:4v"
LANG_SAO = "G5:3~ A5:1 | C6:2 A5:1 G5:1 | F5:2~ G5:1 F5:1 | D5:4"
LANG_DAP = "-:3 C5:1 | -:3 A4:1/ | C5:2 -:2 | -:2 G4:1~ A4:1"
LANG_DOC = "A4:2^ C5:1/ D5:1 | F5:3~ -:1 | D5:1 C5:1 A4:1/ G4:1 | C5:4v"


def nh_lang(seed: int = 303) -> tuple[BanNhac, dict]:
    b = BoDung("nh_lang", "Làng Ven Biển", 72.0, 20, seed)
    goc = ["C2", "C2", "F2", "G2"]
    nam = {"C2": "G2", "F2": "C3", "G2": "D3"}
    for o in range(20):
        p = o * 4
        cau = o // 4
        vt = o % 4
        g = goc[vt]
        thua = cau in (0, 4)                 # câu mở / câu khép: thưa
        # --- trống cơm vỗ khẽ ---
        if thua:
            _com(b, p, False, 0.45)
            _com(b, p + 2, True, 0.3)
        else:
            _com(b, p, False, 0.5)
            _com(b, p + 1.5, True, 0.32)
            _com(b, p + 2, True, 0.42)
            _com(b, p + 3, False, 0.38)
            _com(b, p + 3.5, True, 0.28)
        if o == 19:                          # vỗ dồn nhẹ về đầu bản
            for k in range(4):
                _com(b, p + 2 + k * 0.5, k % 2 == 1, 0.25 + 0.05 * k)
        if vt == 3 and not thua:
            _mo(b, p + 3.75, 0.25, 760.0)
        # --- bè trầm (dây gảy, kiểu đàn đáy) ---
        if not thua:
            _bass(b, p, g, 2.0, 0.7)
            _bass(b, p + 2, nam[g], 1.5, 0.5)
            _bass(b, p + 3.5, g, 0.5, 0.4)
        elif vt in (0, 2):
            _bass(b, p, "C2" if vt == 0 else "F2", 7.5, 0.55)
        # --- cồng nhỏ mở bản ---
        if o == 0:
            b.dat("kim", p, nc.cong(131.0, 0.45, 2.6, b.rng), 1.0)

    # câu 0: sáo gọi, đàn bầu ngân
    b.giai_dieu("sao", 0, "G5:3^ A5:1 | C6:4~ | -:8", "sao", 0.5)
    b.giai_dieu("bau", 0, "-:8 | A4:2^ C5:1/ D5:1 | C5:4v", "dan_bau", 0.8)
    # câu 1: đàn bầu hát
    b.giai_dieu("bau", 16, LANG_A)
    # câu 2: sáo dẫn, đàn bầu đáp
    b.giai_dieu("sao", 32, LANG_SAO, "sao", 0.85)
    b.giai_dieu("bau", 32, LANG_DAP, "dan_bau", 0.65)
    # câu 3: đàn bầu + sáo bè trên
    b.giai_dieu("bau", 48, LANG_A2)
    b.giai_dieu("sao", 48, "C6:4~ | D6:4 | A5:4~ | G5:4", "sao", 0.35)
    # câu 4: đàn bầu độc tấu trượt dài (chữ ký) — khép về đầu bản
    b.giai_dieu("bau", 64, LANG_DOC, "dan_bau", 0.9, ngan=0.9)

    n = b.ban.n
    b.dat_nen("song", nc.song_nen(n, b.rng, n / 10.0))   # mỗi 2 ô một con sóng
    ban = b.xong()
    he_so = {"bau": 1.0, "sao": 0.6, "trong": 0.75, "tram": 0.45, "go": 0.6, "kim": 0.4, "song": 0.42}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_c2 — Hang Cáo Đêm (06 §7.2): 96 BPM, 32 ô = 80,0 s đúng (8 câu × 4 ô) — phòng chương 2 (Long Biên, đêm đầm cáo)
# Thang ngũ cung C D F G A như cả bộ, hát theo **điệu Oán** (06 §7.1): Xự (D) và Cống (A) hơi non + nhấn rung
# (`giai_dieu(..., oan=True)`). Nhạc cụ chính theo 06: sáo điệu Oán, mõ, cồng trầm. Thêm (giữ chất cả bộ): đàn bầu đáp
# và độc tấu trượt (chữ ký), trống cơm "tùng" thưa như nhịp tim, dây gảy trầm; nền đêm (gió hang + dế + giọt nước) thay
# cho sóng của chương 1; sáo và đàn bầu có vang hang (dội vòng — giữ lặp liền mạch).
# Trùm phụ / trùm chương 2 vẫn dùng nh_trum (06 §7.2: "cả 3 chương"); Miếu, Chợ dùng nh_lang (nhac_theo_phong).
# ---------------------------------------------------------------------------
C2_GOI = "D5:4 | -:2 A4:2 | C5:3 -:1 | -:4"
C2_A = "G4:1.5 A4:.5 C5:1 D5:1 | F5:2 D5:1.5 C5:.5 | A4:1 C5:1 G4:1 F4:1 | G4:4"
C2_A2 = "G4:1.5 A4:.5 C5:1 D5:1 | F5:2 G5:1 F5:1 | D5:1.5 C5:.5 A4:1 G4:1 | C5:4"
C2_B = "C5:1 D5:1 F5:1.5 G5:.5 | A5:3 G5:1 | F5:1 D5:1 F5:1 G5:1 | D5:4"
C2_B2 = "A5:1.5 G5:.5 A5:1 C6:1 | D6:3 C6:1 | A5:1 G5:1 F5:1 D5:1 | C5:2 -:2"
C2_DAP = "-:3 G4:1/ | A4:3 -:1 | -:3 D4:1 | C4:4v"
C2_DOC = "A4:2^ G4:1/ F4:1 | D4:3~ -:1 | F4:1 G4:1 A4:1/ C5:1 | G4:4v"
C2_KHEP = "G5:4 | F5:2 D5:2 | C5:4 | -:4"


def _de(b: BoDung, phach: float, luc: float) -> None:
    """Dế kêu: 3 nhịp rung 4,3 kHz (25 ms, cách 45 ms) — tiếng đêm, nằm hẳn trong dải loa điện thoại."""
    n = so_mau(0.2)
    t = np.arange(n) / SR
    f = 4300.0 + 120.0 * float(b.rng.uniform(-1, 1))
    x = np.zeros(n)
    for k in range(3):
        t0 = k * 0.045
        m = (t >= t0) & (t < t0 + 0.025)
        u = (t[m] - t0) / 0.025
        x[m] = np.sin(math.pi * u) ** 2 * np.sin(2 * math.pi * f * t[m]) * (1.0 - 0.15 * k)
    b.dat("dem", phach, x, luc, lech_ms=float(b.rng.uniform(0, 20)))


def _giot(b: BoDung, phach: float, luc: float, lop: str = "dem") -> None:
    """Giọt nước trong hang: sin vút lên 900 → 1700 Hz, tắt 60 ms."""
    n = so_mau(0.25)
    t = np.arange(n) / SR
    f = 900.0 + 800.0 * (1.0 - np.exp(-t / 0.02))
    x = np.sin(2 * math.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06)
    x[:so_mau(0.002)] *= np.linspace(0.0, 1.0, so_mau(0.002))
    b.dat(lop, phach, x, luc)


def _vang_hang(x: np.ndarray, tre: int, phan_hoi: float = 0.38, lan: int = 4, fc: float = 2600.0) -> np.ndarray:
    """Vang hang: `lan` tiếng dội cách `tre` mẫu, mỗi lần nhỏ đi `phan_hoi` và tối hơn (lọc thấp). Dội **vòng**
    (np.roll trên bản đã tuần hoàn) nên đuôi dội cuối bản rơi vào đầu bản — vẫn lặp liền mạch."""
    sos = signal.butter(1, fc / (SR / 2), btype="lowpass", output="sos")
    y = x.copy()
    d = x
    for k in range(1, lan + 1):
        d = _loc_vong(d, sos)
        y += phan_hoi ** k * np.roll(d, k * tre)
    return y


def nh_c2(seed: int = 606) -> tuple[BanNhac, dict]:
    b = BoDung("nh_c2", "Hang Cáo Đêm", 96.0, 32, seed)
    goc = ["C2", "C2", "A1", "G1"]                       # vòng 4 ô: Hò – Hò – Cống trầm – Xê trầm (tối hơn nh_c1)
    nam = {"C2": "G2", "A1": "D2", "G1": "D2"}
    for o in range(32):
        p = o * 4
        cau = o // 4
        vt = o % 4
        g = goc[vt]
        thua = cau in (0, 4)                             # câu mở / câu độc tấu: thưa
        # --- mõ: hai tiếng (trầm 640 Hz, thanh 900 Hz) gõ so le như mõ chùa đêm ---
        if thua:
            _mo(b, p, 0.45, 640.0)
            if vt % 2 == 1:
                _mo(b, p + 2.5, 0.3, 900.0)
        else:
            _mo(b, p, 0.6, 640.0)
            _mo(b, p + 1.5, 0.4, 900.0)
            _mo(b, p + 2, 0.5, 640.0)
            _mo(b, p + 3, 0.3, 900.0)
            _mo(b, p + 3.5, 0.42, 900.0)
            if vt == 3 and cau in (3, 6):                # dồn mõ cuối câu
                for k in range(4):
                    _mo(b, p + 2 + k * 0.5, 0.3 + 0.06 * k, 900.0 if k % 2 else 640.0)
        if o == 31:                                      # dồn nhẹ về đầu bản
            for k in range(4):
                _mo(b, p + 2 + k * 0.5, 0.28 + 0.05 * k, 900.0)
        # --- trống cơm "tùng" thưa: thịch … thịch (nhịp tim) ---
        if not thua:
            _com(b, p, False, 0.55)
            _com(b, p + 0.5, False, 0.3)
            _com(b, p + 2.5, False, 0.4)
        elif vt == 0:
            _com(b, p, False, 0.4)
        # --- dây gảy trầm ---
        if not thua:
            _bass(b, p, g, 2.0, 0.75)
            _bass(b, p + 2.5, nam[g], 1.0, 0.5)
            _bass(b, p + 3.5, g, 0.5, 0.35)
        elif vt in (0, 2):
            _bass(b, p, "C2" if vt == 0 else "A1", 7.5, 0.55)
        # --- cồng trầm mở mỗi câu (đầu câu 4 ô) ---
        if vt == 0:
            b.dat("kim", p, nc.cong(98.0 if cau % 2 == 0 else 110.0, 0.7 if cau == 0 else 0.6, 3.0, b.rng), 1.0)
        # --- nền đêm: dế kêu thưa, giọt nước ---
        _de(b, p + float(b.rng.choice([0.5, 1.25, 2.75])), 0.18 + 0.08 * float(b.rng.uniform()))
        if o % 2 == 1:
            _de(b, p + 3.25, 0.14)
        if o % 3 == 0:
            _giot(b, p + float(b.rng.choice([1.0, 2.25, 3.5])), 0.22)

    # --- giai điệu (điệu Oán) ---
    b.giai_dieu("sao", 0, C2_GOI, "sao", 0.6, oan=True)                      # câu 0: sáo gọi trong đêm
    b.giai_dieu("bau", 8, "-:4 | G4:2^ A4:1/ C5:1 | -:4", "dan_bau", 0.6, oan=True)
    b.giai_dieu("sao", 16, C2_A, "sao", 0.95, oan=True)                      # câu 1
    b.giai_dieu("sao", 32, C2_A2, "sao", 0.95, oan=True)                     # câu 2: sáo + đàn bầu đáp
    b.giai_dieu("bau", 32, C2_DAP, "dan_bau", 0.7, oan=True)
    b.giai_dieu("sao", 48, C2_B, "sao", 1.0, oan=True)                       # câu 3: lên cao, căng
    b.giai_dieu("bau", 64, C2_DOC, "dan_bau", 0.85, ngan=0.9, oan=True)       # câu 4: đàn bầu độc tấu trượt (chữ ký)
    b.giai_dieu("dada", 64, "-:1.5 A5:1 -:1.5 | -:4 | -:1.5 D6:1 -:1.5 | -:4", "dan_da", 0.4)
    b.giai_dieu("sao", 80, C2_A, "sao", 0.95, oan=True)                      # câu 5: sáo + bè đàn bầu thấp
    b.giai_dieu("bau", 80, "-:2 G4:1~ A4:1 | -:4 | -:2 C5:1/ D5:1 | -:4", "dan_bau", 0.6, oan=True)
    b.giai_dieu("sao", 96, C2_B2, "sao", 1.0, oan=True)                      # câu 6: đỉnh
    b.giai_dieu("bau", 96, "-:4 | A4:3~ -:1 | -:4 | G4:2 -:2", "dan_bau", 0.55, oan=True)
    b.giai_dieu("sao", 112, C2_KHEP, "sao", 0.7, oan=True)                   # câu 7: khép, về đầu bản
    b.giai_dieu("bau", 112, "-:4 | -:2 A4:2^ | G4:4v | -:4", "dan_bau", 0.6, oan=True)

    # --- nền gió hang (tuần hoàn: 8 lần phồng/xẹp mỗi vòng bản) ---
    n = b.ban.n
    gio = nhieu_tuan_hoan(n, b.rng, 180.0, 1400.0, doc=-3.0)
    pha = 2 * math.pi * np.arange(n) / n
    gio *= 0.55 + 0.3 * np.sin(8 * pha) + 0.15 * np.sin(3 * pha + 1.0)
    b.dat_nen("gio", gio / (np.max(np.abs(gio)) + 1e-9))
    ban = b.xong()
    tre = b.mau(0.75)                                    # dội 3/4 phách (≈ 0,47 s)
    for ten, ph in (("sao", 0.36), ("bau", 0.3)):
        ban.lop[ten] = _vang_hang(ban.lop[ten], tre, ph)
    # mõ: tiếng gõ nhọn (đỉnh cao, năng lượng ít) — nén đỉnh mềm (không nhớ trạng thái → lặp vẫn liền) để mõ đủ rõ trên
    # loa nhỏ mà bản không phải hạ đỉnh thật xuống dưới −1 dBTP
    go = ban.lop["go"]
    ban.lop["go"] = nen_dinh_mem(go, 0.5 * float(np.max(np.abs(go))))
    he_so = {"sao": 0.9, "bau": 1.15, "go": 2.4, "trong": 1.1, "tram": 0.6, "kim": 1.1, "dada": 0.8,
             "dem": 0.8, "gio": 0.26}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_c3 — Rừng Thiêng (06 §7.2): 104 BPM, 34 ô (≈ 78,5 s) — phòng chương 3 (rừng cổ thụ, Mộc Tinh)
# 06 ghi 80 s, nhưng 80 s × 104 BPM = 34,67 ô (không lặp ở đầu ô được) → 34 ô = 2 ô mở (chiêng một mình) + 8 câu × 4 ô
# (như nh_c1: 80 → 78,5 s). Nhạc cụ chính theo 06 §7.1–7.2: chiêng Mường đánh ostinato so le (bộ 6 chiếc, cùng ngũ cung
# C D F G A), trống đồng (Đông Sơn: "tùng" trầm + vệt đồng sáng hơn nh_c1), sáo; đàn đá điểm xuyết. Thêm (giữ chất cả bộ):
# đàn bầu đáp + độc tấu trượt (chữ ký), dây gảy trầm, trống cơm "tình" nhẹ, nền rừng (lá xào xạc phồng/xẹp, chim gọi)
# thay sóng. Xoay quanh Xê (G): G A C D F — khác nh_c1 (Hò), nh_trum (Xự). Không nhịp chiêng Tây Nguyên (06 §7.1).
# Chiêng trầm (110–220 Hz) gần như mất trên loa điện thoại → lớp "chieng_cao" (bộ chiêng nhỏ quãng 8 trên) đỡ phách lẻ.
# Trùm phụ / trùm chương 3 vẫn nh_trum (06 §7.2: "cả 3 chương"); Miếu, Chợ dùng nh_lang (nhac_theo_phong).
# ---------------------------------------------------------------------------
C3_GOI = "G5:3^ A5:1 | D6:4~ | C6:2 A5:2 | G5:4"
C3_A = "G5:1 A5:.5 C6:.5 D6:1 C6:1 | A5:1.5 G5:.5 F5:2 | G5:1 A5:1 C6:1 A5:1 | G5:4"
C3_A2 = "G5:1 A5:.5 C6:.5 D6:1 F6:1 | D6:1.5 C6:.5 A5:2 | C6:1 A5:1 G5:1 F5:1 | G5:4"
C3_B = "D6:2 C6:1 D6:1 | F6:3 D6:1 | C6:1 A5:1 G5:1 A5:1 | D6:4"
C3_B2 = "F6:1.5 D6:.5 C6:1 D6:1 | G6:3 F6:1 | D6:1 C6:1 A5:1 C6:1 | G5:2 -:2"
C3_KHEP = "D6:4 | C6:2 A5:2 | G5:4 | -:4"
C3_DAP = "-:3 D5:1/ | F5:3 -:1 | -:2 C5:1 A4:1 | G4:4v"
C3_DOC = "G4:2^ A4:1/ C5:1 | D5:3~ -:1 | F5:1 D5:1 C5:1/ A4:1 | G4:4v"
# Ostinato chiêng (2 ô một vòng): (phách trong ô, bậc chiêng 0–5 = A2 C3 D3 F3 G3 A3, lực). Phách chẵn: chiêng "mẹ"
# G3/D3 giữ nhịp; phách lẻ: chiêng "con" xen kẽ (so le như dàn chiêng Mường — mỗi người một chiếc).
C3_CHIENG = [
    [(0.0, 4, 1.0), (0.5, 1, 0.45), (1.0, 2, 0.7), (1.5, 5, 0.45), (2.0, 4, 0.8), (2.5, 3, 0.45), (3.0, 2, 0.6),
     (3.5, 0, 0.5)],
    [(0.0, 4, 0.9), (0.5, 5, 0.45), (1.0, 3, 0.6), (1.5, 1, 0.45), (2.0, 2, 0.75), (2.5, 5, 0.45), (3.0, 4, 0.6),
     (3.5, 0, 0.5)],
]


def _chieng(b: BoDung, phach: float, bac: int, luc: float, lop: str = "chieng", quang8: int = 0) -> None:
    b.dat(lop, phach, nc.chieng_muong(bac, luc * float(b.rng.uniform(0.9, 1.0)), b.rng, quang8), 1.0,
          lech_ms=float(b.rng.uniform(0, 8)))


def _chim(b: BoDung, phach: float, luc: float, lop: str = "rung") -> None:
    """Chim rừng gọi: 2–3 tiếng hót ngắn vút lên (≈ 2,6 → 3,9 kHz, 70 ms, cách 110 ms) — nằm hẳn trong dải loa nhỏ."""
    so = int(b.rng.integers(2, 4))
    n = so_mau(0.12 * so + 0.1)
    t = np.arange(n) / SR
    x = np.zeros(n)
    f0 = 2600.0 + 300.0 * float(b.rng.uniform(-1, 1))
    for k in range(so):
        t0 = k * 0.11
        m = (t >= t0) & (t < t0 + 0.07)
        u = (t[m] - t0) / 0.07
        f = f0 * (1.0 + 0.5 * u) * (1.0 - 0.06 * k)
        x[m] = np.sin(math.pi * u) ** 2 * np.sin(2 * math.pi * np.cumsum(f) / SR) * (1.0 - 0.2 * k)
    b.dat(lop, phach, x, luc, lech_ms=float(b.rng.uniform(0, 40)))


def nh_c3(seed: int = 707) -> tuple[BanNhac, dict]:
    b = BoDung("nh_c3", "Rừng Thiêng", 104.0, 34, seed)
    goc = ["G2", "G2", "F2", "D2"]                       # vòng 4 ô: Xê – Xê – Xự... quanh Xê (G)
    nam = {"G2": "D3", "F2": "C3", "D2": "A2"}
    for o in range(34):
        p = o * 4
        mo = o < 2                                       # 2 ô mở: chiêng một mình + rừng
        cau = (o - 2) // 4 if not mo else -1
        vt = (o - 2) % 4 if not mo else o
        g = goc[vt]
        thua = cau in (0, 4)                             # câu gọi / câu độc tấu: thưa
        # --- chiêng Mường ostinato so le ---
        for ph, bac, luc in C3_CHIENG[o % 2]:
            if cau == 4 and ph % 1.0 != 0.0:             # câu độc tấu: chỉ chiêng mẹ (phách chẵn)
                continue
            _chieng(b, p + ph, bac, luc * (0.75 if mo else 1.0))
            if ph % 1.0 != 0.0 and not mo:               # chiêng con quãng 8 trên đỡ phách lẻ (loa nhỏ)
                _chieng(b, p + ph, bac, luc * 0.55, "chieng_cao", 1)
        # --- trống đồng (Đông Sơn) ---
        if mo:
            if o == 1:
                _trong_dong(b, p + 3, 0.55, 66.0, kim=1.6)
        elif thua:
            _trong_dong(b, p, 0.85, 66.0, kim=1.6)
            if vt % 2 == 1:
                _trong_dong(b, p + 2.5, 0.5, 66.0, kim=1.6)
        else:
            _trong_dong(b, p, 1.0, 68.0, kim=1.6)
            _trong_dong(b, p + 1.5, 0.5, 68.0, kim=1.6)
            _trong_dong(b, p + 2.5, 0.7, 68.0, kim=1.6)
            _com(b, p + 1, True, 0.5)
            _com(b, p + 3, True, 0.55)
            _com(b, p + 3.5, False, 0.35)
            if vt == 3 and cau in (2, 6):                # dồn trống đồng cuối câu
                for k in range(4):
                    _trong_dong(b, p + 2 + k * 0.5, 0.45 + 0.1 * k, 70.0, kim=1.8)
        if o == 33:                                      # dồn về đầu bản (ô mở thưa → cần đà)
            for k in range(6):
                _com(b, p + 2.5 + k * 0.25, k % 2 == 1, 0.35 + 0.06 * k)
        # --- phách tre thưa (tiếng tre rừng) ---
        if not mo and not thua:
            for k in (0.5, 1.5, 2.5, 3.5):
                _phach(b, p + k, 0.4)
        # --- dây gảy trầm ---
        if not mo and not thua:
            _bass(b, p, g, 1.5, 0.8)
            _bass(b, p + 1.5, nam[g], 1.0, 0.55)
            _bass(b, p + 2.5, g, 1.0, 0.65)
            _bass(b, p + 3.5, nam[g], 0.5, 0.45)
        elif not mo and vt in (0, 2):
            _bass(b, p, "G2" if vt == 0 else "F2", 7.5, 0.55)
        # --- cồng mở câu gọi / câu độc tấu ---
        if not mo and vt == 0 and cau in (0, 4):
            b.dat("kim", p, nc.cong(98.0, 0.6, 3.0, b.rng), 1.0)
        # --- rừng: chim gọi thưa ---
        if o % 2 == 0:
            _chim(b, p + float(b.rng.choice([0.75, 1.5, 2.25, 3.0])), 0.16 + 0.08 * float(b.rng.uniform()))
        if o % 5 == 3:
            _chim(b, p + 3.25, 0.12)

    # --- giai điệu --- (phách bắt đầu câu c = 8 + 16 c)
    def pc(c: int) -> float:
        return 8.0 + 16.0 * c

    b.giai_dieu("dada", 0, "G5:1 -:1 D6:1 -:1 | -:2 C6:1 -:1", "dan_da", 0.5)          # ô mở: đàn đá điểm xuyết
    b.giai_dieu("sao", pc(0), C3_GOI, "sao", 0.65)                                   # câu 0: sáo gọi giữa rừng
    b.giai_dieu("sao", pc(1), C3_A, "sao", 0.95)                                     # câu 1
    b.giai_dieu("sao", pc(2), C3_A2, "sao", 0.95)                                    # câu 2: sáo + đàn bầu đáp
    b.giai_dieu("bau", pc(2), C3_DAP, "dan_bau", 0.7)
    b.giai_dieu("sao", pc(3), C3_B, "sao", 1.0)                                      # câu 3: lên cao
    b.giai_dieu("bau", pc(4), C3_DOC, "dan_bau", 0.9, ngan=0.9)                      # câu 4: đàn bầu độc tấu (chữ ký)
    b.giai_dieu("dada", pc(4), "-:1.5 G5:1 -:1.5 | -:4 | -:1.5 D6:1 -:1.5 | -:2 A5:1 -:1", "dan_da", 0.45)
    b.giai_dieu("sao", pc(5), C3_A, "sao", 0.95)                                     # câu 5: sáo + bè đàn bầu thấp
    b.giai_dieu("bau", pc(5), "-:2 G4:1~ A4:1 | -:4 | -:2 C5:1/ D5:1 | -:4", "dan_bau", 0.6)
    b.giai_dieu("sao", pc(6), C3_B2, "sao", 1.0)                                     # câu 6: đỉnh
    b.giai_dieu("bau", pc(6), "-:4 | D5:3~ -:1 | -:4 | G4:2 -:2", "dan_bau", 0.55)
    b.giai_dieu("sao", pc(7), C3_KHEP, "sao", 0.7)                                   # câu 7: khép, về ô mở
    b.giai_dieu("bau", pc(7), "-:4 | -:2 A4:2^ | G4:4v | -:4", "dan_bau", 0.6)

    # --- nền rừng: lá xào xạc (tuần hoàn, 6 lần phồng/xẹp mỗi vòng bản) + gió trầm rất nhẹ ---
    n = b.ban.n
    la = nhieu_tuan_hoan(n, b.rng, 1200.0, 7000.0, doc=-2.0)
    gio = nhieu_tuan_hoan(n, b.rng, 150.0, 900.0, doc=-3.0)
    pha = 2 * math.pi * np.arange(n) / n
    la *= 0.45 + 0.35 * np.sin(6 * pha) + 0.2 * np.sin(17 * pha + 0.7)
    gio *= 0.6 + 0.4 * np.sin(3 * pha + 2.0)
    nen = la + 0.6 * gio
    b.dat_nen("nen", nen / (np.max(np.abs(nen)) + 1e-9))
    ban = b.xong()
    # tiếng gõ (phách, trống cơm) đỉnh nhọn: nén đỉnh mềm (không nhớ trạng thái → lặp vẫn liền) như nh_c2
    for ten in ("go",):
        if ten in ban.lop:
            x = ban.lop[ten]
            ban.lop[ten] = nen_dinh_mem(x, 0.5 * float(np.max(np.abs(x))))
    he_so = {"chieng": 1.1, "chieng_cao": 1.6, "trong": 0.95, "sao": 0.75, "bau": 1.05, "tram": 0.5, "go": 1.1,
             "kim": 0.8, "dada": 0.8, "rung": 0.7, "nen": 0.16}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_ket — Rồng Tiên (06 §7.2): 60 BPM, 18 ô = 72,0 s đúng — tranh truyện, lời kết (Lạc Long Quân gặp Âu Cơ)
# 06 §7.2 xếp nh_ket trong "6 bản lặp" → bản LẶP (lap = true), nối liền như nhạc chương: màn lời kết đọc lâu bao nhiêu
# cũng không tắt nhạc giữa chừng. Ngũ cung C D F G A quanh Hò (C) — "về nhà", khép vòng với nh_lang / nh_c1.
# Nhạc cụ chính theo 06: đàn bầu độc tấu, sáo. Thêm (trang nghiêm, ấm): dây gảy trầm ngân dài, trống đồng "tùng" khẽ mở
# mỗi câu, cồng trầm mở bản, chuông đồng nhỏ; nền biển (Rồng) + gió núi (Tiên) rất khẽ — hai cõi gặp nhau.
# Cấu trúc: 2 ô sáo gọi + 4 câu × 4 ô (đàn bầu hát — sáo đáp — hai tiếng hòa — đàn bầu khép về Hò).
# ---------------------------------------------------------------------------
KET_GOI = "G5:3^ A5:1 | C6:4~"
KET_A = "C5:2^ D5:1 F5:1 | G5:3~ A5:1 | G5:1.5 F5:.5 D5:1 C5:1/ | D5:4v"
KET_SAO = "A5:3~ G5:1 | C6:2 A5:1 G5:1 | F5:2~ G5:1 A5:1 | G5:4"
KET_DAP = "-:3 C5:1 | -:3 D5:1/ | F5:2 -:2 | -:2 A4:1~ C5:1"
KET_A2 = "C5:2^ D5:1 F5:1 | G5:2~ A5:1 C6:1 | A5:1.5 G5:.5 F5:1 D5:1 | C5:4v"
KET_TREN = "C6:4~ | D6:4 | A5:4~ | G5:4"
KET_KHEP = "A4:2^ C5:1/ D5:1 | F5:3~ -:1 | D5:1 C5:1 A4:1/ G4:1 | C5:4v"


def nh_ket(seed: int = 808) -> tuple[BanNhac, dict]:
    b = BoDung("nh_ket", "Rồng Tiên", 60.0, 18, seed)
    goc = ["C2", "C2", "F2", "G2"]
    nam = {"C2": "G2", "F2": "C3", "G2": "D3"}
    for o in range(18):
        p = o * 4
        mo = o < 2
        vt = (o - 2) % 4 if not mo else o
        cau = (o - 2) // 4 if not mo else -1
        g = goc[vt]
        # --- dây gảy trầm ngân (kiểu đàn đáy, chậm) ---
        if mo:
            if o == 0:
                _bass(b, p, "C2", 7.5, 0.5)
        else:
            _bass(b, p, g, 2.5, 0.6)
            _bass(b, p + 2.5, nam[g], 1.5, 0.4)
        # --- trống đồng "tùng" khẽ mở mỗi câu, trống cơm vỗ nhẹ phách 3 ---
        if not mo and vt == 0:
            _trong_dong(b, p, 0.55, 64.0, kim=1.3)
        if not mo and cau in (1, 2):
            _com(b, p + 2, False, 0.3)
            _com(b, p + 3.5, True, 0.18)
        if o == 17:                                      # dẫn nhẹ về ô mở
            _com(b, p + 3, False, 0.25)
        # --- cồng trầm mở bản, chuông đồng nhỏ đầu câu 2 và câu khép ---
        if o == 0:
            b.dat("kim", p, nc.cong(131.0, 0.5, 3.0, b.rng), 1.0)
        if o in (10, 14):
            b.dat("kim", p, nc.chuong(hz("C6"), 0.35, 0.9), 1.0)
            b.dat("kim", p + 0.5, nc.chuong(hz("G5"), 0.25, 0.8), 1.0)

    def pc(c: int) -> float:
        return 8.0 + 16.0 * c

    b.giai_dieu("sao", 0, KET_GOI, "sao", 0.6)                                       # ô mở: sáo gọi từ xa
    b.giai_dieu("bau", pc(0), KET_A, "dan_bau", 1.0, ngan=0.9)                       # câu 0: đàn bầu hát
    b.giai_dieu("sao", pc(1), KET_SAO, "sao", 0.85)                                  # câu 1: sáo đáp, đàn bầu đỡ
    b.giai_dieu("bau", pc(1), KET_DAP, "dan_bau", 0.65)
    b.giai_dieu("bau", pc(2), KET_A2, "dan_bau", 1.0, ngan=0.9)                      # câu 2: hai tiếng hòa
    b.giai_dieu("sao", pc(2), KET_TREN, "sao", 0.4)
    b.giai_dieu("bau", pc(3), KET_KHEP, "dan_bau", 0.95, ngan=1.0)                   # câu 3: khép về Hò

    n = b.ban.n
    b.dat_nen("song", nc.song_nen(n, b.rng, n / 9.0, sau=0.5))                       # 9 con sóng mỗi vòng (8 s/sóng)
    gio = nhieu_tuan_hoan(n, b.rng, 300.0, 2500.0, doc=-3.0)
    pha = 2 * math.pi * np.arange(n) / n
    gio *= 0.6 + 0.4 * np.sin(4 * pha + 1.3)
    b.dat_nen("gio", gio / (np.max(np.abs(gio)) + 1e-9))
    ban = b.xong()
    tre = b.mau(0.75)                                    # vang rộng (đình làng / núi): dội 3/4 phách = 0,75 s
    for ten, ph in (("sao", 0.3), ("bau", 0.25)):
        ban.lop[ten] = _vang_hang(ban.lop[ten], tre, ph, lan=3, fc=3200.0)
    he_so = {"bau": 1.1, "sao": 0.8, "tram": 0.55, "trong": 0.8, "kim": 0.7, "song": 0.16, "gio": 0.1}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_c4 — Bến Phong Châu (1.1 "Bọc trăm trứng", docs/10 §4 #15): 90 BPM, 30 ô = 80,0 s đúng — phòng chương 4 (Phong
# Châu, bến nước trung du; Âu Cơ cùng các con). 30 ô = 2 ô mở (nước chảy + dây gảy một mình) + 7 câu × 4 ô.
# Cùng ngũ cung C D F G A, xoay quanh Cống (A): A C D F G — khác nh_c1 (Hò), nh_trum (Xự), nh_c3 (Xê); dịu, hơi buồn
# (mẹ chia con) mà vẫn có đà cho phòng chiến đấu. Nhạc cụ trong bộ (06 §7.1): sáo dẫn (Âu Cơ — giống Tiên, chim), trống
# đồng (Phong Châu = đất Văn Lang, Đông Sơn), dây gảy cao chạy móc liền như nước chảy (kiểu gảy lướt; Karplus–Strong
# của `day_gay`, cùng hàm bè trầm) + lướt ngũ cung cuối mỗi câu, đàn bầu đáp + độc tấu trượt (chữ ký), chiêng Mường
# mở câu (trung du Phú Thọ — chỉ đánh mở câu, không ostinato như nh_c3), cồng mở câu thưa, đàn đá điểm xuyết (06: chỉ
# điểm xuyết), dây gảy trầm, trống cơm "tình", phách tre ở câu căng; nền sông (dòng nước + róc rách), chim, giọt nước.
# Trùm phụ (Ngạc Ngư) / trùm (Giao Long) chương 4 vẫn nh_trum như chương 1–3; Miếu, Chợ dùng nh_lang (nhac_theo_phong).
# ---------------------------------------------------------------------------
C4_GOI = "A5:3^ C6:1 | D6:2~ C6:1 A5:1 | G5:3 -:1 | A5:4"
C4_A = "A5:1 C6:.5 D6:.5 C6:1 A5:1 | G5:1.5 A5:.5 C6:2 | D6:1 C6:1 A5:1 G5:1 | A5:4"
C4_A2 = "A5:1 C6:.5 D6:.5 F6:1 D6:1 | C6:1.5 D6:.5 A5:2 | G5:1 F5:1 G5:1 C6:1 | A5:4"
C4_B = "D6:1.5 F6:.5 G6:2 | F6:1 D6:1 C6:2 | D6:1 C6:1 A5:1 C6:1 | D6:4"
C4_B2 = "G6:1.5 F6:.5 D6:1 F6:1 | A6:3 G6:1 | F6:1 D6:1 C6:1 D6:1 | A5:2 -:2"
C4_KHEP = "C6:4 | A5:2 G5:2 | A5:4 | -:4"
C4_DAP = "-:3 C5:1/ | D5:3 -:1 | -:2 G4:1 C5:1 | A4:4v"
C4_DOC = "A4:2^ C5:1/ D5:1 | F5:3~ -:1 | D5:1 C5:1 A4:1/ G4:1 | A4:4v"
# dây gảy cao chạy móc (8 móc mỗi ô) theo gốc của ô — chỉ nốt trong thang C D F G A
C4_GON = {"A1": ["A4", "C5", "D5", "A5", "G5", "D5", "C5", "D5"],
          "F2": ["F4", "A4", "C5", "F5", "D5", "C5", "A4", "C5"],
          "G2": ["G4", "C5", "D5", "G5", "F5", "D5", "C5", "D5"]}
C4_LUOT = ["A4", "C5", "D5", "F5", "G5", "A5", "C6", "D6"]      # lướt ngũ cung lên (móc kép, 2 phách cuối ô)


def _tranh(b: BoDung, phach: float, ten: str, dai_phach: float, luc: float) -> None:
    """Dây gảy cao (kiểu gảy lướt như nước chảy): cùng `day_gay` của bè trầm, sáng hơn, ngân thêm 0,45 s."""
    b.dat("tranh", phach, nc.day_gay(ten, b.giay(dai_phach) + 0.45, luc, 0.75, b.rng), 1.0,
          lech_ms=float(b.rng.uniform(0, 5)))


def nh_c4(seed: int = 909) -> tuple[BanNhac, dict]:
    b = BoDung("nh_c4", "Bến Phong Châu", 90.0, 30, seed)
    goc = ["A1", "A1", "F2", "G2"]                       # vòng 4 ô: Cống – Cống – Xang – Xê, về Cống
    nam = {"A1": "D2", "F2": "C3", "G2": "D3"}
    for o in range(30):
        p = o * 4
        mo = o < 2                                       # 2 ô mở: nước chảy + dây gảy một mình
        cau = (o - 2) // 4 if not mo else -1
        vt = (o - 2) % 4 if not mo else o
        g = goc[vt]
        thua = cau in (0, 4)                             # câu gọi / câu độc tấu: thưa
        # --- dây gảy cao chạy móc (nước chảy); cuối câu căng: lướt ngũ cung lên ---
        luot = not mo and not thua and vt == 3 and cau != 6
        hinh = C4_GON[g]
        for k in range(8):
            if luot and k >= 4:
                continue
            if (mo or thua) and k % 2 == 1:
                continue
            if k == 0 and not mo and vt == 0 and not thua:   # phách 1 đầu câu là của chiêng mở câu (khỏi chồng đỉnh)
                continue
            luc = 0.55 if k % 4 == 0 else (0.42 if k % 2 == 0 else 0.32)
            _tranh(b, p + k * 0.5, hinh[k], 0.5, luc * (0.75 if mo else 1.0))
        if luot:
            for k, ten in enumerate(C4_LUOT):
                _tranh(b, p + 2 + k * 0.25, ten, 0.4, 0.3 + 0.04 * k)
        # --- trống đồng (Đông Sơn — đất Văn Lang) + trống cơm ---
        if mo:
            if o == 1:
                _trong_dong(b, p + 3, 0.5, 74.0, kim=1.4)
        elif thua:
            _trong_dong(b, p, 0.8, 72.0, kim=1.4)
            if vt % 2 == 1:
                _trong_dong(b, p + 2.5, 0.45, 72.0, kim=1.4)
        else:
            _trong_dong(b, p, 1.0, 74.0, kim=1.4)
            _trong_dong(b, p + 1.5, 0.45, 74.0, kim=1.4)
            _trong_dong(b, p + 2, 0.75, 74.0, kim=1.4)
            _com(b, p + 1, True, 0.5)
            _com(b, p + 3, True, 0.5)
            _com(b, p + 3.5, False, 0.35)
            if vt == 3 and cau in (3, 5):                # dồn trống đồng cuối câu căng
                for k in range(4):
                    _trong_dong(b, p + 2 + k * 0.5, 0.45 + 0.1 * k, 76.0, kim=1.6)
        if o == 29:                                      # dồn nhẹ về ô mở
            for k in range(6):
                _com(b, p + 2.5 + k * 0.25, k % 2 == 1, 0.33 + 0.06 * k)
        # --- phách tre ở các câu có đà ---
        if cau in (2, 3, 5, 6):
            for k in (0.5, 1.5, 2.5, 3.5):
                _phach(b, p + k, 0.35)
        # --- dây gảy trầm ---
        if not mo and not thua:
            _bass(b, p, g, 1.5, 0.8)
            _bass(b, p + 1.5, nam[g], 1.0, 0.55)
            _bass(b, p + 2.5, g, 1.0, 0.65)
            _bass(b, p + 3.5, g[:-1] + str(int(g[-1]) + 1), 0.5, 0.45)
        elif (mo and o == 0) or (not mo and vt in (0, 2)):
            _bass(b, p, "F2" if (not mo and vt == 2) else "A1", 7.5, 0.55)
        # --- chiêng Mường mở câu (mẹ A3 + D3; chiếc nhỏ quãng 8 trên đỡ loa điện thoại); cồng mở câu thưa ---
        if not mo and vt == 0 and not thua:
            _chieng(b, p, 5, 0.6)
            _chieng(b, p + 2, 2, 0.45)
            _chieng(b, p, 5, 0.35, "chieng", 1)
        if o == 0 or (not mo and vt == 0 and thua):
            b.dat("kim", p, nc.cong(110.0, 0.6, 3.0, b.rng), 1.0)
        # --- bến nước: chim gọi thưa, giọt nước ---
        if o % 3 == 1:
            _chim(b, p + float(b.rng.choice([0.75, 1.5, 2.5])), 0.12 + 0.06 * float(b.rng.uniform()), lop="chim")
        if o % 4 == 2:
            _giot(b, p + float(b.rng.choice([1.25, 2.75, 3.5])), 0.16, lop="nuoc")

    # --- giai điệu --- (phách bắt đầu câu c = 8 + 16 c)
    def pc(c: int) -> float:
        return 8.0 + 16.0 * c

    b.giai_dieu("dada", 0, "A5:1 -:1 D6:1 -:1 | -:2 C6:1 -:1", "dan_da", 0.45)         # ô mở: đàn đá điểm xuyết
    b.giai_dieu("sao", pc(0), C4_GOI, "sao", 0.65)                                   # câu 0: sáo gọi trên bến
    b.giai_dieu("bau", pc(0), "-:8 | A4:2^ C5:1/ D5:1 | -:4", "dan_bau", 0.55)
    b.giai_dieu("sao", pc(1), C4_A, "sao", 0.95)                                     # câu 1
    b.giai_dieu("sao", pc(2), C4_A2, "sao", 0.95)                                    # câu 2: sáo + đàn bầu đáp
    b.giai_dieu("bau", pc(2), C4_DAP, "dan_bau", 0.7)
    b.giai_dieu("sao", pc(3), C4_B, "sao", 1.0)                                      # câu 3: lên cao
    b.giai_dieu("bau", pc(3), "-:2 A4:1~ C5:1 | -:4 | -:2 D5:1/ F5:1 | -:4", "dan_bau", 0.55)
    b.giai_dieu("bau", pc(4), C4_DOC, "dan_bau", 0.9, ngan=0.9)                      # câu 4: đàn bầu độc tấu (chữ ký)
    b.giai_dieu("dada", pc(4), "-:1.5 A5:1 -:1.5 | -:4 | -:1.5 D6:1 -:1.5 | -:2 C6:1 -:1", "dan_da", 0.45)
    b.giai_dieu("sao", pc(5), C4_B2, "sao", 1.0)                                     # câu 5: đỉnh
    b.giai_dieu("bau", pc(5), "-:4 | A4:3~ -:1 | -:4 | G4:2 -:2", "dan_bau", 0.55)
    b.giai_dieu("sao", pc(6), C4_KHEP, "sao", 0.7)                                   # câu 6: khép, về ô mở
    b.giai_dieu("bau", pc(6), "-:4 | -:2 C5:2^ | A4:4v | -:4", "dan_bau", 0.6)

    # --- nền sông: dòng nước trầm phồng/xẹp (5 lần mỗi vòng bản) + róc rách sáng (tuần hoàn — mọi tần số điều biên
    # là bội nguyên của vòng bản nên mẫu cuối nối mẫu đầu) ---
    n = b.ban.n
    pha = 2 * math.pi * np.arange(n) / n
    dong = nhieu_tuan_hoan(n, b.rng, 180.0, 1600.0, doc=-3.0)
    dong *= 0.6 + 0.25 * np.sin(5 * pha + 0.3) + 0.15 * np.sin(11 * pha)
    rach = nhieu_tuan_hoan(n, b.rng, 1800.0, 6000.0, doc=-2.0)
    rach *= (0.5 + 0.5 * np.sin(53 * pha)) ** 3 * (0.6 + 0.4 * np.sin(7 * pha + 1.0))
    nen = dong + 0.5 * rach
    b.dat_nen("nen", nen / (np.max(np.abs(nen)) + 1e-9))
    ban = b.xong()
    tre = b.mau(0.75)                                    # vang thung sông trung du: dội 3/4 phách (0,5 s)
    for ten, ph in (("sao", 0.28), ("bau", 0.24)):
        ban.lop[ten] = _vang_hang(ban.lop[ten], tre, ph, lan=3, fc=3000.0)
    # phách tre + trống đồng: nén đỉnh mềm (không nhớ trạng thái → lặp vẫn liền) như nh_c2 / nh_c3 — tiếng "tùng" trùng
    # phách mạnh của dây gảy là đỉnh của cả bản; không nén thì phải hạ cả bản xuống dưới −18 LUFS để giữ ≤ −1 dBTP
    for ten in ("go", "trong"):
        x = ban.lop[ten]
        ban.lop[ten] = nen_dinh_mem(x, 0.5 * float(np.max(np.abs(x))))
    he_so = {"sao": 1.0, "tranh": 2.7, "bau": 1.45, "trong": 1.35, "chieng": 1.95, "tram": 0.77, "go": 2.1, "kim": 1.05,
             "dada": 1.25, "chim": 1.2, "nuoc": 1.5, "nen": 0.28}
    return ban, he_so


# ---------------------------------------------------------------------------
# nh_c5 — Trâu Sơn (1.2 "Ngựa sắt", docs/11 §2 #17): 96 BPM, 32 ô = 80,0 s đúng — phòng chương 5 (Vũ Ninh, chân núi
# Trâu Sơn; Thánh Gióng cưỡi ngựa sắt đánh giặc). 32 ô = 4 ô mở (trống trận + tù và gọi quân) + 7 câu × 4 ô.
# Cùng ngũ cung C D F G A, xoay quanh Xang (F): F G A C D — bậc còn lại chưa bản chương nào dùng (nh_c1 Hò, nh_trum Xự,
# nh_c3 Xê, nh_c4 Cống). Trận đánh giặc: khí thế mà trang nghiêm — trống đồng đi đều mỗi phách như quân hành, trống cơm
# "ta-ta" móc kép chen trước phách sau (vó ngựa phi "ta-ta-TÙNG"), chiêng Mường F3 / C3 phách 1 và 3 mỗi ô của câu có
# đà (chiêng con quãng 8 trên đỡ loa điện thoại), cồng trầm mỗi câu, tù và gọi quân ở ô mở và câu nghỉ, sáo dẫn, đàn
# bầu đáp + độc tấu trượt (chữ ký cả bộ), dây gảy trầm, phách tre ở câu căng; nền gió đồng + rền xa (quân đông).
# Câu 4 nửa nhịp (trống đi thưa, đàn bầu độc tấu) cho người chơi thở như nh_trum. Trùm phụ (Châu Chấu Chúa) / trùm
# (Yêu Khói Binh) chương 5 vẫn nh_trum; Miếu, Chợ dùng nh_lang (nhac_theo_phong).
# ---------------------------------------------------------------------------
C5_GOI = "C6:3^ D6:1 | F6:2~ D6:1 C6:1 | A5:3 -:1 | F5:4"
C5_A = "F5:1 A5:.5 C6:.5 D6:1 C6:1 | A5:1.5 G5:.5 F5:2 | G5:1 A5:1 C6:1 A5:1 | G5:4"
C5_A2 = "F5:1 A5:.5 C6:.5 D6:1 F6:1 | D6:1.5 C6:.5 A5:2 | G5:1 A5:1 G5:1 D5:1 | F5:4"
C5_B = "C6:1.5 D6:.5 F6:2 | D6:1 C6:1 A5:2 | C6:1 D6:1 F6:1 G6:1 | F6:4"
C5_B2 = "A6:1.5 G6:.5 F6:1 D6:1 | G6:3 F6:1 | D6:1 C6:1 A5:1 C6:1 | D6:2 -:2"
C5_KHEP = "C6:4 | A5:2 G5:2 | F5:4 | -:4"
C5_DAP = "-:3 A4:1/ | C5:3 -:1 | -:2 D5:1 C5:1 | F4:4v"
C5_DOC = "F4:2^ G4:1/ A4:1 | C5:3~ -:1 | A4:1 G4:1 F4:1/ D4:1 | F4:4v"
C5_TUVA = "C4:3 -:1 | F4:3 -:1 | C4:2 F4:2 | C5:4"


def nh_c5(seed: int = 1010) -> tuple[BanNhac, dict]:
    b = BoDung("nh_c5", "Trâu Sơn", 96.0, 32, seed)
    goc = ["F2", "F2", "D2", "C2"]                       # vòng 4 ô: Xang – Xang – Xự – Hò, về Xang
    nam = {"F2": "C3", "D2": "A2", "C2": "G2"}
    for o in range(32):
        p = o * 4
        mo = o < 4                                       # 4 ô mở: trống trận + tù và gọi quân
        cau = (o - 4) // 4 if not mo else -1
        vt = (o - 4) % 4 if not mo else o
        g = goc[vt]
        nghi = cau == 4                                  # câu nửa nhịp: đàn bầu độc tấu, trống thưa
        thua = cau == 0 or nghi
        # --- trống đồng đi đều (quân hành) + trống cơm "ta-ta" chen trước phách (vó ngựa phi) ---
        if mo:
            _trong_dong(b, p, 0.9, 66.0, kim=1.2)
            _trong_dong(b, p + 2, 0.7, 66.0, kim=1.2)
            if o >= 2:
                for k in (1, 3):
                    _trong_dong(b, p + k, 0.5, 70.0, kim=1.2)
            if o == 3:                                   # dồn vào câu đầu
                for k in range(8):
                    _com(b, p + 2 + k * 0.25, k % 2 == 1, 0.35 + 0.06 * k)
        elif thua:
            _trong_dong(b, p, 0.85, 66.0, kim=1.2)
            _trong_dong(b, p + 2, 0.6, 66.0, kim=1.2)
            _com(b, p + 3, False, 0.4)
        else:
            for k in range(4):
                _trong_dong(b, p + k, 1.0 if k % 2 == 0 else 0.7, 70.0, kim=1.4)
                _com(b, p + k + 0.5, True, 0.42)
                _com(b, p + k + 0.75, True, 0.34)
            if vt == 3 and cau in (3, 5):                # dồn trống đồng cuối câu căng
                for k in range(4):
                    _trong_dong(b, p + 2 + k * 0.5, 0.45 + 0.1 * k, 76.0, kim=1.6)
        if o == 31:                                      # dồn nhẹ về ô mở
            for k in range(6):
                _com(b, p + 2.5 + k * 0.25, k % 2 == 1, 0.33 + 0.06 * k)
        # --- phách tre ở các câu căng ---
        if cau in (2, 3, 5):
            for k in (0.5, 1.5, 2.5, 3.5):
                _phach(b, p + k, 0.35)
        # --- dây gảy trầm ---
        if not mo and not thua:
            _bass(b, p, g, 1.5, 0.8)
            _bass(b, p + 1.5, nam[g], 1.0, 0.55)
            _bass(b, p + 2.5, g, 1.0, 0.65)
            _bass(b, p + 3.5, g[:-1] + str(int(g[-1]) + 1), 0.5, 0.45)
        elif (mo and o % 2 == 0) or (not mo and vt in (0, 2)):
            _bass(b, p, "D2" if (not mo and vt == 2) else "F2", 7.5, 0.55)
        # --- chiêng Mường: F3 phách 1, C3 phách 3 ở câu có đà (trang nghiêm); câu thưa chỉ mở câu ---
        if not mo and not thua:
            _chieng(b, p, 3, 0.55)
            _chieng(b, p + 2, 1, 0.42)
            if vt == 0:
                _chieng(b, p, 3, 0.35, "chieng", 1)
        elif not mo and vt == 0:
            _chieng(b, p, 3, 0.5)
        # --- cồng trầm mỗi câu (và ô mở đầu) ---
        if o == 0 or (not mo and vt == 0):
            b.dat("kim", p, nc.cong(87.3 if thua or mo else 131.0, 0.6, 3.0, b.rng), 1.0)

    # --- giai điệu --- (phách bắt đầu câu c = 16 + 16 c)
    def pc(c: int) -> float:
        return 16.0 + 16.0 * c

    b.giai_dieu("tuva", 0, C5_TUVA, "tu_va", 0.55)                                   # ô mở: tù và gọi quân
    b.giai_dieu("sao", pc(0), C5_GOI, "sao", 0.7)                                    # câu 0: sáo gọi
    b.giai_dieu("bau", pc(0), "-:8 | F4:2^ G4:1/ A4:1 | -:4", "dan_bau", 0.55)
    b.giai_dieu("sao", pc(1), C5_A, "sao", 0.95)                                     # câu 1
    b.giai_dieu("sao", pc(2), C5_A2, "sao", 0.95)                                    # câu 2: sáo + đàn bầu đáp
    b.giai_dieu("bau", pc(2), C5_DAP, "dan_bau", 0.7)
    b.giai_dieu("sao", pc(3), C5_B, "sao", 1.0)                                      # câu 3: lên cao
    b.giai_dieu("bau", pc(3), "-:2 F4:1~ A4:1 | -:4 | -:2 C5:1/ D5:1 | -:4", "dan_bau", 0.55)
    b.giai_dieu("bau", pc(4), C5_DOC, "dan_bau", 0.9, ngan=0.9)                      # câu 4: đàn bầu độc tấu, nghỉ
    b.giai_dieu("tuva", pc(4) + 8, "C4:3 -:1 | F4:4", "tu_va", 0.4)
    b.giai_dieu("sao", pc(5), C5_B2, "sao", 1.0)                                     # câu 5: đỉnh
    b.giai_dieu("bau", pc(5), "-:4 | F4:3~ -:1 | -:4 | C5:2 -:2", "dan_bau", 0.55)
    b.giai_dieu("sao", pc(6), C5_KHEP, "sao", 0.7)                                   # câu 6: khép, về ô mở
    b.giai_dieu("bau", pc(6), "-:4 | -:2 A4:2^ | F4:4v | -:4", "dan_bau", 0.6)

    # --- nền đồng Vũ Ninh: gió quét phồng/xẹp (4 lần mỗi vòng) + rền xa (quân đông, dải trầm–trung) — tuần hoàn ---
    n = b.ban.n
    pha = 2 * math.pi * np.arange(n) / n
    gio = nhieu_tuan_hoan(n, b.rng, 400.0, 3000.0, doc=-3.0)
    gio *= 0.55 + 0.3 * np.sin(4 * pha + 0.7) + 0.15 * np.sin(9 * pha)
    ren = nhieu_tuan_hoan(n, b.rng, 150.0, 700.0, doc=-3.0)
    ren *= 0.7 + 0.3 * np.sin(3 * pha + 2.0)
    nen = gio + 0.6 * ren
    b.dat_nen("nen", nen / (np.max(np.abs(nen)) + 1e-9))
    ban = b.xong()
    tre = b.mau(0.75)                                    # vang chân núi: dội 3/4 phách
    for ten, ph in (("sao", 0.28), ("bau", 0.24), ("tuva", 0.3)):
        ban.lop[ten] = _vang_hang(ban.lop[ten], tre, ph, lan=3, fc=3000.0)
    # trống + phách: nén đỉnh mềm (không nhớ trạng thái → lặp vẫn liền) như nh_c4
    for ten in ("go", "trong"):
        x = ban.lop[ten]
        ban.lop[ten] = nen_dinh_mem(x, 0.5 * float(np.max(np.abs(x))))
    he_so = {"sao": 1.0, "bau": 1.45, "tuva": 0.6, "trong": 1.5, "chieng": 1.9, "tram": 0.77, "go": 2.1, "kim": 1.05,
             "nen": 0.2}
    return ban, he_so


# ---------------------------------------------------------------------------
# Đoạn ngắn (không lặp). Nhịp chỉ để đặt nốt theo phách; độ dài = số ô × nhịp (06 §7.2: st_thang 4 s, st_thua 3 s).
# ---------------------------------------------------------------------------
def st_thang(seed: int = 404) -> tuple[BanNhac, dict]:
    """Thắng lượt, 4 s (120 BPM × 2 ô): trống cơm dồn lên → cồng + trống đồng; đàn bầu chạy ngũ cung đi lên, ngân C6."""
    b = BoDung("st_thang", "Thắng lượt (đoạn ngắn)", 120.0, 2, seed)
    for k in range(8):                                           # dồn 0–1,75 phách
        _com(b, k * 0.25, k % 2 == 1, 0.4 + 0.07 * k)
    _trong_dong(b, 0.0, 0.6)
    _trong_dong(b, 2.0, 1.0, 66.0)
    _trong_dong(b, 5.0, 0.55, 66.0)
    b.dat("kim", 2.0, nc.cong(131.0, 1.0, 2.4, b.rng), 1.0)
    b.dat("kim", 2.0, nc.cong(196.0, 0.5, 2.0, b.rng), 1.0)
    b.giai_dieu("bau", 0, "C5:.5 D5:.5 F5:.5 G5:.5 A5:.5 C6:3.5~!", "dan_bau", 1.0, ngan=0.6)
    b.giai_dieu("bau2", 2.5, "G5:3.5", "dan_bau", 0.4, ngan=0.6)  # bè quãng 4 dưới, đỡ nốt ngân
    ban = b.xong(vong=False, tat_cuoi=0.35)
    return ban, {"bau": 1.0, "bau2": 0.8, "trong": 0.9, "kim": 0.55}


def st_thua(seed: int = 505) -> tuple[BanNhac, dict]:
    """Thua, 3 s (80 BPM × 1 ô): đàn bầu C5 buông xuống, rồi G4 trượt dài xuống D4 (về Xự, như nh_trum); cồng nhỏ G4
    ngân; tùng trống cơm trầm. Đặt ở quãng C5/G4 (không thấp hơn) để vẫn nghe ra trên loa điện thoại (thông cao 400 Hz)."""
    b = BoDung("st_thua", "Thua (đoạn ngắn)", 80.0, 1, seed)
    g1 = b.giay(0.75)
    b.dat("bau", 0.0, nc.dan_bau("C5", g1, 0.9, truot=[(0.0, 0.0), (g1 * 0.5, 0.0), (g1, -2.0)], rung=True,
                                 tat=1.2, ngan=0.25, rng=b.rng), 1.0)
    g2 = 1.5
    b.dat("bau", 1.0, nc.dan_bau("G4", g2, 1.0, truot=[(0.0, 0.0), (0.35, 0.0), (g2, -5.0)], rung=True,
                                 tat=1.2, ngan=0.4, rng=b.rng), 1.0)
    b.dat("kim", 1.0, nc.cong(392.0, 0.4, 1.8, b.rng), 1.0)
    _com(b, 0.0, False, 0.45)
    _com(b, 1.0, False, 0.35)
    ban = b.xong(vong=False, tat_cuoi=0.3)
    return ban, {"bau": 1.0, "kim": 0.6, "trong": 0.6}


BAN = {"nh_c1": nh_c1, "nh_c2": nh_c2, "nh_trum": nh_trum, "nh_lang": nh_lang, "st_thang": st_thang, "st_thua": st_thua,
       "nh_c3": nh_c3, "nh_ket": nh_ket, "nh_c4": nh_c4, "nh_c5": nh_c5}
KHONG_LAP = {"st_thang", "st_thua"}   # đoạn ngắn: `lap = false` trong danh_sach.json, không cộng vòng, mẫu cuối về 0
LOP_PHU = {"nh_trum": ["lop2"]}   # lớp xuất thành file riêng `<id>_<lop>.ogg`
LOC_CAO_LOP = {"lop2": 200.0}      # tần số lọc cao (Hz) riêng của lớp phụ khi xuất (mặc định 30 Hz như bản chính)
TRAN_LOP = {"lop2": -7.0}          # trần đỉnh mềm (dBFS) của lớp phụ khi xuất — xem nen_dinh_mem


def nen_dinh_mem(x: np.ndarray, tran: float, goi: float = 0.5) -> np.ndarray:
    """Nén đỉnh mềm không nhớ trạng thái: dưới `goi`·tran giữ nguyên, trên đó uốn tanh tiệm cận `tran` (tuyến tính).
    Không nhớ trạng thái nên bản lặp vẫn lặp liền mạch."""
    nguong = goi * tran
    a = np.abs(x)
    du = tran - nguong
    y = np.where(a <= nguong, a, nguong + du * np.tanh((a - nguong) / du))
    return np.sign(x) * y
