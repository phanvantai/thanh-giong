# -*- coding: utf-8 -*-
"""Nhạc (06 §7.2). M1: `nh_c1` (Biển Đông Dậy Sóng) và `nh_trum` (Trừ Yêu, 2 lớp).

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
from chung import SR, bao_hoa_mem, hz, lufs, midi, so_mau, tu_db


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

    def xong(self) -> BanNhac:
        n = self.ban.n
        for ten, b in self._dem.items():
            y = b[:n].copy()
            duoi = b[n:]
            # cộng vòng (có thể dài hơn n nếu bản ngắn — cộng nhiều vòng)
            for i in range(0, len(duoi), n):
                doan = duoi[i:i + n]
                y[:len(doan)] += doan
            self.ban.lop[ten] = y
        return self.ban

    # --- giai điệu đàn bầu / sáo bằng chuỗi -------------------------------------------------
    def giai_dieu(self, lop: str, bat_dau: float, chuoi: str, nhac_cu: str = "dan_bau", he_so: float = 1.0,
                  dich: int = 0, ngan: float | None = None) -> float:
        """Đặt một câu giai điệu; trả về phách kết thúc. `dich`: dịch nửa cung (chuyển giọng/quãng 8)."""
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
            luc = 1.0 if "!" in dau else 0.82
            luc *= float(self.rng.uniform(0.94, 1.0))
            if nhac_cu == "dan_bau":
                x = nc.dan_bau(m, g, luc, truot=truot, rung=g > 0.25, tat=1.2,
                               ngan=ngan if ngan is not None else min(0.5, 0.15 + g * 0.5), rng=self.rng)
            elif nhac_cu == "sao":
                x = nc.sao_truc(m, g * 0.97, luc, self.rng, truot=truot if dau else None)
            elif nhac_cu == "tu_va":
                x = nc.tu_va(m, g, luc, self.rng)
            elif nhac_cu == "dan_da":
                x = nc.dan_da(m, luc)
            else:
                raise ValueError(nhac_cu)
            self.dat(lop, p, x, he_so, lech_ms=float(self.rng.uniform(0.0, 6.0)))
            p += dai
        return p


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


def hoan_thien(x: np.ndarray, muc_lufs: float = -18.0) -> tuple[np.ndarray, float]:
    """Lọc cao 30 Hz (tuần hoàn), méo mềm rất nhẹ, đưa về `muc_lufs`. Trả (tín hiệu, hệ số khuếch đại đã dùng)."""
    sos = signal.butter(2, 30.0 / (SR / 2), btype="highpass", output="sos")
    x = _loc_vong(x, sos)
    l = lufs(x, vong=True)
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


BAN = {"nh_c1": nh_c1, "nh_trum": nh_trum}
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
