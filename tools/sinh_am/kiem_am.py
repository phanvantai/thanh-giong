#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kiểm âm lượng và độ sạch của mọi file trong assets/am/ (06 §7.4).

    python3 tools/sinh_am/kiem_am.py            # in bảng, mã thoát 1 nếu có lỗi
    python3 tools/sinh_am/kiem_am.py --json     # in kết quả JSON (cho test/CI)

Luật:
- Mọi file: không clipping (không mẫu nào chạm ±1,0; đỉnh thật ≤ −1 dBTP), không DC (trung bình |x| < 0,002),
  mẫu đầu và cuối gần 0 (hiệu ứng: |x| ≤ 0,01 — không tiếng tách khi bắt đầu/kết thúc).
- Hiệu ứng: đỉnh ≤ −3 dBFS (+0,3 dB dung sai); đúng 44,1 kHz mono 16-bit; dài ≤ 5 s.
- Đoạn ngắn không lặp (`lap = false`, st_thang / st_thua): như nhạc nhưng LUFS đo không nối vòng, không kiểm chỗ nối,
  mẫu đầu/cuối phải về 0 (|x| ≤ 0,01).
- Nhạc (đọc bản OGG đã giải mã bằng oggdec — đúng thứ người chơi nghe): độ to −18 LUFS ± 1; dài đúng số nguyên ô nhịp
  (± 1 khung Vorbis); **chỗ nối lặp** (mẫu cuối → mẫu đầu) không có bước nhảy bất thường: |x[0] − x[N−1]| không vượt
  phân vị 99,99 của |Δx| toàn bản, và năng lượng 10 ms quanh chỗ nối khớp năng lượng 10 ms liền kề (không hụt/vọt
  > 6 dB); nhạc nhiều lớp: tổng các lớp không clipping.
- **Loa nhỏ** (loa điện thoại/MacBook cắt dưới ~300–400 Hz): giả lập bằng lọc thông cao 400 Hz bậc 4.
  Hiệu ứng: độ to ngắn hạn (cửa sổ 100 ms, trọng số K, lấy cửa sổ to nhất) sau lọc không được tụt quá 6 dB so với
  dải đầy đủ — tiếng chỉ có "thịch" 50–100 Hz sẽ biến mất trên điện thoại. Nhạc nhiều lớp: sau lọc, bật mọi lớp phụ
  phải làm bản to thêm ≥ 2 LU so với bản chính (lớp 2 của nh_trum phải nghe ra trên điện thoại).
- Đổi cao độ: id nào có `cao_do` < 0,05 (06 §7.4 quy định ±5%) phải ghi lý do (`cao_do_ly_do`, hieu_ung.CAO_DO_LY_DO).
- Dung lượng: nhạc OGG ≤ 12 MB, hiệu ứng ≤ 6 MB.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile

import numpy as np

DUOI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DUOI)

from scipy import signal  # noqa: E402

from chung import SR, _k_weighting, db, dinh, dinh_that, doc_wav, lufs, rms  # noqa: E402

GOC = os.path.normpath(os.path.join(DUOI, "..", ".."))
THU_MUC_AM = os.path.join(GOC, "assets", "am")

LOA_NHO_HZ = 400.0          # tần số cắt giả lập loa điện thoại
TUT_LOA_NHO_TOI_DA = 6.0    # dB: hiệu ứng tụt tối đa khi qua loa nhỏ
LOP_TANG_LOA_NHO = 2.0      # LU: bật lớp phụ phải làm nhạc to thêm ít nhất chừng này trên loa nhỏ


def giai_ma_ogg(duong_dan: str) -> np.ndarray:
    with tempfile.TemporaryDirectory() as tmp:
        ra = os.path.join(tmp, "x.wav")
        subprocess.run(["oggdec", "-Q", "-b", "16", "-o", ra, duong_dan], check=True)
        x, sr = doc_wav(ra)
    if sr != SR:
        raise ValueError(f"{duong_dan}: {sr} Hz, cần {SR}")
    return x


def loc_loa_nho(x: np.ndarray, vong: bool = False) -> np.ndarray:
    """Giả lập loa nhỏ: thông cao LOA_NHO_HZ bậc 4. `vong=True`: coi x tuần hoàn (nhạc lặp)."""
    sos = signal.butter(4, LOA_NHO_HZ / (SR / 2), btype="highpass", output="sos")
    if not vong:
        return signal.sosfilt(sos, x)
    return signal.sosfilt(sos, np.concatenate([x, x]))[len(x):]


def do_to_ngan(x: np.ndarray, cua_so: float = 0.1) -> float:
    """Độ to ngắn hạn lớn nhất (LUFS, trọng số K, cửa sổ `cua_so` s bước 10 ms) — hợp với tiếng ngắn."""
    (b1, a1), (b2, a2) = _k_weighting()
    y = signal.lfilter(b2, a2, signal.lfilter(b1, a1, x))
    n = int(cua_so * SR)
    if len(y) <= n:
        return -0.691 + 10 * np.log10(float(np.mean(y * y)) + 1e-20)
    c = np.concatenate([[0.0], np.cumsum(y * y)])
    dau = np.arange(0, len(y) - n + 1, int(0.01 * SR))
    return -0.691 + 10 * np.log10(float(np.max((c[dau + n] - c[dau]) / n)) + 1e-20)


def kiem_noi_lap(x: np.ndarray) -> dict:
    d = np.abs(np.diff(x))
    nguong = float(np.quantile(d, 0.9999))
    buoc_noi = float(abs(x[0] - x[-1]))
    k = int(0.01 * SR)
    quanh = np.concatenate([x[-k // 2:], x[:k // 2]])
    truoc = x[-k - k // 2:-k // 2]
    sau = x[k // 2:k // 2 + k]
    e_noi = rms(quanh)
    e_ben = 0.5 * (rms(truoc) + rms(sau))
    lech_db = abs(db(e_noi) - db(e_ben)) if e_ben > 1e-6 else 0.0
    # Δ sai phân bậc 2 ở chỗ nối so với toàn bản (bắt "gãy góc" nhỏ)
    d2 = np.abs(np.diff(x, 2))
    vong = np.concatenate([x[-2:], x[:2]])
    d2_noi = float(np.max(np.abs(np.diff(vong, 2))))
    return {"buoc_noi": buoc_noi, "nguong_buoc": nguong, "lech_nang_luong_db": lech_db,
            "d2_noi": d2_noi, "d2_p9999": float(np.quantile(d2, 0.9999)),
            "dat": buoc_noi <= max(nguong, 1e-4) and lech_db <= 6.0 and d2_noi <= max(float(np.quantile(d2, 0.9999)), 1e-4)}


def kiem_tat_ca(thu_muc: str = THU_MUC_AM) -> tuple[list[dict], list[str]]:
    with open(os.path.join(thu_muc, "danh_sach.json"), encoding="utf-8") as f:
        ds = json.load(f)
    loi: list[str] = []
    ket_qua: list[dict] = []
    tong_hu = 0
    for id_, m in ds["hieu_ung"].items():
        p = os.path.join(thu_muc, m["tep"])
        if not os.path.exists(p):
            loi.append(f"{id_}: thiếu file {m['tep']}")
            continue
        tong_hu += os.path.getsize(p)
        x, sr = doc_wav(p)
        r = {"id": id_, "loai": "hieu_ung", "dai": len(x) / sr, "dinh_db": db(dinh(x)), "dinh_that_db": db(dinh_that(x)),
             "rms_db": db(rms(x)), "kb": os.path.getsize(p) / 1024}
        r["tut_loa_nho_db"] = do_to_ngan(x) - do_to_ngan(loc_loa_nho(x))
        ket_qua.append(r)
        if r["tut_loa_nho_db"] > TUT_LOA_NHO_TOI_DA:
            loi.append(f"{id_}: qua loa nhỏ (thông cao {LOA_NHO_HZ:.0f} Hz) tụt {r['tut_loa_nho_db']:.1f} dB > "
                       f"{TUT_LOA_NHO_TOI_DA:.0f} dB — năng lượng dồn dưới 400 Hz, điện thoại không phát được")
        if float(m.get("cao_do", 0.05)) < 0.05 - 1e-9 and not str(m.get("cao_do_ly_do", "")).strip():
            loi.append(f"{id_}: cao_do ±{float(m.get('cao_do', 0)) * 100:.0f}% < ±5% (06 §7.4) mà không ghi lý do "
                       f"(hieu_ung.CAO_DO_LY_DO)")
        if sr != SR:
            loi.append(f"{id_}: {sr} Hz")
        if np.any(np.abs(x) >= 32767 / 32768):
            loi.append(f"{id_}: clipping (mẫu chạm ±1)")
        if r["dinh_db"] > -3.0 + 0.3:
            loi.append(f"{id_}: đỉnh {r['dinh_db']:.2f} dBFS > −3 dBFS")
        if r["dinh_that_db"] > -1.0:
            loi.append(f"{id_}: đỉnh thật {r['dinh_that_db']:.2f} dBTP > −1")
        if abs(float(np.mean(x))) > 0.002:
            loi.append(f"{id_}: lệch DC {np.mean(x):.4f}")
        if abs(x[0]) > 0.01 or abs(x[-1]) > 0.01:
            loi.append(f"{id_}: mẫu đầu/cuối không về 0 ({x[0]:.3f}, {x[-1]:.3f}) — có thể nghe tiếng tách")
        if r["dai"] > 5.0:
            loi.append(f"{id_}: dài {r['dai']:.2f} s > 5 s")

    tong_nh = 0
    for id_, m in ds["nhac"].items():
        tep = [("", m["tep"])] + [(k, v) for k, v in m.get("lop", {}).items()]
        lop_x = []
        for ten_lop, rel in tep:
            p = os.path.join(thu_muc, rel)
            ten = id_ + (f"/{ten_lop}" if ten_lop else "")
            if not os.path.exists(p):
                loi.append(f"{ten}: thiếu file {rel}")
                continue
            tong_nh += os.path.getsize(p)
            x = giai_ma_ogg(p)
            lop_x.append(x)
            n_mong = round(m["so_o"] * 4 * 60.0 / m["nhip"] * SR)
            lap = bool(m.get("lap", True))
            noi = kiem_noi_lap(x) if lap else None
            r = {"id": ten, "loai": "nhac", "dai": len(x) / SR, "dinh_db": db(dinh(x)), "dinh_that_db": db(dinh_that(x)),
                 "rms_db": db(rms(x)), "lufs": lufs(x, vong=lap), "kb": os.path.getsize(p) / 1024, "lap": lap}
            if noi is not None:
                r["noi_lap"] = noi
            else:
                # đoạn ngắn (st_*): không lặp → mẫu đầu/cuối phải về 0 như hiệu ứng (không tiếng tách khi bắt đầu/hết)
                r["mau_dau_cuoi"] = [float(x[0]), float(x[-1])]
                if abs(x[0]) > 0.01 or abs(x[-1]) > 0.01:
                    loi.append(f"{ten}: đoạn ngắn — mẫu đầu/cuối không về 0 ({x[0]:.3f}, {x[-1]:.3f})")
            ket_qua.append(r)
            if abs(len(x) - n_mong) > 2048:
                loi.append(f"{ten}: dài {len(x)} mẫu, cần {n_mong} (số nguyên ô nhịp)")
            if np.any(np.abs(x) >= 32767 / 32768):
                loi.append(f"{ten}: clipping")
            if r["dinh_that_db"] > -1.0:
                loi.append(f"{ten}: đỉnh thật {r['dinh_that_db']:.2f} dBTP > −1")
            if not ten_lop and abs(r["lufs"] + 18.0) > 1.0:
                loi.append(f"{ten}: độ to {r['lufs']:.1f} LUFS, cần −18 ± 1")
            if noi is not None and not noi["dat"]:
                loi.append(f"{ten}: chỗ nối lặp có tiếng tách ({noi})")
        if len(lop_x) > 1:
            n = min(len(v) for v in lop_x)
            tong = sum(v[:n] for v in lop_x)
            if dinh(tong) >= 0.99:
                loi.append(f"{id_}: tổng các lớp clipping (đỉnh {db(dinh(tong)):.2f} dBFS)")
            ket_qua.append({"id": id_ + "/tong_lop", "loai": "nhac", "dai": n / SR, "dinh_db": db(dinh(tong)),
                            "dinh_that_db": db(dinh_that(tong)), "rms_db": db(rms(tong)), "lufs": lufs(tong, vong=True),
                            "kb": 0, "noi_lap": kiem_noi_lap(tong)})
            if not kiem_noi_lap(tong)["dat"]:
                loi.append(f"{id_}: tổng các lớp có tiếng tách ở chỗ nối")
            # lớp phụ phải nghe ra trên loa nhỏ
            chinh = lop_x[0][:n]
            tang = lufs(loc_loa_nho(tong, vong=True), vong=True) - lufs(loc_loa_nho(chinh, vong=True), vong=True)
            ket_qua[-1]["lop_tang_loa_nho_lu"] = tang
            if tang < LOP_TANG_LOA_NHO:
                loi.append(f"{id_}: bật lớp phụ chỉ to thêm {tang:.2f} LU trên loa nhỏ (thông cao {LOA_NHO_HZ:.0f} Hz), "
                           f"cần ≥ {LOP_TANG_LOA_NHO:.0f} LU — lớp phụ gần như không nghe thấy trên điện thoại")
    if tong_nh > 12 * 1024 * 1024:
        loi.append(f"nhạc {tong_nh / 1e6:.1f} MB > 12 MB")
    if tong_hu > 6 * 1024 * 1024:
        loi.append(f"hiệu ứng {tong_hu / 1e6:.1f} MB > 6 MB")
    return ket_qua, loi


def main() -> int:
    try:
        ket_qua, loi = kiem_tat_ca()
    except FileNotFoundError as e:
        if "oggdec" not in str(e):
            raise
        # oggdec chưa cài trên máy này (VM/CI mới) — không phải lỗi âm thanh.
        # Thoát mã 2 để test_kiem_am_python bỏ qua có cảnh báo (đúng ý đồ đã ghi
        # trong test_am_thanh.gd:179: "thiếu thì bỏ qua"), thay vì đỏ suite.
        print("BO QUA kiem_am: thieu oggdec (cai vorbis-tools de kiem tra am thanh)")
        return 2
    if "--json" in sys.argv:
        print(json.dumps({"ket_qua": ket_qua, "loi": loi}, ensure_ascii=False, indent=1))
    else:
        print(f"{'id':28} {'dài s':>7} {'đỉnh':>7} {'đỉnh thật':>9} {'RMS':>7} {'LUFS':>7} {'KB':>7} {'loa nhỏ':>8}  nối lặp")
        for r in ket_qua:
            noi = r.get("noi_lap")
            noi_s = ("— không lặp" if r.get("lap") is False else "") if noi is None else ("đạt" if noi["dat"] else "LỖI") + (
                f" (bước {noi.get('buoc_noi', 0):.4f} ≤ {noi.get('nguong_buoc', 0):.4f})" if "buoc_noi" in noi else "")
            l = f"{r['lufs']:7.1f}" if "lufs" in r else f"{'':>7}"
            if "tut_loa_nho_db" in r:
                ln = f"{-r['tut_loa_nho_db']:+7.1f}d"      # hiệu ứng: tụt bao nhiêu dB qua loa nhỏ
            elif "lop_tang_loa_nho_lu" in r:
                ln = f"{r['lop_tang_loa_nho_lu']:+7.2f}L"  # nhạc: bật lớp phụ to thêm bao nhiêu LU trên loa nhỏ
            else:
                ln = f"{'':>8}"
            print(f"{r['id']:28} {r['dai']:7.2f} {r['dinh_db']:7.1f} {r['dinh_that_db']:9.1f} {r['rms_db']:7.1f} {l} "
                  f"{r['kb']:7.1f} {ln}  {noi_s}")
        print()
        print("0 lỗi" if not loi else f"{len(loi)} lỗi:")
        for e in loi:
            print("  LỖI", e)
    return 0 if not loi else 1


if __name__ == "__main__":
    sys.exit(main())
