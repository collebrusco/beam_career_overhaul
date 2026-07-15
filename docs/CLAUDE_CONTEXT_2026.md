# RLS Career Overhaul fork — 2026 port context

**Audience:** a future Claude (or Frank) picking this up cold. Read this before touching anything.
**Written:** 2026-07-15, during the session that created branch `2026`.

## TL;DR

Frank forked RLS Career Overhaul **v2.4.1** (BeamNG 0.36 era, summer 2025) to fix balance
annoyances, then stopped playing for ~a year. In July 2026 we resurrected the fork:
BeamNG is now **0.38.6**, RLS is now **v2.6.5 "The Great Rebalance"**, and upstream
rearchitected most of what the fork touched. Branch `2026` = clean import of the v2.6.5
release zip + the one tweak that still matters (insurance value decay). The police-chase
buff — the interesting one — is **deliberately deferred** until Frank has played the new
balance for a while. That's the main open thread.

## Machine / environment baseline

- WSL2 on Windows. This repo: `~/dev/beam_career_overhaul` (WSL ext4 side).
- Game: BeamNG.drive **0.38.6.0**, Steam, auto-updates.
- Active game userfolder (NEW path since ~0.38):
  `C:\Users\collebrusco\AppData\Local\BeamNG\BeamNG.drive\current\`
  (WSL: `/mnt/c/Users/collebrusco/AppData/Local/BeamNG/BeamNG.drive/current/`)
- Mods dir: `<userfolder>/mods/`. As of writing it contains the stock
  `rls_career_overhaul_2.6.5.zip` (downloaded from GitHub releases) and `simhubextras.zip`
  (unrelated, leave alone). `mods/repo` + `db.json` are BeamNG's own.
- Old RLS-era zips (2.4.1 + an unofficial "itay" fork) were backed up to
  `<userfolder>/_old_rls_backup/` — kept OUTSIDE mods/ because BeamNG scans mods/ recursively.
- OLD game userfolder (0.35/0.36 era, contains the original fork working copy):
  `C:\Users\collebrusco\AppData\Local\BeamNG.drive\0.36\rls_career_overhaul_2.4.1\`
  — that's a git repo, same history as this one (this repo was cloned from it). Its working
  tree shows ~1368 "modified" files: verified to be pure CRLF/LF churn (`git diff -w` is
  empty), no real unsaved work. Safe to ignore or delete eventually.

## Git layout

- `origin` = git@github.com:collebrusco/beam_career_overhaul.git (Frank's fork repo; history is
  a source-drop of 2.4.1 + his tweak commits — it does NOT share history with upstream's repo).
- `upstream` = https://github.com/RLS-Modding/rls_career_overhaul.git (never fetched here;
  the v2.6.5 import came from the official release zip instead, which is what actually ships/runs).
- `main` = the 2025 fork (2.4.1 base + Frank's tweaks).
- `2026` = this branch: v2.6.5 import + ported tweaks + this doc + `install.sh`.

## Frank's original tweaks (on `main`) and their 2026 status

| Tweak | Old location | Status in v2.6.5 |
|---|---|---|
| **Police evade reward buff** (2.2x linear + quadratic bonus above score ~636; commits `855f0d8c` + `ea1a4471`) | `lua/ge/extensions/career/modules/playerDriving.lua`, `onPursuitAction` | **NOT PORTED — deferred.** Code moved & rearchitected, see below. |
| **Insurance accident value-decay softening** (`0.95^accidents` → `0.9994^floor(accidents/3)`, hardcore 0.9→0.95; commit `02956c8f`) | `lua/ge/extensions/career/modules/valueCalculator.lua` | **PORTED** on this branch. Upstream never touched it — still brutal `0.95^accidents` in stock 2.6.5. New file: `lua/ge/extensions/overrides/career/modules/valueCalculator.lua` (~line 443, `getInventoryVehicleValue`). |
| **10s delayed traffic restore after races** (commit `bb9984cd`) | `lua/ge/extensions/gameplay/events/freeroamEvents.lua` | **OBSOLETE** — upstream adopted the identical fix (`core_jobsystem` + `job.sleep(10)` + an `mActiveRace` guard). Drop. |
| Makefile / build+install scripts | repo root | Superseded by `install.sh` on this branch. |

## What changed upstream, v2.4.1 → v2.6.5 (research summary)

Timeline of relevant releases: 2.4.3 "Reputation & Riches" (new police system: play-as-cop,
loaners, rep, levels 4–5), 2.5.4 "The Business Update" (**Full Part Inventory System** — the
part-inventory jank Frank hated was rebuilt here; more part fixes in 2.4.2 and 2.6),
2.6.4 "Living Economy", 2.6.5 "The Great Rebalance" (skill progression, police payout
rebalance, The Vault auctions, savings interest, dynamic economy).

### Police/criminal rewards — full rearchitecture (why the buff wasn't blind-ported)

- File structure went to an **overrides pattern**: `lua/ge/extensions/overrides/...` shadows
  vanilla modules; RLS-specific new modules live under `lua/ge/extensions/career/modules/`.
- Evade/arrest money now lives in **`lua/ge/extensions/career/modules/enforcement.lua`**
  (NOT playerDriving.lua anymore). Key function for Frank's buff:
  `handleCriminalEvadeReward(vehId, data, inventoryId)`.
- Reward math (2.6.5): `calculateRewardAmount(score, CONSTANTS.CRIMINAL_REWARD_MULTIPLIER, "criminal")`
  = `floor(score * 11 * jobMarketIndex * sectionMultiplier) / 100`.
  - `CRIMINAL_REWARD_MULTIPLIER = 11` → **$0.11/score point** base. Old 2.4.1 stock was 110
    (→$1.10/pt); Frank's fork was ≈$2.20/pt + `(max(1, 110*score - 70000))^2 / 100000` quadratic
    bonus (per-cent units, /100 at the end). So stock base got a ~10x paper nerf, BUT:
  - `jobMarketIndex` = dynamic economy factor from `career_modules_globalEconomy` — unknown
    typical range, moves payouts at runtime. **This is why numbers-from-code weren't trusted
    and playtesting was ordered first.**
  - `sectionMultiplier` = per-activity multiplier from **`career_economyAdjuster`**
    (`lua/ge/extensions/career/economyAdjuster.lua`): per-save persisted, clamped 0–10,
    settable via console `career_economyAdjuster.setTypeMultiplier("criminal", N)`.
    ⚠️ `difficultyMode.lua` calls `setAllTypeMultipliers` — changing difficulty may stomp
    manual values. This is the **no-fork tuning lever** for a plain linear buff.
- Other new mechanics that change "worth the risk" math: XP divisor 20→6 (more skill XP per
  dollar), evade difficulty depends on having a license plate part installed
  (`evadeLimit` 55 with plate vs 35 without; it checks `career_modules_partInventory`),
  difficulty-mode scaling wraps rewards (`applyDifficultyProgressionRewardData`, money excluded),
  cop-side: pity pay on failed pursuit, arrest bonuses scaled by police skill (0–50,
  +25%/level) and org reputation.

### The plan for the police buff (open thread)

1. Frank plays stock 2.6.5 chases for a while, notes what payouts feel like and what a
   "worth it" number would be.
2. First try the zero-fork lever: `career_economyAdjuster.setTypeMultiplier("criminal", N)`.
3. If the *shape* matters (his original design rewarded big/long chases disproportionately),
   port a quadratic bonus into `handleCriminalEvadeReward` in `enforcement.lua` — one clean
   function now. The old knee (score ≈636, i.e. 110*score−70000) must be re-derived because
   the score→dollar scale changed ~10x and two dynamic multipliers now sit on top.

## Build / install

`./install.sh` (repo root): zips the working tree (excluding .git, docs, build, install.sh),
moves any other `rls_career_overhaul*.zip` out of the game mods dir into
`<userfolder>/_old_rls_backup/`, and drops the built zip in. Then: launch BeamNG →
Mods Manager → ensure enabled; if weird, deactivate/reactivate mod or Clear Cache.
Working-tree build is intentional (uncommitted tweaks install too).

## Conventions / preferences observed

- Frank tunes gameplay economy in small surgical lua/json edits; keeps them as individual
  commits with chatty messages. Don't squash his history.
- Non-destructive ops on the game dir: back up, don't delete (see `_old_rls_backup`).
- He plays on the Windows side; all repo work stays WSL-side for speed.
