# Lạc Long Quân — project overrides (win over every CCGS doc and skill)

This rule has no `paths:` so it loads in every session. Where a CCGS skill, agent
or doc (`run-and-observe.md`, `coding-standards.md`, `test-standards.md`, an
engine default in `effects-map.md`) says otherwise, this file wins.

## 1. Never open a game window on the Mac

The owner forbids any windowed Godot run on this Mac. On macOS run Godot
**only** with `--headless`.

- Never `godot --path . --windowed`, never `--write-movie`, never
  `--always-on-top`, never `--display-driver macos`, never `LLQ_CHO_CUA_SO_MAC=1`.
  This includes the `commands.run` default and the "Godot 4 — zero scaffold"
  procedure in `.claude/docs/run-and-observe.md`. Do not use either here.
- `project.godot` already forces `display/display_server/driver.macos="headless"`
  and `src/main.gd::cam_cua_so_mac` exits with code 4. Do not work around either.

## 2. Visual evidence comes from the Pixel 3

Run-and-observe (dev-story Phase 6, story-done Phase 3, smoke-check launch) is
done on the real Pixel 3 over USB with `tools/pixel3.sh`. The screenshot still
goes to `production/qa/evidence/`.

```bash
tools/pixel3.sh giu <agent-name>                                # take the phone (it is shared)
LLQ_P3=<agent-name> tools/pixel3.sh choi --phong=4 --anh=/abs/path/x.png   # build + install + run, capture
LLQ_P3=<agent-name> tools/pixel3.sh doi                         # wait for the app to exit
LLQ_P3=<agent-name> tools/pixel3.sh lay_anh production/qa/evidence/<story>/
tools/pixel3.sh tha <agent-name>                                # always give the phone back
```

Touch scripts: `--kich-ban=res://tests/kich_ban/<file>.txt`. Full command list:
the header of `tools/pixel3.sh` and `bao-cao/choi-thu/PIXEL3.md`.

- Only touch package `studio.boolery.laclongquan` (the real app id since
  2026-10-30, story 008). `com.example.laclongquan` is the old dev install of
  this same game, also ours: it may be uninstalled, but nothing else. Never
  uninstall or clear any other app on the phone (`com.example.tayson` and
  `studio.boolery.bachdang` belong to other games).
- If the phone is not connected (`adb devices` is empty), say so and mark the
  visual evidence NOT ASSESSED. Never fall back to a window on the Mac.

## 3. Tests use the project's own runner, not gdUnit4

- Runner: `GODOT --headless --path . -s res://tests/run_tests.gd`
  (filter: `-- --loc=test_core_input`). The last line reads
  `N test, M kiểm tra, K lỗi`.
- Files are `tests/test_<system>.gd` (flat, not `tests/unit/` and
  `tests/integration/`). Replays: `tests/phat_lai/`. Touch scripts:
  `tests/kich_ban/`. Do not install gdUnit4 and do not let `/test-setup`
  scaffold a second framework.
- Details: `docs/TESTING.md`.

## 4. Layout and naming

- The Godot project is the repo root: code `src/`, assets `assets/`, data
  `assets/data/`, shaders `assets/shaders/`, scenes `scenes/`, tests `tests/`,
  Godot tools and `pixel3.sh` in `tools/`, Python generators in
  `tools/sinh_hinh/` and `tools/sinh_am/`.
- The design docs that already exist are `docs/01-…09-*.md` (Vietnamese). They
  are the design record. `/adopt` must migrate around them, not rewrite them.
- Folders without Godot resources (`bao-cao/`, `docs/`, `design/`,
  `production/`, `tools/sinh_*`, `tools/out/`) carry a `.gdignore`. A new folder
  like that needs one too, or Godot imports its images.
- Identifiers, files and docs are in Vietnamese, as in the existing code.
  Keep it that way.
