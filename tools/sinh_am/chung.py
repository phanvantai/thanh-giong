# -*- coding: utf-8 -*-
"""Hàm nền xử lý âm dùng chung cho tools/sinh_am/ (06 §7.1).

Mọi tín hiệu là mảng numpy float64, mono, 44,1 kHz, biên độ danh nghĩa [-1, 1].
Không dùng RNG toàn cục: mọi hàm ngẫu nhiên nhận `rng` (numpy Generator) để chạy lại ra đúng file cũ.
"""

from __future__ import annotations

import math
import wave

import numpy as np
from scipy import signal

SR = 44100  # tần số lấy mẫu (06 §7.1)

# ---------------------------------------------------------------------------
# Cao độ — ngũ cung Bắc Hò–Xự–Xang–Xê–Cống ≈ C D F G A (06 §7.1)
# ---------------------------------------------------------------------------
_TEN_NOT = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(ten: str) -> float:
    """'C4' → 60, 'F#3' → 54, 'Bb2' → 46."""
    chu = ten[0].upper()
    i = 1
    lech = 0
    while i < len(ten) and ten[i] in "#b":
        lech += 1 if ten[i] == "#" else -1
        i += 1
    quang = int(ten[i:])
    return 12 * (quang + 1) + _TEN_NOT[chu] + lech


def hz(ten_hoac_midi) -> float:
    """Tên nốt hoặc số MIDI → Hz (A4 = 440)."""
    m = midi(ten_hoac_midi) if isinstance(ten_hoac_midi, str) else float(ten_hoac_midi)
    return 440.0 * 2.0 ** ((m - 69.0) / 12.0)


def so_mau(giay: float) -> int:
    return int(round(giay * SR))


def thoi_gian(n: int) -> np.ndarray:
    return np.arange(n, dtype=np.float64) / SR


# ---------------------------------------------------------------------------
# Dao động
# ---------------------------------------------------------------------------
def pha_tu_tan_so(f: np.ndarray, pha0: float = 0.0) -> np.ndarray:
    """Tích phân tần số tức thời (Hz) → pha (rad). Dùng khi cao độ trượt."""
    return pha0 + 2.0 * math.pi * np.cumsum(f) / SR


def sin_pha(pha: np.ndarray, boi: float = 1.0) -> np.ndarray:
    return np.sin(boi * pha)


def rang_cua_bl(pha: np.ndarray, f: np.ndarray, so_hai: int = 40) -> np.ndarray:
    """Sóng răng cưa giới hạn dải (cộng hài, bỏ hài vượt Nyquist) → không răng cưa phổ."""
    ra = np.zeros_like(pha)
    for k in range(1, so_hai + 1):
        mat_na = (k * f) < (SR * 0.45)
        if not mat_na.any():
            break
        ra += np.where(mat_na, np.sin(k * pha) / k, 0.0)
    return ra * (2.0 / math.pi)


# ---------------------------------------------------------------------------
# Đường bao
# ---------------------------------------------------------------------------
def bao_tat(n: int, tan_cong: float, tat: float, nha: float = 0.01) -> np.ndarray:
    """Tấn công tuyến tính `tan_cong` s → tắt hàm mũ hằng số thời gian `tat` s → nhả về 0 trong `nha` s cuối."""
    t = thoi_gian(n)
    e = np.exp(-np.maximum(t - tan_cong, 0.0) / max(tat, 1e-4))
    if tan_cong > 0:
        e *= np.clip(t / tan_cong, 0.0, 1.0)
    return e * bao_nha(n, nha)


def bao_nha(n: int, nha: float) -> np.ndarray:
    """Hệ số 1 rồi giảm nửa-cos về 0 ở `nha` s cuối (chống tiếng tách ở đuôi)."""
    e = np.ones(n)
    k = min(n, max(1, so_mau(nha)))
    e[n - k:] = 0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, k)))
    return e


def bao_adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    """ADSR: giữ mức `s` tới trước `r` s cuối."""
    t = thoi_gian(n)
    e = np.full(n, s)
    if a > 0:
        e = np.where(t < a, t / a, e)
    if d > 0:
        mien_d = (t >= a) & (t < a + d)
        e = np.where(mien_d, 1.0 - (1.0 - s) * (t - a) / d, e)
    return e * bao_nha(n, r)


def mo_dau(x: np.ndarray, giay: float) -> np.ndarray:
    k = min(len(x), max(1, so_mau(giay)))
    y = x.copy()
    y[:k] *= 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, k)))
    return y


def duong_cong(n: int, diem: list[tuple[float, float]]) -> np.ndarray:
    """Nội suy nửa-cos qua các điểm (giây, giá trị) → đường cong mượt dài n mẫu (dùng cho trượt cao độ)."""
    t = thoi_gian(n)
    diem = sorted(diem)
    ra = np.full(n, diem[0][1])
    for (t0, v0), (t1, v1) in zip(diem, diem[1:]):
        if t1 <= t0:
            continue
        m = (t >= t0) & (t < t1)
        u = (t[m] - t0) / (t1 - t0)
        ra[m] = v0 + (v1 - v0) * 0.5 * (1.0 - np.cos(math.pi * u))
    ra[t >= diem[-1][0]] = diem[-1][1]
    return ra


# ---------------------------------------------------------------------------
# Lọc
# ---------------------------------------------------------------------------
def _sos(kieu: str, fc, bac: int = 2):
    nyq = SR / 2.0
    if isinstance(fc, (tuple, list)):
        w = [min(max(f / nyq, 1e-4), 0.999) for f in fc]
    else:
        w = min(max(fc / nyq, 1e-4), 0.999)
    return signal.butter(bac, w, btype=kieu, output="sos")


def loc_thap(x: np.ndarray, fc: float, bac: int = 2) -> np.ndarray:
    return signal.sosfilt(_sos("lowpass", fc, bac), x)


def loc_cao(x: np.ndarray, fc: float, bac: int = 2) -> np.ndarray:
    return signal.sosfilt(_sos("highpass", fc, bac), x)


def loc_dai(x: np.ndarray, f_thap: float, f_cao: float, bac: int = 2) -> np.ndarray:
    return signal.sosfilt(_sos("bandpass", (f_thap, f_cao), bac), x)


def svf(x: np.ndarray, fc: np.ndarray, q: float = 1.0, kieu: str = "dai") -> np.ndarray:
    """Bộ lọc biến trạng thái (Chamberlin, ổn định nhờ giới hạn f) với tần số cắt thay đổi theo mẫu.
    Dùng cho tiếng vút/sóng quét. Vòng lặp Python — chỉ dùng cho hiệu ứng ngắn (< ~3 s)."""
    fc = np.broadcast_to(np.asarray(fc, dtype=np.float64), x.shape)
    f = 2.0 * np.sin(np.pi * np.clip(fc, 10.0, SR / 6.0) / SR)
    damp = 1.0 / q
    lp = bp = 0.0
    ra = np.empty_like(x)
    chon = {"thap": 0, "dai": 1, "cao": 2}[kieu]
    for i in range(len(x)):
        hp = x[i] - lp - damp * bp
        bp += f[i] * hp
        lp += f[i] * bp
        ra[i] = (lp, bp, hp)[chon]
    return ra


# ---------------------------------------------------------------------------
# Nhiễu
# ---------------------------------------------------------------------------
def nhieu(n: int, rng: np.random.Generator) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, n)


def nhieu_tuan_hoan(n: int, rng: np.random.Generator, f_thap: float, f_cao: float, doc: float = 0.0) -> np.ndarray:
    """Nhiễu lọc dải tạo trong miền tần số trên đúng n mẫu → tuần hoàn chu kỳ n (nối đuôi–đầu không tách).
    `doc`: độ dốc phổ dB/octave (âm = trầm hơn, như tiếng sóng)."""
    k = np.fft.rfftfreq(n, 1.0 / SR)
    pho = rng.normal(size=k.size) + 1j * rng.normal(size=k.size)
    mat_na = np.zeros(k.size)
    trong = (k >= f_thap) & (k <= f_cao)
    mat_na[trong] = 1.0
    # sườn mềm 1/2 octave hai bên
    duoi = (k > f_thap / 1.41) & (k < f_thap)
    mat_na[duoi] = np.sin(0.5 * math.pi * np.log2(k[duoi] * 1.41 / f_thap) / 0.5) ** 2
    tren = (k > f_cao) & (k < f_cao * 1.41)
    mat_na[tren] = np.cos(0.5 * math.pi * np.log2(k[tren] / f_cao) / 0.5) ** 2
    if doc != 0.0:
        kk = np.maximum(k, 1.0)
        mat_na *= (kk / max(f_thap, 1.0)) ** (doc / 6.0206)
    pho *= mat_na
    pho[0] = 0.0
    x = np.fft.irfft(pho, n)
    return x / (np.max(np.abs(x)) + 1e-12)


# ---------------------------------------------------------------------------
# Ghép, trộn, chuẩn hóa
# ---------------------------------------------------------------------------
def dat(dich: np.ndarray, nguon: np.ndarray, vi_tri: int, he_so: float = 1.0) -> None:
    """Cộng `nguon` vào `dich` từ mẫu `vi_tri` (cắt nếu vượt cuối)."""
    if vi_tri >= len(dich):
        return
    k = min(len(nguon), len(dich) - vi_tri)
    dich[vi_tri:vi_tri + k] += he_so * nguon[:k]


def tron(*cap: tuple[np.ndarray, float]) -> np.ndarray:
    """tron((x, he_so), (y, he_so)...) → mảng dài bằng mảng dài nhất."""
    n = max(len(x) for x, _ in cap)
    ra = np.zeros(n)
    for x, g in cap:
        ra[:len(x)] += g * x
    return ra


def ghep(*doan: tuple[float, np.ndarray, float]) -> np.ndarray:
    """ghep((giay_bat_dau, tín hiệu, hệ số), ...) → một mảng chứa đủ mọi đoạn."""
    n = max(so_mau(t) + len(x) for t, x, _ in doan)
    ra = np.zeros(n)
    for t, x, g in doan:
        dat(ra, x, so_mau(t), g)
    return ra


def db(x: float) -> float:
    return 20.0 * math.log10(max(x, 1e-12))


def tu_db(d: float) -> float:
    return 10.0 ** (d / 20.0)


def dinh(x: np.ndarray) -> float:
    return float(np.max(np.abs(x))) if len(x) else 0.0


def dinh_that(x: np.ndarray) -> float:
    """Đỉnh thật xấp xỉ (lấy mẫu lại ×4, BS.1770 phụ lục 2)."""
    if len(x) < 8:
        return dinh(x)
    return float(np.max(np.abs(signal.resample_poly(x, 4, 1))))


def rms(x: np.ndarray) -> float:
    return float(np.sqrt(np.mean(x * x))) if len(x) else 0.0


def chuan_hoa_dinh(x: np.ndarray, muc_db: float) -> np.ndarray:
    p = dinh_that(x)
    return x * (tu_db(muc_db) / p) if p > 0 else x


def cat_lang(x: np.ndarray, nguong_db: float = -70.0) -> np.ndarray:
    """Bỏ phần lặng ở cuối (dưới ngưỡng), giữ 5 ms đệm, rồi nhả mềm 5 ms."""
    nguong = tu_db(nguong_db) * max(dinh(x), 1e-9)
    con = np.nonzero(np.abs(x) > nguong)[0]
    if len(con) == 0:
        return x[:1]
    cuoi = min(len(x), con[-1] + so_mau(0.005))
    y = x[:cuoi].copy()
    return y * bao_nha(len(y), 0.005)


def bao_hoa_mem(x: np.ndarray, do: float = 1.0) -> np.ndarray:
    """Méo mềm tanh (không nhớ trạng thái → không phá tính tuần hoàn khi dùng cho nhạc lặp)."""
    if do <= 0:
        return x
    return np.tanh(do * x) / math.tanh(do)


# ---------------------------------------------------------------------------
# Độ to — ITU-R BS.1770-4 (K-weighting + cổng), mono
# ---------------------------------------------------------------------------
def _k_weighting():
    # Kệ cao +4 dB @1500 Hz, Q=1/√2 (giai đoạn 1) + lọc cao 38 Hz, Q=0,5 (giai đoạn 2)
    w0 = 2 * math.pi * 1500.0 / SR
    A = 10 ** (4.0 / 40)
    al = math.sin(w0) / (2 * (1 / math.sqrt(2)))
    cs = math.cos(w0)
    b = [A * ((A + 1) + (A - 1) * cs + 2 * math.sqrt(A) * al),
         -2 * A * ((A - 1) + (A + 1) * cs),
         A * ((A + 1) + (A - 1) * cs - 2 * math.sqrt(A) * al)]
    a = [(A + 1) - (A - 1) * cs + 2 * math.sqrt(A) * al,
         2 * ((A - 1) - (A + 1) * cs),
         (A + 1) - (A - 1) * cs - 2 * math.sqrt(A) * al]
    w0 = 2 * math.pi * 38.0 / SR
    al = math.sin(w0) / (2 * 0.5)
    cs = math.cos(w0)
    b2 = [(1 + cs) / 2, -(1 + cs), (1 + cs) / 2]
    a2 = [1 + al, -2 * cs, 1 - al]
    return (np.array(b) / a[0], np.array(a) / a[0]), (np.array(b2) / a2[0], np.array(a2) / a2[0])


def lufs(x: np.ndarray, vong: bool = False) -> float:
    """Độ to tích hợp (LUFS). `vong=True`: coi x tuần hoàn (nhạc lặp) — lọc trên bản nối 2 lần, đo bản sau."""
    (b1, a1), (b2, a2) = _k_weighting()
    y = np.concatenate([x, x]) if vong else x
    y = signal.lfilter(b2, a2, signal.lfilter(b1, a1, y))
    if vong:
        y = y[len(x):]
    khoi = so_mau(0.4)
    buoc = so_mau(0.1)
    if len(y) < khoi:
        z = [float(np.mean(y * y))]
    else:
        z = [float(np.mean(y[i:i + khoi] ** 2)) for i in range(0, len(y) - khoi + 1, buoc)]
    z = np.array(z)
    l = -0.691 + 10 * np.log10(np.maximum(z, 1e-20))
    z = z[l > -70.0]
    if len(z) == 0:
        return -120.0
    tuong_doi = -0.691 + 10 * math.log10(np.mean(z)) - 10.0
    l = -0.691 + 10 * np.log10(np.maximum(z, 1e-20))
    z = z[l > tuong_doi]
    return -0.691 + 10 * math.log10(np.mean(z))


# ---------------------------------------------------------------------------
# Ghi / đọc WAV 16-bit
# ---------------------------------------------------------------------------
def ghi_wav(duong_dan: str, x: np.ndarray) -> None:
    y = np.clip(np.round(x * 32767.0), -32767, 32767).astype("<i2")
    with wave.open(duong_dan, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(y.tobytes())


def doc_wav(duong_dan: str) -> tuple[np.ndarray, int]:
    with wave.open(duong_dan, "rb") as w:
        sr = w.getframerate()
        kenh = w.getnchannels()
        rong = w.getsampwidth()
        du_lieu = w.readframes(w.getnframes())
    if rong != 2:
        raise ValueError(f"{duong_dan}: chỉ đọc WAV 16-bit")
    y = np.frombuffer(du_lieu, dtype="<i2").astype(np.float64) / 32768.0
    if kenh > 1:
        y = y.reshape(-1, kenh).mean(axis=1)
    return y, sr
