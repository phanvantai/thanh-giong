# Adoption Plan

> **Generated**: 2026-10-27
> **Project phase**: Concept (from `project.yaml`; code is already at Production size, see `production/project-stage-report.md`)
> **Engine**: Godot 4.7.2 (GDScript)
> **Template version**: v1.2.0
> **Rigor**: minimal. Only `design/game-brief.md` is audited. GDDs, ADRs, registry, manifest and sprint files are not expected at this tier.

Work through these steps in order. Check off each item as you complete it.
Re-run `/adopt` anytime to check remaining gaps.

**Gap counts:** BLOCKING 0 · HIGH 1 · MEDIUM 0 · LOW 1

**What was checked and passed**
- Project config: `engine.*`, `specialists.*`, `naming.*` set in `project.yaml`; performance budgets and platform set in `.claude/docs/technical-preferences.md`.
- Engine reference: `docs/engine-reference/godot/VERSION.md` present and agrees with `project.yaml` (`project-coherence.sh`: 6 match, 0 differ).
- Not a v1.0 project: `project.yaml` exists, so no config migration is needed.

**The existing design record is not touched.** `docs/01`–`09-*.md` (about 2,500 lines, Vietnamese) stay exactly as they are. Nothing here rewrites or moves them. They are the source the brief in Step 2 is distilled from.

---

## Step 1: Fix Blocking Gaps

None.

---

## Step 2: Fix High-Priority Gaps

### 2.1 No `design/game-brief.md`
**Problem:** the one design artifact `/create-stories` reads at `minimal` does not exist, so no story can be generated from the MVP list.
**Fix:** run `/reverse-document design src`. The code root holds 76 source files, so the brief is written from the game as built. Point it at `docs/01-tong-quan.md` (one-sentence idea, pillars, 1.0 scope) and `docs/02-loi-choi.md` §1 (core loop) so the brief matches the design record, and at `docs/08-ke-hoach.md` for the build order. The brief must fill the six required fields: pitch, core loop, player goal and fail state, MVP, out of scope, build order. Keep it to one page.
**Time:** 30 min
- [ ] `design/game-brief.md` created and every required field filled

---

## Step 3: Bootstrap Infrastructure

Not on the minimal path. The brief's build order is the plan. Next: `/create-stories` (or `/dev-story` once stories exist). Step 2.1 has to be done first.

---

## Step 4: Medium-Priority Gaps

None.

---

## Step 5: Optional Improvements

### 5.1 Forbidden Patterns and Allowed Libraries are empty
**Problem:** both lists in `.claude/docs/technical-preferences.md` are placeholders. This is by design; they fill in as decisions are made.
**Fix:** none required now. Add entries when a pattern is banned or a library is approved.
**Time:** 5 min, whenever it comes up
- [ ] Reviewed, or left empty on purpose

---

## What to Expect from Existing Stories

There are no stories yet, so nothing exists to migrate. Stories created by `/create-stories` will carry the current format.

---

## Re-run

Run `/adopt` again after Step 2.1 to verify the brief is complete. The new run will reflect the current state of the project.
