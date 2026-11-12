# Epic: Lạc Long Quân: Trừ Yêu — bản 1.0 đủ 3 chương

> **Layer**: Feature
> **GDD**: design/game-brief.md (MVP features 1–7)
> **Architecture Module**: N/A (minimal — no ADRs)
> **Status**: Complete (9/9 story)
> **Stories**: 9 (xem bảng dưới; story 009 thêm 11/11/2026 sau phát hành)

## Overview

Roguelite hành động màn dọc, một ngón cái: chạy để né, đứng yên là Lạc Long Quân tự phóng lao, ghép Ngũ hành, hạ ba yêu tinh theo truyền thuyết. Phát hành 1.0 đủ 3 chương × 20 phòng (chủ dự án xác nhận 27/10/2026).

Thứ tự theo Build order của brief. Lối chơi lõi đã qua cổng agent ở M1/M1b; còn lại là hoàn tất M2, meta, chương 2–3, hoàn thiện, phát hành.

## Governing ADRs

None (minimal — no ADRs). Engine Risk: HIGH (Godot 4.7 sau mốc hiểu biết của LLM; xem `docs/engine-reference/godot/VERSION.md`).

## GDD Requirements

Brief MVP feature 1–7 (không có TR-ID ở tier này).

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Lối chơi một ngón: đã tay, đọc được, hết tồn M1 | Visual/Feel | Complete | N/A |
| 002 | Chương 1 trọn 20 phòng (hoàn tất M2) | Integration | Complete | N/A |
| 003 | Ngũ hành: 30 kỹ năng, 5 Song Kỹ, 5 Thần khí | Logic | Complete | N/A |
| 004 | Meta: Làng, Mặt Trống Đồng, Lò Đúc, Thư Tịch | UI | Complete | N/A |
| 005 | Chương 2 — Long Biên (M3) | Integration | Complete | N/A |
| 006 | Chương 3 — Rừng Thiêng (M4) | Integration | Complete | N/A |
| 007 | Hoàn thiện nội dung và chất lượng (M4–M5) | UI | Complete | N/A |
| 008 | Phát hành Android + iOS (M6) | Integration | Complete | N/A |
| 009 | Mở Âu Cơ và chương 4 cho người chơi — bản 1.1.0 | Integration | Complete | N/A |

## Definition of Done

- Cả 8 story của bản 1.0 đạt tiêu chí (xong 11/11/2026). Story 009 (bản 1.1.0, Âu Cơ) thêm sau, không chặn DoD của 1.0; đóng 13/11/2026 khi 1.1.0 đã lên cả hai store.
- Game có mặt trên Google Play và App Store (story 008).
