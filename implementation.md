# Bill Pay Selector — implementation.md

> **Build guide for a native Android party game (Flutter).** Any AI coding agent or human can execute it top to bottom.
> **Companion file: `Mind.md`** (progress ledger, template in Appendix A). **Read `Mind.md` first. Update it last. Always.**
> **Spec sources of truth:** (1) the reference video "Bill pay game" (a Punjabi reel, @theshahboys), frame-analysed at 1 fps, 3 fps and 4 fps; (2) the owner's handwritten notes and sketch; (3) the playable web prototype built in the design chat (behavioural reference only, since it deviates from the video in two places, see §2.4).

---

## 0. Operating protocol (non-negotiable)

### 0.1 Session loop
1. Read `Mind.md` completely. If it does not exist, create it from **Appendix A** before writing any code.
2. Take the first unchecked task of the current phase (§13). Do **one phase per session**, never skip ahead.
3. Implement, then run `flutter analyze` and `flutter test`. Both must be green before a task is ticked.
4. Update `Mind.md` (snapshot, task ledger, changelog, metrics, next three actions).
5. Commit with the convention `P3.2: short imperative summary`.
6. Stop with a clean working tree. If quota or time is nearly out, commit WIP on a branch and write an exact **Resume point** in `Mind.md`.

### 0.2 Hard rules
- **No guessed numbers.** Every size, colour, duration and count comes from §3 and §4. A deviation needs a Decision-Log entry (`D-xx`) in `Mind.md`.
- **Do not hardcode versions from memory.** Use `flutter pub add <pkg>` for dependencies, and read the live requirement for target SDK, signing and Play policy from the official source at release time.
- **Never commit secrets** (keystores, `key.properties`, AdMob production IDs in plain config). Record only *paths* in `Mind.md`.
- **Never delete history** in `Mind.md`. Supersede, do not erase.
- **Fairness is a release blocker.** The RNG tests in §12 must pass before any build is uploaded.
- **Anything not verified on a physical device is "verification debt"**, listed in `Mind.md §8`. Never write "works" for something that only compiled.

---

## 1. Product definition

| Item | Decision |
|---|---|
| Working name | **Bill Pay Selector** (store title decided in §14) |
| One-liner | Everyone rests a finger on the screen. Neon rings bloom under each finger, a red-pink glow hops between them, one ring swells. **That person pays.** |
| Round length | 8–12 s from last finger down to reveal |
| Platform | Android first (Flutter). iOS later (v1.2) |
| Connectivity | 100% offline. No account, no sign-in, no tutorial |
| Players | 2–10 simultaneous touches |
| Monetisation | AdMob anchored banner + capped interstitial (§9). Optional "Pro" (remove ads) in v1.1 |
| Game modes | **Two modes in v1.** *Hop & lock* (default, matches the video): the glow hops, one circle swells, that person pays. *Elimination* (owner's notes, §4.6): each round one circle is eliminated, the rest remain, and the **last circle left pays**. Chosen in Settings |
| Non-goals (v1) | Real payments, online multiplayer, skins (v1.1), iOS |

**Design principles**
1. **Suspense is the product.** Every millisecond between the last finger and the reveal is choreography.
2. **Fairness is non-negotiable.** Nobody can influence the result by position, colour, order, or pressure.
3. **Zero friction.** One hand on a restaurant table, greasy fingers, bad light, loud room. No small targets.
4. **The verdict is social.** The video shows no result card. Friends point, laugh, someone pays. The app only needs to make the moment unmistakable.

---

## 2. Reference analysis: what the video proves

### 2.1 Timeline (timestamps ±0.25 s)

| Round | Video time | Fingers | Ring colours seen | Spawn | Hold (rings idle, spinning faster) | Hop (glow jumps) | Lock (winner swells) | Winner position |
|---|---|---|---|---|---|---|---|---|
| R1 | 0.0–8.0 s | 4 | orange, hot-pink, violet, electric-blue | 0.5 s (two first) → 0.75 s (all four) | ≈2.25 s | 3.0 → 7.0 s (**≈4.0 s**) | 7.0 s | bottom-left |
| R2 | 9.25–17.3 s | 3 | cyan, peach-white, violet | 9.5 s | ≈2.0 s | 11.5 → 16.5 s (**≈5.0 s**) | 16.6 s | right |
| R3 | 19.8–25.0 s | 2 | magenta, violet | 19.8 s | ≈1.0 s | 20.8 → 24.4 s (**≈3.7 s**) | 24.5 s | top |
| Payoff | 25–43 s | n/a | n/a | n/a | n/a | n/a | n/a | Friends react; the selected friend takes out his wallet and hands money to the waiter. |

### 2.2 Observations (each becomes a requirement)

| ID | Observation | Evidence |
|---|---|---|
| O1 | A ring is centred on the touch point and follows the finger. | All rounds |
| O2 | Rings appear **staggered**, not simultaneously. | R1 t=0.5 s (2 rings), 0.75 s (4 rings) |
| O3 | Each circle is **three concentric, segmented (arc-gapped) neon rings** rotating at different speeds and directions. | Zoomed crops, R1 |
| O4 | Each finger has a **distinct hue**. Observed: orange, hot-pink, violet, electric-blue, cyan, peach. | R1–R3 |
| O5 | The "hot" state: one circle at a time flashes **red-pink** (ring and soft fill), jumping at ≥4 hops/s. No visible deceleration. The same circle is not seen twice in a row. | R1 t=3.0–7.0 s, 4 fps samples |
| O6 | **Lock:** the circle that is hot swells ≈2×, turns saturated crimson, gains a heavy bloom and extra ring thickness. Swell takes ≈0.5 s. | R1 t=7.0–7.5 s; R2 t=16.6 s; R3 t=24.5 s |
| O7 | After the swell only the winner's glow remains visible. Non-winners disappear within about a second. *(Inferred from t=8.0–8.75 s; the camera moves, so confidence is medium.)* | R1 |
| O8 | No on-screen result text or card. | All rounds |
| O9 | **Banner ad** strip (≈6–7% of screen height, with an INSTALL button) sits at the bottom in R2 only. The arena does **not** move when it appears or disappears. | R2 vs R1/R3 |
| O10 | **Top bar:** hamburger `≡` at top-left. At top-right a cluster of two or three small round chips plus an **orange pill**. Icons are illegible in the footage. | Zoomed crop |
| O11 | Dark navy-violet background with a subtle top glow. Status bar and 3-button Android navigation are visible (**not immersive**). | All rounds |
| O12 | Audio is not separable from restaurant noise. **Sound design is ours to invent.** | Audio analysis |
| O13 | Between rounds the players lift their fingers and place them again. The app resets to idle. | R1→R2→R3 |

### 2.3 Unexplained variance (flag, do not "fix")
Hold duration was 2.25 s (4 fingers), 2.0 s (3), 1.0 s (2). It could be player-count dependent or randomised. **v1 default is a flat `holdMs = 2000`**, exposed in `GameConfig`. Revisit after playtests (Decision D-01 candidate).

### 2.4 Where the web prototype deviates from the video
1. It dims non-winners to 35% opacity immediately. The video keeps them bright for ≈0.5 s and then removes them (O7).
2. Its hold phase is a flat 2.5 s. The video shows 1.0–2.25 s.
The native app follows **this document**, not the prototype.

### 2.5 Owner's notes vs the video

| Owner's note | Video | Decision |
|---|---|---|
| Circles disappear one by one; the last one pays | Hop-and-lock: nobody disappears, one swells | **v1 ships both.** Hop & lock (the video) is the default; **Elimination mode** (the owner's note, §4.6) is a second mode selected in Settings, built on the same engine through `RevealStrategy` (§5.5). |
| "Sparkle types" (sketch: rays around rings) | Neon ring style only | v1 ships Neon Rings. **Sunburst rays skin = v1.1.** |
| "Make it like a game" | Social party feel | Round counter pill, haptics, sound, polish. No scores in v1. |
| "Google Play Console" | n/a | Release plan in §14. |

---

## 3. Visual and motion specification (the "as in video" contract)

### 3.1 Layout (portrait only)

```
┌─────────────────────────────┐  system status bar (visible, not immersive)
│ ≡                 ◉  ◉  ◌  ( 3 )│  top bar, 48 dp: menu | chips | orange pill
│                             │
│                             │
│        ARENA                │  full-bleed touch surface (under bar + banner)
│     (fingers → rings)       │  fixed rectangle: NEVER relayouts
│                             │
│   hint text (bottom ≈96 dp) │
│ ┌─────────────────────────┐ │
│ │   banner slot 50–60 dp  │ │  reserved even when no ad is loaded
│ └─────────────────────────┘ │
└─────────────────────────────┘  system 3-button / gesture nav
```

- **Dead zones** (touches ignored, no ring spawns): top-bar chip rects (+8 dp) and the banner slot (+16 dp above it). This prevents accidental ad taps by a multi-finger group.
- The arena never resizes when the banner loads or fails (O9).

### 3.2 Colour tokens

| Token | Hex | Use |
|---|---|---|
| `bgTop` | `#1A0F3D` | Radial gradient centre at (50%, 15%) |
| `bgBottom` | `#05030D` | Gradient edge |
| `text` | `#D9D2F5` @ 85% | Hint, chips |
| `glass` | white @ 9%, border white @ 16% | Chips, sheets |
| `hot` | `#FF2A55` | Hop highlight |
| `winner` | `#FF1744` | Locked winner |
| `shock` | `#FF4D6D` | Shockwave ring |

**Finger palette** (assign the *first free* index; a colour stays bound to a finger for the round):

| # | Name | Hex | # | Name | Hex |
|---|---|---|---|---|---|
| 0 | Amber | `#FF9F1C` | 5 | Peach | `#FFC7A8` |
| 1 | Hot pink | `#FF2FA3` | 6 | Mint | `#5DFF9A` |
| 2 | Violet | `#A45CFF` | 7 | Lemon | `#FFE14D` |
| 3 | Electric blue | `#2F8BFF` | 8 | Coral | `#FF6B6B` |
| 4 | Cyan | `#25D9FF` | 9 | Lime | `#C0FF3D` |

> First pass: confirm the background and palette against the video by eyedropper on an extracted frame (Appendix C). Record any change as a Decision.

### 3.3 Circle anatomy

**Base radius** `R = clamp(0.14 × shortestSide, 44, 64) × 1.14 dp` (effective `≈ 0.16 × shortestSide`, clamped `50.2–73.0 dp`; winner swell capped at `0.46 × shortestSide`). Outer-ring diameter is ≈32% of a 360 dp screen width.

| Ring | Radius | Stroke | Segments | Arc fill ratio | Rotation | Glow blur σ |
|---|---|---|---|---|---|---|
| Outer | 1.00 R | 3.6 dp | 3 | 0.62 | +1.0× | 10 |
| Middle | 0.72 R | 3.0 dp | 5 | 0.62 | −1.6× | 8 |
| Inner | 0.46 R | 2.2 dp | 2 | 0.62 | +2.4× | 6.3 |

- Base angular speed ω₀ = 1.2 rad/s × `speedMult`: idle 1; gather (≥2 fingers) ramps 1→4 with `holdProgress`; hop 5.
- **Glow recipe** (additive blending, `BlendMode.plus`): blurred stroke (2.2× width, α 0.55) under a crisp stroke. σ values are Flutter `MaskFilter.blur` sigmas, i.e. half of the web prototype's `shadowBlur`.
- **Halo** (hot and winner only): radial gradient to 1.15 R, colour α 0.67 → 0.

### 3.4 State visuals and animation tokens

| State | Spec |
|---|---|
| **Spawn** | Appears 60 ms after touch-down (debounce for brushes). Scale 0 → 1 over **240 ms**, `easeOutBack` (c = 1.70158). Alpha = min(1, scale × 1.4). |
| **Hot** | Colour → `hot`. Stroke ×1.3, blur σ ×1.9, halo on. Scale 1.10 + 0.04·sin(t/40 ms). **One circle at a time.** |
| **Lock (winner)** | Scale `s(t) = 1 + 1.1·easeOutBack(t / 520 ms)` → **2.1×**. Colour `winner`, stroke 5.5 dp, blur σ ×2.4 (≈22 on the outer ring), halo on, breathing ±3% (sin(t/90 ms)). Stays until all fingers lift. |
| **Lock (others)** | 100% for **600 ms**, then fade to 0 over **400 ms** (O7). A `dimInsteadOfHide` flag keeps them at 35%. |
| **Shockwave** | One ring from the winner. Radius `2R + p·0.6·max(W,H)`, p = t/900 ms. Alpha 1−p, stroke 4→1 dp, colour `shock`, blur σ 12. |
| **Sparks** | 70 particles. Speed 0.15–0.60 dp/ms, life 700–1400 ms, radius 3→0.5 dp, colours 50% `hot` / 25% `#FF9EC0` / 25% white. Pool of 128. |

> **Note on finale effects.** The shockwave and sparks are **not visible in the reference video**; they come from the web prototype. Ship them behind a flag `enableFinaleFx` (default on). Turn it off for strict video parity.

### 3.4b Elimination-mode visuals

Every look of §3.3 and §3.4 is unchanged. Elimination only adds these states:

| State | Spec |
|---|---|
| **Elimination hop** | Same hot look as §3.4 (colour `hot`, halo, scale ×1.1), but the glow hops **only among remaining circles** and lands on the circle that is leaving. |
| **Eliminate flash** | The leaving circle turns white over the first 40% of its collapse and spins ×6. |
| **Collapse** | 380 ms: radius × `(1 − t³)`, alpha × `(1 − t)`, plus 24 sparks in the circle's own colour (speed 0.08–0.28 dp/ms, life 400–800 ms). The circle is then gone for the rest of the round. |
| **Beat** | After each collapse the remaining circles pulse once: radius × `(1 + 0.08·sin(π·p))`, `p = t/beatMs`, glow ×1.3 at the peak. |
| **Final duel** | Two circles left: rotation speed ×6, a continuous heartbeat pulse of radius ±6% with a 700 ms period, and a hop interval that **decelerates** from 130 ms to 330 ms (`interval = lerp(130, 330, p^1.5)`). |
| **Payer reveal** | Identical to the hop-mode lock (swell to 2.1×, `winner` colour, halo, shockwave, sparks). The other circles are already gone, so the non-winner fade does not apply. |

### 3.5 Top bar and chrome

| Element | Spec |
|---|---|
| `≡` (left) | Opens the Settings sheet (§8), which holds the **Game mode** selector (Hop & lock / Elimination). 24 dp icon, 48 dp hit area. |
| Chips (right) | 1) Sound toggle, 2) Haptics toggle, 3) Skins (disabled in v1, lock glyph). 32 dp circles, `glass` style, violet accents. |
| Orange pill (far right) | **Round counter** ("3"), `#FF9F1C`. *Assumption A-01: the video's pill is unreadable, so a functional counter is used.* |
| Hint label | Bottom, 15 sp, letter-spacing 0.2, α 0.85, centred. Hidden during hop (suspense). |

**Strings** (ARB `en` and `hi`; **default tone is Hinglish**):

| Key | Hinglish | English |
|---|---|---|
| `hintIdle` | Sab apni ungli screen par rakho · 2 se 10 log | Everyone, rest a finger on the screen · 2 to 10 players |
| `hintNeedOne` | Ek aur ungli chahiye | One more finger needed |
| `hintHold` | Pakde raho · {n} players | Hold steady · {n} players |
| `hintLock` | Is circle ko bill bharna hai · ungliyan hatao | This circle pays · lift your fingers |
| `toastCancel` | Round cancel · beech mein ungli mat uthao | Round cancelled · don't lift mid-round |
| `toastFull` | Maximum 10 ungliyan | Maximum 10 fingers |
| `modeHop` | Hop & lock | Hop & lock |
| `modeElim` | Elimination | Elimination |
| `modeHopDesc` | Glow ghoomta hai, ek circle phoolta hai, wahi bharta hai | The glow hops, one circle swells, that person pays |
| `modeElimDesc` | Har round ek circle bahar, aakhri bacha circle bill bharega | Each round one circle is out; the last one left pays |

### 3.6 Typography and budget
System font (Roboto on Android). Hint 15 sp/400, chips 13 sp/500. **Frame budget:** 16.6 ms at 60 Hz, ready for 120 Hz. `paint()` under 4 ms on a mid-tier SoC in profile mode, **zero allocations in the paint hot path**.

---

## 4. Game logic specification

### 4.1 State machine

```
        pointerDown                 ≥2 armed fingers, stable ≥ holdMs
 idle ─────────────▶ gather ───────────────────────────────────────▶ hop
  ▲                    │ ▲  finger lifted → timer resets               │
  │ all fingers lifted │ └───────────────────────────────────────────  │ hopEnd reached
  │                    ▼                                               ▼
  └────────── (all lifted) ◀──────────────────────────────────────── lock
                                  finger lifted in hop → RoundCancelled → gather/idle
```

| From | Trigger | Guard | Action | Event |
|---|---|---|---|---|
| idle | pointerDown | n < max | add finger, `stableSince = now` | `FingerAdded` |
| gather | pointerDown | n < max | add finger, reset timer | `FingerAdded` |
| gather | pointerDown | n ≥ max | ignore | `Rejected` |
| gather | pointerUp | none | remove finger, reset timer; idle if empty | none |
| gather | tick | armed ≥ min and `now − stableSince ≥ holdMs` | choose winner, start hop | `HopStarted` |
| hop | tick | `now ≥ nextHop` and time left > 200 ms | hot ← random *other* finger | `Hopped(step)` |
| hop | tick | time left ≤ 200 ms | hot ← winner (forced) | none |
| hop | tick | `now ≥ hopEnd` | lock | `Locked(winnerId)` |
| hop | pointerUp or cancel | any | remove finger, cancel round | `RoundCancelled` |
| lock | pointerUp | not all lifted | mark lifted (still drawn) | none |
| lock | pointerUp | all lifted | clear, idle | `RoundReset` |
| any | app backgrounded | none | hard reset | `RoundReset` |

**Mode note.** `Phase.hop` is the *reveal phase* of **both** modes. Hop & lock runs the table above unchanged. Elimination runs the same phase through a different strategy with sub-stages (§4.6), so no other transition changes.

### 4.2 `GameConfig` defaults

| Key | Default | Range | Source |
|---|---|---|---|
| `holdMs` | 2000 | 1000–3000 | §2.3 |
| `hopMinMs` / `hopMaxMs` | 3500 / 5500 | n/a | R1–R3 (3.7–5.0 s) |
| `hopIntervalMinMs` / `hopIntervalMaxMs` | 130 / 190 | n/a | ≥4 hops/s |
| `forceWinnerWindowMs` | 200 | n/a | O5/O6 (lock on the hot circle) |
| `minPlayers` / `maxPlayers` | 2 / 10 | n/a | Product |
| `spawnDebounceMs` | 60 | 0–120 | §3.4 |
| `swellMs` | 520 | n/a | O6 |
| `nonWinnerFadeDelayMs` / `nonWinnerFadeMs` | 600 / 400 | n/a | O7 |
| `mode` | `hopAndLock` | `hopAndLock`, `elimination` | Settings (§8) |
| `collapseMs` | 380 | n/a | §3.4b |
| `duelHeartbeatMs` / `duelIntervalMaxMs` | 700 / 330 | n/a | §3.4b |
| Elimination hop + beat schedule | see §4.6.2 | n/a | §4.6 |

### 4.3 Rules
- **R1** The winner is chosen **once, at hop start**. The hop sequence is cosmetic theatre. The final hot circle is always the winner.
- **R2** Fingers placed during hop or lock are ignored.
- **R3** A lift during *gather* resets the hold timer. A lift during *hop* **cancels the round** (otherwise a player could escape paying).
- **R4** In *lock*, lifted fingers keep rendering until all are up. Then reset.
- **R5** `pointercancel` is treated as a lift. OEM 3-finger gestures will therefore cancel a round (documented in §10).
- **R6** The 11th finger is ignored with a light "bump" haptic and `toastFull`.
- **R7** Backgrounding hard-resets the engine.
- **R8** Portrait lock. Rotation never occurs.

### 4.4 Fairness (release blocker)
- Winner index = `Random.secure().nextInt(n)`, uniform over armed fingers.
- Independent of pointer id, position, colour, touch order and pressure.
- No seed is exposed, logged or persisted.
- **Elimination mode:** the leaving order is a Fisher–Yates shuffle of the armed fingers with `SecureRng`; the payer is the last element. Every finger pays with probability 1/n and every finger is equally likely to leave in each position.
- **Tests** (§12): chi-square over 100 000 simulated rounds for n = 2…10, p ≥ 0.001; a "last-hot equals winner" invariant over 10 000 rounds; a "no consecutive duplicate hot" invariant.

### 4.5 Edge cases

| Case | Behaviour |
|---|---|
| Palm or knuckle graze | Ignored if lifted within `spawnDebounceMs`. Optional `radiusMajor` filter (log values first, default off). |
| Two fingers very close (< 1.2 R) | Allow overlap. Newer ring draws beneath older. |
| Finger slides | Ring follows. If it enters a dead zone mid-round, nothing happens (it is already registered). |
| Only 2 players | Hop alternates A,B,A,B. This is correct and still tense. |
| Hardware touch limit (cheap panels may cap at 5) | Undetectable by API. The hint shows the live player count so the table notices mismatches. |
| Screen off or incoming call mid-round | Backgrounded → hard reset (R7). |

### 4.6 Elimination mode (second game mode)

The owner's rule: **each selection round eliminates one circle, the remaining circles stay, and the last circle left pays.** An eliminated player is safe.

#### 4.6.1 Flow
```
gather ──(armed ≥ 2, stable ≥ holdMs, mode = elimination)──▶ reveal phase (Phase.hop)
 repeat while remaining > 1:
   hopping    glow hops among the REMAINING circles and ends on the one that is leaving
   collapsing the chosen circle implodes (380 ms) and is gone for the round
   beat       the remaining circles pulse once, then the next hop starts
 when remaining == 1 ──▶ lock: that circle swells and pays (same reveal as hop mode)
```

#### 4.6.2 Schedule (suspense curve: early rounds are quick, the final duel is slow)

| Remaining before the round | Hop duration | Beat after the collapse |
|---|---|---|
| ≥ 7 | 600–800 ms | 250 ms |
| 5–6 | 900–1100 ms | 300 ms |
| 3–4 | 1100–1500 ms | 500 ms |
| **2 (final duel)** | **2800–3600 ms**, decelerating hops, heartbeat | none (the lock follows the collapse) |

Hop interval outside the duel is 130–190 ms (as hop mode). Expected time after the hold: about 4 s (n = 2), 6 s (n = 3), 8 s (n = 4), 12 s (n = 6), 17 s (n = 10).

#### 4.6.3 Rules

| ID | Rule |
|---|---|
| E1 | At reveal start `order = shuffle(armedIds)` (Fisher–Yates, `SecureRng`). `order[0 … n−2]` leave in that sequence; **`order[n−1]` is the payer** (`winnerId`). |
| E2 | Each hop ends on the next circle to leave: in the last 200 ms the glow is forced onto it (as R1 for hop mode). |
| E3 | The glow never lands on the same circle twice in a row while 3 or more remain. In the final duel it alternates, which is expected. |
| E4 | A player whose circle was eliminated is safe and **may lift freely** (no cancel, no penalty). |
| E5 | A player whose circle is **still in** and lifts **cancels the round** (extends R3): toast, haptic, back to gather. |
| E6 | Fingers placed during the reveal or lock are ignored (R2). |
| E7 | Eliminated circles never come back during the round. |
| E8 | With n = 2 the reveal is only the final duel. |
| E9 | Backgrounding hard-resets (R7). Mode is read once, at reveal start. |

#### 4.6.4 Transitions inside the reveal phase (elimination)

| Stage | Trigger | Guard | Action | Event |
|---|---|---|---|---|
| (gather) | tick | armed ≥ min and `now − stableSince ≥ holdMs` | shuffle; stage = hopping; target = `order[0]` | `HopStarted` |
| hopping | tick | `now ≥ nextHop` and time left > 200 ms | hot ← random *other* remaining circle | `Hopped(step)` |
| hopping | tick | duel and `now ≥ nextBeat` | heartbeat | `DuelHeartbeat` |
| hopping | tick | time left ≤ 200 ms | hot ← target | none |
| hopping | tick | time left ≤ 0 | mark target eliminated; stage = collapsing | `Eliminated(id, remaining)` |
| collapsing | tick | `collapseMs` elapsed, remaining > 1 | stage = beat | `Beat(remaining)` |
| collapsing | tick | `collapseMs` elapsed, remaining = 1 | lock the payer | `Locked(winnerId)` |
| beat | tick | beat length elapsed | next target, stage = hopping | none |
| any | pointerUp | id already eliminated | `lifted = true` | none |
| any | pointerUp | id still remaining | remove finger, cancel round | `RoundCancelled` |

---

## 5. Architecture

### 5.1 Stack and rationale
- **Flutter (stable channel), Dart 3, Android first.** One codebase, a 60/120 Hz custom-paint canvas, and a clean path to iOS in v1.2. A WebView wrapper of the prototype was rejected: canvas `shadowBlur` is costly on low-end Android WebViews, and multi-touch latency is worse.
- **No state-management package.** The engine is a `ChangeNotifier`; the render clock is a `ValueNotifier<double>`. Fewer dependencies, fewer breakages, and the engine stays pure Dart and trivially testable.
- **Engine and renderer are decoupled.** The engine knows nothing about pixels. The painter knows nothing about rules.

### 5.2 Packages (add with `flutter pub add`, never copy versions from this file)
`shared_preferences` · `wakelock_plus` · `vibration` · `flutter_soloud` (fallback: `audioplayers` with low-latency mode) · `google_mobile_ads` *(phase P7 only)*. Dev: `flutter_lints`, `integration_test`.

### 5.3 Folder layout
```
billpay/
├─ implementation.md          ← this file
├─ Mind.md                    ← progress ledger (Appendix A)
├─ lib/
│  ├─ main.dart
│  ├─ app.dart
│  ├─ core/        palette.dart · easing.dart · rng.dart
│  ├─ engine/      game_config.dart · finger.dart · events.dart · game_engine.dart · reveal_strategy.dart
│  ├─ render/      arena_painter.dart · effects_layer.dart · glow_cache.dart (P6, optional)
│  ├─ ui/          arena_screen.dart · top_bar.dart · hint_label.dart · banner_slot.dart · settings_sheet.dart
│  ├─ services/    sensory.dart · audio.dart · prefs.dart · ads.dart (P7)
│  └─ l10n/        app_en.arb · app_hi.arb
├─ assets/sfx/     down.wav · tick.wav · boom.wav · cancel.wav · riser.wav
├─ android/app/src/main/kotlin/<pkg>/MainActivity.kt   (gesture exclusion, §10)
└─ test/ · integration_test/
```

### 5.4 Data flow
```
 Listener (raw pointers) ──▶ GameEngine ◀── Ticker (shared Stopwatch clock)
                                 │ events (sync broadcast stream)
                  ┌──────────────┼───────────────┐
                  ▼              ▼               ▼
              Sensory       EffectsLayer      HintLabel/TopBar
         (audio + haptics)  (shockwave+sparks)  (ListenableBuilder)
 GameEngine + clock ──▶ ArenaPainter (CustomPainter, repaint: clock)
```
**One time base.** The pointer handlers and the Ticker both read the same clock (a `Stopwatch` in production, behind an injectable `AppClock` so tests can drive time, §12.2). Never mix `PointerEvent.timeStamp` with ticker elapsed time.

### 5.5 `RevealStrategy` (two game modes share one engine)
```dart
abstract interface class RevealStrategy {
  void begin(List<int> fingerIds, double nowMs, void Function(EngineEvent) emit);
  bool step(double nowMs);              // true → the payer is known; the engine locks
  int? get hotId;                       // glow highlight (null = none)
  int get winnerId;                     // the payer
  Set<int> get eliminated;              // hop & lock: always empty
  Map<int, double> get collapseStartMs; // hop & lock: always empty
  double pulseAt(double nowMs);         // extra scale for remaining circles (beat / duel heartbeat); 0 in hop & lock
  bool get duel;                        // two circles left in elimination
}
```
v1 ships **`HopAndLockStrategy`** (the video, default) and **`EliminationStrategy`** (the owner's notes, §4.6). `Phase.hop` is the reveal phase of both. The mode comes from Settings (`mode`) and is read once at reveal start. P1.4 extracts the inline hop logic of §6.2 into `HopAndLockStrategy` with no behaviour change; P1.6 adds `EliminationStrategy` (§6.6).

---

## 6. Reference code (skeletons: adapt, compile, test)

### 6.1 `core/` and `engine/` primitives
```dart
// core/rng.dart
import 'dart:math';
abstract interface class Rng { int nextInt(int max); }
class SecureRng implements Rng { final _r = Random.secure(); @override int nextInt(int max) => _r.nextInt(max); }
class SeededRng implements Rng { SeededRng(int s) : _r = Random(s); final Random _r; @override int nextInt(int max) => _r.nextInt(max); }

// core/easing.dart
double easeOutBack(double t) { const c = 1.70158; final u = t - 1; return 1 + (c + 1) * u * u * u + c * u * u; }

// core/palette.dart
import 'dart:ui';
abstract final class Palette {
  static const bgTop = Color(0xFF1A0F3D), bgBottom = Color(0xFF05030D);
  static const hot = Color(0xFFFF2A55), winner = Color(0xFFFF1744), shock = Color(0xFFFF4D6D);
  static const finger = <Color>[
    Color(0xFFFF9F1C), Color(0xFFFF2FA3), Color(0xFFA45CFF), Color(0xFF2F8BFF), Color(0xFF25D9FF),
    Color(0xFFFFC7A8), Color(0xFF5DFF9A), Color(0xFFFFE14D), Color(0xFFFF6B6B), Color(0xFFC0FF3D),
  ];
}

// engine/game_config.dart  (defaults = §4.2)
class GameConfig {
  const GameConfig({
    this.holdMs = 2000, this.hopMinMs = 3500, this.hopMaxMs = 5500,
    this.hopIntervalMinMs = 130, this.hopIntervalMaxMs = 190, this.forceWinnerWindowMs = 200,
    this.minPlayers = 2, this.maxPlayers = 10, this.spawnDebounceMs = 60,
    this.swellMs = 520, this.nonWinnerFadeDelayMs = 600, this.nonWinnerFadeMs = 400,
  });
  final int holdMs, hopMinMs, hopMaxMs, hopIntervalMinMs, hopIntervalMaxMs, forceWinnerWindowMs,
      minPlayers, maxPlayers, spawnDebounceMs, swellMs, nonWinnerFadeDelayMs, nonWinnerFadeMs;
}

// engine/finger.dart
import 'dart:ui';
class Finger {
  Finger(this.id, this.pos, this.colorIndex, this.bornMs);
  final int id; Offset pos; final int colorIndex; final double bornMs; bool lifted = false;
}

// engine/events.dart
sealed class EngineEvent { const EngineEvent(); }
class FingerAdded extends EngineEvent { const FingerAdded(this.count); final int count; }
class HopStarted extends EngineEvent { const HopStarted(); }
class Hopped extends EngineEvent { const Hopped(this.step); final int step; }
class Locked extends EngineEvent { const Locked(this.winnerId); final int winnerId; }
class RoundCancelled extends EngineEvent { const RoundCancelled(); }
class RoundReset extends EngineEvent { const RoundReset(); }
class Rejected extends EngineEvent { const Rejected(); }
```

### 6.2 `engine/game_engine.dart`
```dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:ui';

enum Phase { idle, gather, hop, lock }

class GameEngine extends ChangeNotifier {
  GameEngine({this.cfg = const GameConfig(), Rng? rng}) : _rng = rng ?? SecureRng();
  final GameConfig cfg;
  final Rng _rng;
  final _ev = StreamController<EngineEvent>.broadcast(sync: true);
  Stream<EngineEvent> get events => _ev.stream;

  Phase phase = Phase.idle;
  final Map<int, Finger> fingers = {};
  int? hotId, winnerId;
  int round = 0;
  double nowMs = 0, lockedAtMs = 0;
  double _stableSince = 0, _hopEnd = 0, _nextHop = 0;
  int _step = 0;

  int get armedCount => fingers.values.where((f) => nowMs - f.bornMs >= cfg.spawnDebounceMs).length;
  double get holdProgress => (phase == Phase.gather && armedCount >= cfg.minPlayers)
      ? ((nowMs - _stableSince) / cfg.holdMs).clamp(0.0, 1.0).toDouble() : 0.0;

  void pointerDown(int id, Offset p, double now) {
    nowMs = now;
    if (phase != Phase.idle && phase != Phase.gather) return;           // R2
    if (fingers.containsKey(id)) return;
    if (fingers.length >= cfg.maxPlayers) { _emit(const Rejected()); return; } // R6
    final used = fingers.values.map((f) => f.colorIndex).toSet();
    final color = List.generate(Palette.finger.length, (i) => i).firstWhere((i) => !used.contains(i));
    fingers[id] = Finger(id, p, color, now);
    phase = Phase.gather; _stableSince = now;
    _emit(FingerAdded(fingers.length)); notifyListeners();
  }

  void pointerMove(int id, Offset p) {
    final f = fingers[id];
    if (f != null && !f.lifted) f.pos = p;
  }

  void pointerUp(int id, double now) {                                   // also used for pointercancel (R5)
    nowMs = now;
    final f = fingers[id]; if (f == null) return;
    switch (phase) {
      case Phase.lock:                                                    // R4
        f.lifted = true;
        if (fingers.values.every((x) => x.lifted)) _reset();
      case Phase.hop:                                                     // R3
        fingers.remove(id); _cancel();
      case Phase.gather:
        fingers.remove(id);
        if (fingers.isEmpty) { phase = Phase.idle; } else { _stableSince = now; }
      case Phase.idle:
        fingers.remove(id);
    }
    notifyListeners();
  }

  void hardReset(double now) { nowMs = now; if (phase != Phase.idle || fingers.isNotEmpty) _reset(); } // R7

  void tick(double ms) {
    nowMs = ms;
    if (phase == Phase.gather && armedCount >= cfg.minPlayers && ms - _stableSince >= cfg.holdMs) {
      _startHop();
    } else if (phase == Phase.hop) {
      _stepHop();
    }
  }

  void _startHop() {
    final ids = fingers.keys.toList(growable: false);
    winnerId = ids[_rng.nextInt(ids.length)];                              // R1: decided once, cryptographic RNG
    hotId = ids[_rng.nextInt(ids.length)];
    _hopEnd = nowMs + cfg.hopMinMs + _rng.nextInt(cfg.hopMaxMs - cfg.hopMinMs + 1);
    _nextHop = nowMs + 150; _step = 0; phase = Phase.hop;
    _emit(const HopStarted()); notifyListeners();
  }

  void _stepHop() {
    final left = _hopEnd - nowMs;
    if (nowMs >= _nextHop && left > cfg.forceWinnerWindowMs) {
      final others = fingers.keys.where((i) => i != hotId).toList(growable: false);
      hotId = others[_rng.nextInt(others.length)];                         // never the same twice in a row
      _nextHop = nowMs + cfg.hopIntervalMinMs + _rng.nextInt(cfg.hopIntervalMaxMs - cfg.hopIntervalMinMs + 1);
      _emit(Hopped(++_step));
    }
    if (left <= cfg.forceWinnerWindowMs) hotId = winnerId;                 // last hot == winner
    if (left <= 0) _lock();
  }

  void _lock() {
    phase = Phase.lock; lockedAtMs = nowMs; hotId = winnerId; round++;
    _emit(Locked(winnerId!)); notifyListeners();
  }

  void _cancel() {
    hotId = null; winnerId = null;
    phase = fingers.isEmpty ? Phase.idle : Phase.gather; _stableSince = nowMs;
    _emit(const RoundCancelled());
  }

  void _reset() {
    fingers.clear(); phase = Phase.idle; hotId = null; winnerId = null;
    _emit(const RoundReset()); notifyListeners();
  }

  void _emit(EngineEvent e) { if (!_ev.isClosed) _ev.add(e); }
  @override void dispose() { _ev.close(); super.dispose(); }
}
```

### 6.3 `render/arena_painter.dart`
```dart
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';

class ArenaPainter extends CustomPainter {
  ArenaPainter({required this.engine, required this.fx, required this.clock}) : super(repaint: clock);
  final GameEngine engine; final EffectsLayer fx; final ValueListenable<double> clock;

  final Map<int, double> _rot = {};
  final Map<int, MaskFilter> _blurs = {};
  final Paint _p = Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..blendMode = BlendMode.plus;
  double _last = 0;

  MaskFilter _blur(double sigma) =>
      _blurs.putIfAbsent((sigma * 4).round(), () => MaskFilter.blur(BlurStyle.normal, sigma)); // cache: no per-frame alloc

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock.value;
    final dt = (now - _last).clamp(0.0, 50.0).toDouble(); _last = now;
    final base = (size.shortestSide * .14).clamp(44.0, 64.0).toDouble();
    for (final f in engine.fingers.values) {
      final age = now - f.bornMs - engine.cfg.spawnDebounceMs;
      if (age >= 0) _finger(canvas, f, age, now, dt, base);
    }
    fx.paint(canvas, now, base, size);
  }

  void _finger(Canvas c, Finger f, double age, double now, double dt, double base) {
    final e = engine, cfg = e.cfg;
    final sc = easeOutBack((age / 240).clamp(0.0, 1.0).toDouble());
    var r = base * sc;
    var a = (sc * 1.4).clamp(0.0, 1.0).toDouble();
    var color = Palette.finger[f.colorIndex];
    var k = 1.0, w = 3.2; var halo = false;
    final speed = 1 + (e.phase == Phase.gather ? 3 * e.holdProgress : 0) + (e.phase == Phase.hop ? 4 : 0);
    final rot = _rot[f.id] = (_rot[f.id] ?? f.id * .7) + dt * .0012 * speed;

    if (e.phase == Phase.hop && f.id == e.hotId) {
      color = Palette.hot; k = 1.9; w = 4.2; halo = true;
      r *= 1.10 + .04 * math.sin(now / 40);
    } else if (e.phase == Phase.lock) {
      final lt = now - e.lockedAtMs;
      if (f.id == e.winnerId) {
        final t = (lt / cfg.swellMs).clamp(0.0, 1.0).toDouble();
        r *= 1 + 1.1 * easeOutBack(t) + .03 * math.sin(now / 90);
        color = Palette.winner; k = 2.4; w = 5.5; halo = true;
      } else {
        a *= lt < cfg.nonWinnerFadeDelayMs ? 1.0
            : (1 - (lt - cfg.nonWinnerFadeDelayMs) / cfg.nonWinnerFadeMs).clamp(0.0, 1.0).toDouble();
        if (a <= .01) return;
      }
    }
    c.save(); c.translate(f.pos.dx, f.pos.dy);
    if (halo) {
      final hr = r * 1.15;
      c.drawCircle(Offset.zero, hr, Paint()..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(Offset.zero, hr,
            [color.withValues(alpha: .67 * a), color.withValues(alpha: 0)]));
    }
    _ring(c, r,       w,       color, a,      rot,        3, 9 * k);
    _ring(c, r * .72, w * .8,  color, a,     -rot * 1.6,  5, 7 * k);
    _ring(c, r * .46, w * .6,  color, a * .8, rot * 2.4,  2, 5.5 * k);
    c.restore();
  }

  void _ring(Canvas c, double r, double w, Color col, double a, double rot, int n, double sigma) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    final seg = 2 * math.pi / n, sweep = seg * .62;
    _p..color = col.withValues(alpha: a * .55)..strokeWidth = w * 2.2..maskFilter = _blur(sigma);   // glow pass
    for (var i = 0; i < n; i++) { c.drawArc(rect, rot + i * seg, sweep, false, _p); }
    _p..color = col.withValues(alpha: a)..strokeWidth = w..maskFilter = null;                     // crisp pass
    for (var i = 0; i < n; i++) { c.drawArc(rect, rot + i * seg, sweep, false, _p); }
  }

  @override bool shouldRepaint(ArenaPainter old) => old.engine != engine || old.fx != fx;
}
```

### 6.4 `render/effects_layer.dart` (shockwave + sparks, pooled)
```dart
class EffectsLayer {
  final _rnd = math.Random();
  final List<_Spark> _sparks = List.generate(128, (_) => _Spark());
  double _waveAt = -1; Offset _wave = Offset.zero;
  final Paint _p = Paint()..blendMode = BlendMode.plus;

  void burst(Offset at, double now) {
    _waveAt = now; _wave = at;
    var n = 0;
    for (final s in _sparks) {
      if (n++ == 70) break;
      final a = _rnd.nextDouble() * math.pi * 2, v = .15 + _rnd.nextDouble() * .45, k = _rnd.nextDouble();
      s.x = at.dx; s.y = at.dy; s.vx = math.cos(a) * v; s.vy = math.sin(a) * v;
      s.born = now; s.life = 700 + _rnd.nextDouble() * 700; s.alive = true;
      s.color = k < .5 ? Palette.hot : (k < .75 ? const Color(0xFFFF9EC0) : const Color(0xFFFFFFFF));
    }
  }

  void paint(Canvas c, double now, double base, Size size) {
    if (_waveAt >= 0) {
      final p = (now - _waveAt) / 900;
      if (p >= 1) { _waveAt = -1; } else {
        _p..style = PaintingStyle.stroke..color = Palette.shock.withValues(alpha: 1 - p)
          ..strokeWidth = 4 * (1 - p) + 1..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
        c.drawCircle(_wave, base * 2 + p * .6 * math.max(size.width, size.height), _p);
      }
    }
    _p..style = PaintingStyle.fill..maskFilter = null;
    for (final s in _sparks) {
      if (!s.alive) continue;
      final t = (now - s.born) / s.life;
      if (t >= 1) { s.alive = false; continue; }
      _p.color = s.color.withValues(alpha: 1 - t);
      c.drawCircle(Offset(s.x + s.vx * (now - s.born), s.y + s.vy * (now - s.born)), 3 * (1 - t) + .5, _p);
    }
  }
}
class _Spark { double x = 0, y = 0, vx = 0, vy = 0, born = 0, life = 1; Color color = Palette.hot; bool alive = false; }
```

### 6.5 `ui/arena_screen.dart` (wiring)
```dart
class _ArenaScreenState extends State<ArenaScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _sw = Stopwatch()..start();                    // the ONE time base
  final engine = GameEngine();
  final clock = ValueNotifier<double>(0);
  late final fx = EffectsLayer();
  late final Ticker _ticker;
  late final StreamSubscription<EngineEvent> _sub;
  double get _now => _sw.elapsedMicroseconds / 1000.0;   // production clock; inject an AppClock for tests (§12.2)

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((_) { final ms = _now; clock.value = ms; engine.tick(ms); })..start();
    _sub = engine.events.listen((e) {
      if (e is Locked) fx.burst(engine.fingers[e.winnerId]!.pos, _now);
      sensory.handle(e);                               // audio + haptics (§7)
    });
  }

  void _down(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch && !kDebugMode) return;   // mouse only for desktop debugging
    if (_inDeadZone(e.position)) return;                            // §3.1: top-bar chips + banner slot (inflated)
    engine.pointerDown(e.pointer, e.localPosition, _now);
  }
  void _up(PointerEvent e) => engine.pointerUp(e.pointer, _now);    // up AND cancel (R5)

  @override void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) engine.hardReset(_now);     // R7
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.bgBottom,
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: RadialGradient(
          center: Alignment(0, -.7), radius: 1.2, colors: [Palette.bgTop, Palette.bgBottom])),
      child: Stack(children: [
        Positioned.fill(child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: (e) => engine.pointerMove(e.pointer, e.localPosition),
          onPointerUp: _up, onPointerCancel: _up,
          child: RepaintBoundary(child: CustomPaint(
              painter: ArenaPainter(engine: engine, fx: fx, clock: clock), size: Size.infinite)))),
        SafeArea(child: TopBar(engine: engine)),
        Align(alignment: Alignment.bottomCenter,
            child: Padding(padding: const EdgeInsets.only(bottom: 96), child: HintLabel(engine))),
        Align(alignment: Alignment.bottomCenter, child: SafeArea(child: BannerSlot(key: _bannerKey))),
      ]),
    ),
  );
  // dispose(): removeObserver, _sub.cancel(), _ticker.dispose(), clock.dispose(), engine.dispose()
}
```
`main.dart`: `WidgetsFlutterBinding.ensureInitialized()`, `SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])`, `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` (status bar **visible**, per O11), `wakelock_plus` enabled while the arena is mounted.

### 6.6 Elimination mode code (skeleton)

```dart
// engine/game_config.dart: add
enum GameMode { hopAndLock, elimination }
//   this.mode = GameMode.hopAndLock, this.collapseMs = 380, this.duelHeartbeatMs = 700, this.duelIntervalMaxMs = 330,
//   final GameMode mode; final int collapseMs, duelHeartbeatMs, duelIntervalMaxMs;

// engine/events.dart: add
class ElimStarted extends EngineEvent { const ElimStarted(); }          // optional; HopStarted may be reused
class Eliminated extends EngineEvent { const Eliminated(this.id, this.remaining); final int id, remaining; }
class Beat extends EngineEvent { const Beat(this.remaining); final int remaining; }
class DuelHeartbeat extends EngineEvent { const DuelHeartbeat(); }
```

```dart
// engine/elimination_strategy.dart   (needs: import 'dart:math' as math;)
enum ElimStage { hopping, collapsing, beat }

class EliminationStrategy implements RevealStrategy {
  EliminationStrategy(this.cfg, this._rng);
  final GameConfig cfg; final Rng _rng;
  late List<int> _order;                       // order.last is the payer
  final Set<int> _gone = {};
  final Map<int, double> _collapseAt = {};
  int _k = 0, _step = 0, _beatLen = 500; int? _hot;
  ElimStage _stage = ElimStage.hopping;
  double _stageStart = 0, _stageEnd = 0, _nextHop = 0, _nextBeat = 0;
  late void Function(EngineEvent) _emit;

  int get remaining => _order.length - _gone.length;
  int get _target => _order[_k];
  List<int> get _alive => _order.where((i) => !_gone.contains(i)).toList(growable: false);

  @override Set<int> get eliminated => _gone;
  @override Map<int, double> get collapseStartMs => _collapseAt;
  @override int get winnerId => _order.last;
  @override int? get hotId => _stage == ElimStage.hopping ? _hot : null;
  @override bool get duel => remaining == 2;
  double _beatStart = 0;
  @override double pulseAt(double now) {
    if (_stage == ElimStage.beat) { final p = ((now - _beatStart) / _beatLen).clamp(0.0, 1.0); return .08 * math.sin(math.pi * p); }
    if (duel && _stage == ElimStage.hopping) return .06 * math.sin(2 * math.pi * now / cfg.duelHeartbeatMs);
    return 0;
  }

  @override void begin(List<int> ids, double now, void Function(EngineEvent) emit) {
    _emit = emit; _order = [...ids];
    for (var i = _order.length - 1; i > 0; i--) {                    // Fisher–Yates with the secure RNG (E1)
      final j = _rng.nextInt(i + 1); final t = _order[i]; _order[i] = _order[j]; _order[j] = t;
    }
    _k = 0; _gone.clear(); _collapseAt.clear(); _startHop(now);
  }

  void _startHop(double now) {
    final rem = remaining;
    final (lo, hi, beat) = rem >= 7 ? (600, 800, 250) : rem >= 5 ? (900, 1100, 300) : rem >= 3 ? (1100, 1500, 500) : (2800, 3600, 0);
    _beatLen = beat; _stage = ElimStage.hopping; _stageStart = now; _step = 0;
    _stageEnd = now + lo + _rng.nextInt(hi - lo + 1);
    final alive = _alive; _hot = alive[_rng.nextInt(alive.length)];
    _nextHop = now + 150; _nextBeat = now + cfg.duelHeartbeatMs;
  }

  @override bool step(double now) {
    switch (_stage) {
      case ElimStage.hopping:
        final left = _stageEnd - now;
        if (now >= _nextHop && left > cfg.forceWinnerWindowMs) {
          final others = _alive.where((i) => i != _hot).toList(growable: false);
          _hot = others[_rng.nextInt(others.length)];                         // E3
          final p = ((now - _stageStart) / (_stageEnd - _stageStart)).clamp(0.0, 1.0);
          final iv = duel
              ? cfg.hopIntervalMinMs + (cfg.duelIntervalMaxMs - cfg.hopIntervalMinMs) * math.pow(p, 1.5)
              : cfg.hopIntervalMinMs + _rng.nextInt(cfg.hopIntervalMaxMs - cfg.hopIntervalMinMs + 1);
          _nextHop = now + iv; _emit(Hopped(++_step));
        }
        if (duel && now >= _nextBeat) { _nextBeat = now + cfg.duelHeartbeatMs; _emit(const DuelHeartbeat()); }
        if (left <= cfg.forceWinnerWindowMs) _hot = _target;                  // E2
        if (left <= 0) {
          _gone.add(_target); _collapseAt[_target] = now; _stage = ElimStage.collapsing; _stageStart = now;
          _emit(Eliminated(_target, remaining));
        }
        return false;
      case ElimStage.collapsing:
        if (now - _stageStart >= cfg.collapseMs) {
          if (remaining <= 1) return true;                                    // the last circle pays
          _k++; _stage = ElimStage.beat; _stageStart = _beatStart = now; _emit(Beat(remaining));
        }
        return false;
      case ElimStage.beat:
        if (now - _stageStart >= _beatLen) _startHop(now);
        return false;
    }
  }
}
```

```dart
// GameEngine changes (hop logic of §6.2 moves into HopAndLockStrategy; behaviour unchanged)
RevealStrategy? _strategy;
Set<int> get eliminated => _strategy?.eliminated ?? const {};
Map<int, double> get collapseStart => _strategy?.collapseStartMs ?? const {};
bool get duel => _strategy?.duel ?? false;
double pulseAt(double now) => _strategy?.pulseAt(now) ?? 0;

void _startHop() {                                    // the name is kept; it starts the reveal phase of either mode
  final ids = fingers.keys.toList(growable: false);
  _strategy = cfg.mode == GameMode.elimination ? EliminationStrategy(cfg, _rng) : HopAndLockStrategy(cfg, _rng);
  _strategy!.begin(ids, nowMs, _emit);
  winnerId = _strategy!.winnerId; hotId = _strategy!.hotId; phase = Phase.hop;
  _emit(const HopStarted()); notifyListeners();
}
void _stepHop() { if (_strategy!.step(nowMs)) { _lock(); } else { hotId = _strategy!.hotId; } }

// pointerUp, case Phase.hop (E4 / E5 / R3):
//   if (_strategy!.eliminated.contains(id)) { f.lifted = true; }        // safe player may lift
//   else { fingers.remove(id); _cancel(); }                            // a remaining player lifting cancels
```

```dart
// ArenaPainter._finger additions (elimination)
final cs = e.collapseStart[f.id];
if (cs != null) {                                         // this circle was eliminated
  final t = ((now - cs) / cfg.collapseMs).clamp(0.0, 1.0).toDouble();
  if (t >= 1) return;                                     // gone for the rest of the round (E7)
  r *= 1 - t * t * t; a *= 1 - t; k = 1.5;
  color = Color.lerp(color, const Color(0xFFFFFFFF), (t / .4).clamp(0.0, 1.0))!;
  rot += dt * .0012 * 5; _rot[f.id] = rot;                // spin ×6 in total (declare `rot` with `var` in §6.3, not `final`)
} else if (e.phase == Phase.hop) {
  r *= 1 + e.pulseAt(now);                                // beat pulse or duel heartbeat on remaining circles
}
// speed term: (e.phase == Phase.hop ? (e.duel ? 6 : 4) : 0)

// EffectsLayer: add puff(Offset at, Color c, double now): 24 sparks, speed .08–.28, life 400–800, colour c.
// ArenaScreen listener: if (e is Eliminated) fx.puff(engine.fingers[e.id]!.pos, Palette.finger[engine.fingers[e.id]!.colorIndex], _now);
```

---

## 7. Audio and haptics design

| Event | Sound (starting point; tune by ear) | Haptic |
|---|---|---|
| `FingerAdded(n)` | soft pluck (`down.wav`), playback rate `1 + 0.06·n` | 15 ms light |
| Hold phase | quiet riser (`riser.wav`) whose pitch and volume follow `holdProgress` | none |
| `HopStarted` | one-shot "whoosh in" | 30 ms |
| `Hopped` | short blip (`tick.wav`), pitch from a pentatonic set (random each hop) | 8 ms on **every second** hop (weak motors blur it) |
| `Locked` | sub boom 110→45 Hz + chime (`boom.wav`) | pattern `[0, 60, 40, 60, 40, 300]` |
| `RoundCancelled` | falling slide (`cancel.wav`) | 80 ms |
| `Rejected` | none | 20 ms bump |
| `Eliminated` | falling pop (`pop.wav`, 700→180 Hz slide, 0.22 s) | 40 ms |
| `DuelHeartbeat` | low thump (`thump.wav`, 70 Hz, 0.12 s) | `[20, 80, 20]` |
| `Beat` | none | none |

**Asset spec:** 44.1 kHz, mono, 16-bit WAV, each under 50 KB, peaks at about −3 dBFS, 5 ms fade-in/out to avoid clicks. Starting points on Kali (`sudo apt install sox`):
```bash
sox -n -r 44100 -c 1 assets/sfx/down.wav   synth 0.09 sine 520 fade h 0.005 0.09 0.05 vol 0.7
sox -n -r 44100 -c 1 assets/sfx/tick.wav   synth 0.07 triangle 520 fade h 0.005 0.07 0.04 vol 0.6
sox -n -r 44100 -c 1 assets/sfx/boom.wav   synth 0.7 sine 110-45 sine 660 fade h 0.01 0.7 0.5 vol 0.8
sox -n -r 44100 -c 1 assets/sfx/cancel.wav synth 0.35 square 300-90 fade h 0.005 0.35 0.25 vol 0.4
sox -n -r 44100 -c 1 assets/sfx/pop.wav    synth 0.22 sine 700-180 fade h 0.005 0.22 0.15 vol 0.7
sox -n -r 44100 -c 1 assets/sfx/thump.wav  synth 0.12 sine 70 fade h 0.005 0.12 0.10 vol 0.9
```
Use `flutter_soloud` for low latency (target under 50 ms input-to-sound). Check the package docs for its current API. Respect the sound/haptics toggles from §8. `Sensory.handle(EngineEvent)` is a single `switch` over the sealed events. Use `Vibration.vibrate(pattern: ...)` for the lock pattern and `HapticFeedback.lightImpact()` as the fallback.

---

## 8. Settings and persistence

| Key | Type | Default | Notes |
|---|---|---|---|
| `sound` | bool | true | Top-bar chip and Settings sheet |
| `haptics` | bool | true | Same |
| `skin` | string | `neon` | `sunburst` arrives in v1.1 |
| `mode` | string | `hopAndLock` | `hopAndLock` or `elimination`, chosen in the Settings sheet and read at the start of each round |
| `roundsToday` + `roundsDay` | int + date | 0 | Orange pill counter, resets at local midnight |
| `roundsSinceAd`, `lastInterstitialMs` | int | 0 | Frequency cap (§9) |

Settings sheet (`≡`): **game mode (Hop & lock / Elimination, each with its one-line description)**, sound, haptics, language (Hinglish/English), "How it works" (3 lines), Privacy Policy link, app version. No account, no analytics in v1 beyond what AdMob/Play collect (declare accurately in Data safety, §14).

---

## 9. Ads and monetisation rules

- **Banner:** anchored adaptive banner inside the reserved slot (§3.1). Loading or failing never changes arena geometry (O9). It may legitimately be empty (R3 in the video).
- **Interstitial:** only when `phase == idle`, after at least 3 completed rounds **and** at least 90 s since the last one. **Never** during gather, hop or lock. Never on app open.
- **Accidental-click defence:** dead zones (§3.1); no ad in the arena; no overlay or fake close buttons.
- **Dev builds use Google's test units only.** Test app ID `ca-app-pub-3940256099942544~3347511713`, test banner `ca-app-pub-3940256099942544/6300978111`, test interstitial `ca-app-pub-3940256099942544/1033173712`. Production IDs live in untracked config and are never committed.
- **Consent:** integrate Google's UMP consent flow before the first ad request (required for the EEA/UK; harmless elsewhere). Follow the current AdMob quick-start for manifest entries (`APPLICATION_ID`, the advertising-ID permission).
- **Not a child-directed app.** Do not tag it as such. Do not market it to children.

---

## 10. Android integration

| Topic | Implementation |
|---|---|
| Orientation | `SystemChrome.setPreferredOrientations([portraitUp])` **and** `android:screenOrientation="portrait"` in the manifest |
| System bars | Edge-to-edge, bars visible. Top bar sits inside `SafeArea` |
| Permissions | `VIBRATE` (normal permission). `INTERNET` and the ads permissions only from P7 |
| Keep screen on | `wakelock_plus` while the arena is mounted. Release on dispose |
| Back button | In idle, exits. During a round, cancels it (does not exit) |
| Pointer cancel | A system gesture (3-finger screenshot on some OEMs, edge swipe back) emits `pointercancel` → treated as a lift (R5). Document it in "How it works" |
| **Gesture exclusion** | Edge-swipe "back" can steal a finger placed near the screen edge. Ask Android to exclude the side edges (below). Android caps exclusion at **200 dp of height per edge**, so a centred strip is excluded |

```kotlin
// MainActivity.kt  (verify on a real gesture-nav device, then log it in Mind.md §8)
class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "billpay/gestures")
      .setMethodCallHandler { call, result ->
        if (call.method == "exclude") {
          val v = window.decorView
          v.post {
            val d = resources.displayMetrics.density
            val edge = (28 * d).toInt(); val span = (200 * d).toInt()
            val top = ((v.height - span) / 2).coerceAtLeast(0)
            ViewCompat.setSystemGestureExclusionRects(v, listOf(
              Rect(0, top, edge, top + span), Rect(v.width - edge, top, v.width, top + span)))
          }
          result.success(null)
        } else result.notImplemented()
      }
  }
}
```
Dart side: call `const MethodChannel('billpay/gestures').invokeMethod('exclude')` after the first frame and on size changes.

---

## 11. Performance playbook

| Tier | Technique | Use when |
|---|---|---|
| **A (v1 default)** | Arcs + cached `MaskFilter.blur`, additive blend, pooled sparks, no allocations in `paint()` except the halo shader (one circle at a time) | Always |
| **B** | Pre-baked glow sprites per palette colour, drawn with `drawImageRect` + `BlendMode.plus` instead of blurred strokes | p95 `paint()` > 8 ms on the low-end device |
| **C** | `FragmentProgram` (GLSL) neon-ring shader | Only if B is insufficient. Keep it behind a flag |

```dart
// Tier B helper
Future<ui.Image> bakeGlow(Color c, {int px = 256}) {
  final rec = ui.PictureRecorder(), canvas = Canvas(rec), mid = Offset(px / 2, px / 2);
  canvas.drawCircle(mid, px / 2, Paint()..shader = ui.Gradient.radial(mid, px / 2,
      [c.withValues(alpha: .55), c.withValues(alpha: 0)]));
  return rec.endRecording().toImage(px, px);
}
```

**Budgets (profile mode, physical device):** p95 raster+UI frame ≤ 12 ms on the low-end device, ≥ 58 fps sustained with 10 fingers during hop, release AAB size reported in `Mind.md`.
**Pitfalls:** never profile in debug; never run a `saveLayer` per ring; never create `Paint`/`MaskFilter` per frame; don't call `setState` per frame (the clock drives repaint only).

---

## 12. Testing and the video-parity protocol

### 12.1 Unit tests (pure Dart, `test/engine/`)
- **Transition coverage:** one test per row of the §4.1 table.
- **Invariants over 10 000 simulated rounds:** (a) at `Locked`, `hotId == winnerId`; (b) every `Hopped` changes `hotId`; (c) hop duration lies in `[hopMinMs, hopMaxMs]`; (d) a lift during hop emits `RoundCancelled` and the engine never reaches lock.
- **Elimination invariants over 10 000 simulated rounds per n:** (a) exactly n−1 `Eliminated` events, each id unique; (b) the payer is never eliminated and equals the last element of the shuffle; (c) at every `Hopped` the hot circle is a remaining one; (d) stage durations lie in the §4.6.2 ranges; (e) lifting a *remaining* finger emits `RoundCancelled`, lifting an *eliminated* one does not.
- **Fairness (release blocker):** 100 000 rounds per n with `SecureRng`, counting winners, then chi-square against uniform. Use a 50 ms tick step to keep it fast.

| df (n−1) | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| χ² critical, p = 0.001 | 10.83 | 13.82 | 16.27 | 18.47 | 20.52 | 22.46 | 24.32 | 26.12 | 27.88 |

Fail if χ² exceeds the critical value for that df. **Run it for both modes.** For elimination also test that each finger's elimination *position* is uniform (20 000 rounds each for n = 3, 4, 6, 10).

```dart
int playRound(GameEngine e, int n, double t0) {
  for (var i = 0; i < n; i++) { e.pointerDown(i + 1, Offset(100.0 * i, 300), t0); }
  var t = t0 + 100; e.tick(t);
  while (e.phase != Phase.lock) { t += 50; e.tick(t); if (t - t0 > 20000) throw StateError('stuck'); }
  final w = e.winnerId!;
  for (var i = 0; i < n; i++) { e.pointerUp(i + 1, t); }   // lock → all lifted → reset
  return w;
}
```

### 12.2 Widget and integration tests
- Inject the time base. Introduce `abstract class AppClock { double nowMs(); }` with a `StopwatchClock` (production) and a `FakeClock` (tests). `Stopwatch` is real time and does **not** advance under `tester.pump(duration)`.
- Multi-touch with `tester.startGesture(offset, pointer: n)`: four simultaneous gestures → pump 2.1 s (hold) → pump 6 s (hop) → assert phase `lock` → lift all → assert idle.
- Dead zones: a touch in the banner slot spawns no ring.
- Lifecycle: `AppLifecycleState.paused` mid-hop → hard reset.

### 12.3 Manual device matrix (log every row in `Mind.md §8`)
| Device class | Must verify |
|---|---|
| Low-end (2–3 GB RAM, 60 Hz) | p95 frame time, 10-finger hop, thermals after 10 min |
| Mid-range (90/120 Hz) | Smoothness, haptics feel, sound latency |
| Gesture-nav phone | Edge-finger stealing, exclusion strip, 3-finger OEM gestures |
| 3-button-nav phone | Layout parity with the video (bars visible) |
| Cheap panel (5-point touch, if available) | Behaviour when the 6th finger is silent |

### 12.4 Video-parity checklist (mirror in `Mind.md §3` with evidence)

| ID | Requirement | Pass criterion |
|---|---|---|
| V-01 | Ring centred on touch (O1) | Centre within 2 dp of the finger |
| V-02 | Ring size | Outer diameter about 32% of screen width on a 360 dp phone, clamped 100–146 dp |
| V-03 | Three segmented concentric rings (O3) | Visible in a zoomed screenshot, counter-rotating |
| V-04 | Distinct hue per finger (O4) | Palette order of §3.2, no duplicates up to 10 |
| V-05 | Staggered spawn pop (O2) | 240 ms `easeOutBack` overshoot visible in slow-mo |
| V-06 | Hold phase | ≥ 1.5 s, rotation visibly accelerating |
| V-07 | Hop look (O5) | One red-pink hot circle at a time, ≥ 4 hops/s |
| V-08 | Hop duration | 3.5–5.5 s |
| V-09 | No immediate repeat | Verified in test (b) and by eye |
| V-10 | Lock on the hot circle (O6) | Swell begins on the circle that was hot |
| V-11 | Swell | ≈ 2.1× in 520 ms, overshoot, crimson, heavy bloom |
| V-12 | Shockwave + sparks (flag `enableFinaleFx`) | Present when the flag is on, no frame drop |
| V-13 | Non-winners fade (O7) | Full for 600 ms, gone by 1000 ms |
| V-14 | Winner persists, then reset (O13) | Lifts keep the winner drawn; all up → idle |
| V-15 | Banner slot stability (O9) | Arena geometry identical with and without an ad |
| V-16 | Top bar (O10) | `≡` left, chips + orange pill right |
| V-17 | Background (O11) | Navy-violet radial, top glow, status bar visible |
| V-18 | Performance | ≥ 58 fps profile-mode, 10 fingers, low-end device |
| V-19 | No result card (O8) | Verdict is the swell; optional label is off by default |
| V-20 | Mid-hop lift cancels | Toast + haptic, back to gather |
| V-21 | Game-mode selector | Settings offers Hop & lock / Elimination; the choice survives a restart |
| V-22 | Elimination count | Exactly n−1 circles collapse, one at a time |
| V-23 | Collapse look (§3.4b) | White flash, shrink ≈ 380 ms, sparks, circle gone for the round |
| V-24 | Remaining circles | Stay in place and pulse once per beat |
| V-25 | Schedule | Hop and beat lengths within the §4.6.2 ranges |
| V-26 | Final duel | Two circles, heartbeat, decelerating hops (130 → 330 ms) |
| V-27 | Payer reveal | Same swell, bloom, shockwave as V-11; all other circles already gone |
| V-28 | Lift rules | An eliminated player lifting does nothing; a remaining player lifting cancels (toast + haptic) |

**Method:** record the app, extract frames, and compare with the reference at the same sampling rate.
```bash
adb shell screenrecord --time-limit 30 /sdcard/rec.mp4 && adb pull /sdcard/rec.mp4
ffmpeg -i rec.mp4 -vf "fps=4,scale=240:-1,tile=6x4" -frames:v 1 sheet.png
```
Do the same for the reference video and compare timing and colour side by side. Store both sheets under `docs/parity/` and cite the paths in `Mind.md`.

---

## 13. Phases (session-sized; one phase per session)

### P0 — Environment, scaffold, ledger
- [ ] P0.1 Install the toolchain on Kali (Appendix C). `flutter doctor -v` is clean for Android.
- [ ] P0.2 `flutter create --platforms android --org <your.reverse.domain> billpay`. Set the app label, init git, add `key.properties`, `*.jks`, `.env` to `.gitignore`.
- [ ] P0.3 Copy this file to the repo root. **Create `Mind.md` from Appendix A** and fill §0, §1 and §11.
- [ ] P0.4 Enable `flutter_lints`. Add `tool/check.sh` (`flutter analyze && flutter test`).
- [ ] P0.5 Run on a physical device (`adb devices`).
**DoD:** a blank gradient app runs on a real phone; `Mind.md` exists; first commit.

### P1 — Engine and fairness
- [ ] P1.1 `core/` primitives (§6.1). P1.2 `GameConfig`, `Finger`, events.
- [ ] P1.3 `GameEngine` per §6.2 and §4. P1.4 Extract `RevealStrategy` without changing behaviour.
- [ ] P1.5 Tests of §12.1 (transitions, invariants, chi-square n = 2…10).
- [ ] P1.6 `EliminationStrategy` (§4.6, §6.6) with the elimination invariants and fairness tests of §12.1.
**DoD:** all tests green; chi-square passes for every n in **both modes**; coverage of every §4.1 and §4.6.4 row recorded.

### P2 — Touch and static rings
- [ ] P2.1 `ArenaScreen` with the shared clock, `Listener`, gradient background.
- [ ] P2.2 `ArenaPainter`: spawn pop and three rotating rings (no hop/lock yet).
- [ ] P2.3 Palette assignment, debounce, 10-finger cap.
**DoD:** V-01…V-05, V-17.

### P3 — Choreography
- [ ] P3.1 Hold-phase rotation ramp. P3.2 Hot flash + halo. P3.3 Lock swell (winner) and non-winner fade.
- [ ] P3.4 `EffectsLayer` (shockwave, sparks). P3.5 Winner persists; reset when all lifted; mid-hop cancel.
- [ ] P3.6 Record, build the contact sheet, compare with the reference.
- [ ] P3.7 Elimination visuals (§3.4b): collapse, beat pulse, duel heartbeat and deceleration.
**DoD:** V-06…V-14 and V-20 with evidence; elimination V-22…V-27 with evidence.

### P4 — Audio and haptics
- [ ] P4.1 Generate assets (§7). P4.2 `Sensory` + audio service. P4.3 Toggles persisted. P4.4 Measure latency. P4.5 Elimination sounds (`pop`, `thump`).
**DoD:** every event in §7 has sound and haptic; toggles obeyed after restart.

### P5 — Chrome and copy
- [ ] P5.1 Top bar (`≡`, three chips, orange round-counter pill). P5.2 Hint label and toasts. P5.3 Settings sheet.
- [ ] P5.4 ARB files (Hinglish + English). P5.6 Game-mode selector in the Settings sheet, persisted (V-21). P5.5 Reserved banner slot (placeholder, debug border).
**DoD:** V-15, V-16, V-19, V-21, V-28.

### P6 — Android hardening and performance
- [ ] P6.1 Gesture exclusion (§10). P6.2 Lifecycle, wakelock, back-button behaviour, orientation lock.
- [ ] P6.3 Profile on the low-end device; apply Tier B only if needed. P6.4 Run the §12.3 matrix.
**DoD:** V-18; every matrix row logged; verification debt listed.

### P7 — Ads and consent
- [ ] P7.1 `google_mobile_ads` with test IDs. P7.2 Banner in the slot. P7.3 Interstitial caps. P7.4 UMP consent.
**DoD:** no arena shift; no ad ever during gather/hop/lock; production IDs absent from the repo.

### P8 — Release candidate and closed test
- [ ] P8.1 Signing key (Appendix C), release AAB, R8 smoke test. P8.2 Store listing, graphics, Data safety, content rating, ads declaration, privacy-policy URL (§14).
- [ ] P8.3 Upload to **closed testing**. P8.4 Recruit testers (aim above the minimum to absorb dropouts). P8.5 Track the count and day in `Mind.md §6`.
**DoD:** closed test live with the tester roster.

### P9 — Production and post-launch
- [ ] P9.1 Apply for production access when eligible. P9.2 Staged rollout (10% → 50% → 100%). P9.3 Watch Android vitals and ratings. P9.4 Plan v1.1.

**Rough pacing:** P0–P6 in about 7–9 focused sessions; P7–P8 in 2–3; the closed test then needs 14 uninterrupted days. Start recruiting testers during P5.

---

## 14. Release and Play Console

### 14.1 Account and testing gate (re-verify the day you start; policies move)
- As of 30 Nov 2026, Google Play Help states that **personal developer accounts created after 13 Nov 2023 must run a closed test with at least 12 testers opted in continuously for 14 days** before applying for production access. Organisation accounts are exempt but need business verification (e.g. a D-U-N-S number, which can take weeks).
- Also check the current **Android developer-verification** requirements and the current **target-API-level** deadline in Play Console. Do not rely on numbers from this file.

### 14.2 Build and signing
```bash
flutter build appbundle --release          # Play requires an .aab
```
Use Play App Signing. Keep the upload keystore backed up offline and out of git. Wire signing exactly as the official Flutter Android deployment guide shows. Bump `version:` in `pubspec.yaml` on every upload.

### 14.3 Listing, compliance and naming
| Item | Plan |
|---|---|
| Title | Decide with the owner (§17 Q1). Avoid anything that implies payment processing or affiliation with payment brands |
| Short description (≤ 80 chars) | "Rest your fingers, feel the suspense, find out who pays the bill." |
| Full description | State plainly: a social chooser game; **no real money, no payments, no prizes**; works offline; 2–10 players; two modes (Hop & lock, Elimination) |
| Graphics | 512×512 icon, 1024×500 feature graphic, phone screenshots from `adb exec-out screencap -p > shot.png` (follow the current asset specs) |
| Data safety | Declare ads/advertising ID and diagnostics **accurately** (match the SDKs actually shipped) |
| Content rating | Complete the IARC questionnaire honestly (no gambling, no violence) |
| Ads declaration | "Contains ads" = yes |
| Target audience | General audience, **not** children |
| Privacy policy | Public URL required (ads SDK). Host it on the studio site |
| App access | No login needed |

Positioning note: finger-chooser apps very likely already exist on Play. Search the store before locking the title and check how crowded the niche is. The differentiator is the **suspense choreography and polish** of this spec, so protect that in screenshots and the promo video.

---

## 15. Roadmap after v1

| Version | Feature | Source |
|---|---|---|
| v1.1 | Elimination variants (optional "skip to final duel" toggle, faster schedule for 8–10 players) | Playtests |
| v1.1 | **Sunburst skin** (radial rays around rings) as the first "sparkle type" | Owner's sketch |
| v1.1 | "Pro": remove ads (one-time purchase), unlock skins | Monetisation |
| v1.2 | iOS build | Reach |
| v1.3 | Share a result sticker, optional round history | Growth |

---

## 16. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Panel supports < 10 touch points | Fewer circles than people | Live player count in the hint; document the limit |
| OEM 3-finger gestures send `pointercancel` | Round cancels unexpectedly | R5 + the "How it works" note |
| Edge-swipe back steals a finger | Missing circle | Gesture-exclusion strip (§10) |
| Accidental banner taps | Invalid-traffic flags, revenue loss | Dead zones, reserved slot, no ads in the arena |
| Glow too heavy on low-end phones | Dropped frames, heat | Tier B/C (§11), profile early (P2) |
| Listing misread as a payment app | Policy rejection | Plain "no real money" copy, careful title |
| 14-day closed-test attrition | Launch delay | Recruit early, over-recruit, keep testers engaged |
| Perceived unfairness | Churn | Open about the uniform RNG; tests in repo |
| Quota exhaustion mid-phase | Lost context | Session-sized phases + `Mind.md` resume point |

---

## 17. Open questions for the owner (log in `Mind.md §7`)
1. **Q1** Final app name and package id? 2. **Q2** What did the orange pill mean in the reference? (Assumed: round counter, A-01.) 3. **Q3** Flat 2 s hold or player-count-based (§2.3)? 4. **Q4** Show a result label, or keep the verdict purely social (V-19)? 5. **Q5** Personal or organisation Play account? 6. **Q6** Default language Hinglish or English? 7. **Q7** Is the elimination schedule (§4.6.2) right, or should rounds be slower or faster? Skins stay in v1.1. 8. **Q8** Banner only at launch, or banner + interstitial? 9. **Q9** Should an eliminated circle leave a faint "safe" mark, or vanish completely as specified?

---

## Appendix A — `Mind.md` template (create it in P0, copy verbatim, then fill)

````markdown
# Mind.md — Bill Pay Selector (Progress Ledger)
> Single source of truth for project state. **Any AI model must read this fully before touching code.**
> Update at the END of every session. Never delete history; supersede it.

## 0. Snapshot (overwrite every session)
- Updated: <ISO datetime> by <agent / human>
- Current phase: P? — <title>      Overall: ?%
- Build: ✅/❌   `flutter analyze`: ✅/❌   Tests: <pass>/<total>
- **Resume point:** <exact file + the next concrete step>
- Last commit: <hash> — <message>

## 1. Phase board
| Phase | Title | Status (⬜ todo · 🟨 doing · ✅ done · ⛔ blocked) | Started | Done | Commit | Notes |
|---|---|---|---|---|---|---|
| P0 | Environment, scaffold, ledger | ⬜ | | | | |
| P1 | Engine and fairness | ⬜ | | | | |
| P2 | Touch and static rings | ⬜ | | | | |
| P3 | Choreography | ⬜ | | | | |
| P4 | Audio and haptics | ⬜ | | | | |
| P5 | Chrome and copy | ⬜ | | | | |
| P6 | Android hardening and performance | ⬜ | | | | |
| P7 | Ads and consent | ⬜ | | | | |
| P8 | Release candidate and closed test | ⬜ | | | | |
| P9 | Production and post-launch | ⬜ | | | | |

## 2. Task ledger (current phase)
- [ ] P?.1 …            <!-- copy from implementation.md §13; tick only when analyze + tests are green -->

## 3. Video-parity checklist (implementation.md §12.4)
| ID | Status (⬜/✅/❌) | Evidence (screenshot / contact-sheet path or commit) |
|---|---|---|
| V-01 … V-28 | ⬜ | |

## 4. Decision log (append-only)
| ID | Date | Decision | Why | Alternatives | Supersedes |
|---|---|---|---|---|---|
| D-00 | <date> | Elimination mode ships in v1 as a second mode next to Hop & lock | Owner request (§2.5) | Defer to v1.1 | n/a |

## 5. Assumptions and deviations
| ID | Assumption / deviation | Source | Needs owner confirmation? |
|---|---|---|---|
| A-01 | Orange pill = round counter | §3.5 | yes |

## 6. Metrics
| Metric | Value | Device / date |
|---|---|---|
| p95 frame time (ms) | | |
| Sustained fps, 10 fingers | | |
| Release AAB size (MB) | | |
| Fairness χ² per n | | |
| Closed-test testers opted in (of 12) / day (of 14) | | |
| Crash-free sessions | | |

## 7. Blockers and open questions for the owner
- [ ] Q1 … Q8 (implementation.md §17)

## 8. Verification debt (not yet proven on a real device or live service)
| Item | Exact check | Device | Status |
|---|---|---|---|

## 9. Next 3 actions
1. 2. 3.

## 10. Changelog (append-only, newest first)
`YYYY-MM-DD HH:MM · P?.? · what changed · files · result (tests/build)`

## 11. Environment facts
Flutter / Dart versions · SDK path · test devices · package id · keystore **path only** (never secrets)
````

**Mind.md rules**
- **M1** Update at the end of *every* session, even if nothing finished. State why.
- **M2** §0 is overwritten; §10 is append-only, newest first.
- **M3** Tick a task only when `flutter analyze` and `flutter test` are green and the result is recorded.
- **M4** A parity item turns ✅ only with evidence (path or commit).
- **M5** Never edit a decision. Add a new `D-xx` that supersedes it.
- **M6** Every verification-debt entry names the exact check and the device.
- **M7** Keep the file under about 600 lines. At each phase boundary, fold old changelog lines into a short "Archive" paragraph.
- **M8** No secrets, ever. Paths only.

---

## Appendix B — Paste-ready prompts for the coding agent

**Kickoff**
```
You are the lead engineer on "Bill Pay Selector", a Flutter Android party game.
Read implementation.md completely, then Mind.md (if it is missing, create it from Appendix A).
Execute ONLY Phase P0. Follow §0 strictly: no guessed numbers, no secrets in git,
analyze + tests green before ticking any task. When done, update Mind.md, commit,
and print the next three actions.
```
**Resume (use after any interruption)**
```
Read Mind.md, then implementation.md §0 and the current phase in §13.
Continue from the "Resume point". Do not redo completed tasks.
Update Mind.md before you stop, even if the phase is unfinished.
```
**Single phase**
```
Execute ONLY Phase P<n> of implementation.md. Meet its Definition of Done,
record evidence in Mind.md (§2, §3, §6, §8, §10), commit as "P<n>.<k>: ...", then stop.
```

---

## Appendix C — Kali Linux command cheatsheet

```bash
# 1) Toolchain (Kali default shell is zsh → ~/.zshrc)
sudo apt update && sudo apt install -y openjdk-17-jdk adb git curl unzip xz-utils zip sox ffmpeg
git clone https://github.com/flutter/flutter.git -b stable ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
flutter precache --android && flutter doctor -v

# 2) Android SDK (command-line tools route; install whatever `flutter doctor -v` asks for, never hardcode API levels)
mkdir -p ~/Android/cmdline-tools && cd ~/Android/cmdline-tools
unzip ~/Downloads/commandlinetools-linux-*_latest.zip && mv cmdline-tools latest
echo 'export ANDROID_HOME=$HOME/Android' >> ~/.zshrc
echo 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"' >> ~/.zshrc && source ~/.zshrc
sdkmanager "platform-tools" && flutter config --android-sdk "$ANDROID_HOME" && flutter doctor --android-licenses

# 3) Scaffold and run
flutter create --platforms android --org com.yourstudio billpay && cd billpay
flutter pub add shared_preferences wakelock_plus vibration flutter_soloud
adb devices                           # phone: Developer options → USB debugging
flutter run -d <device-id>
flutter run --profile -d <device-id>  # all performance work happens here
flutter analyze && flutter test

# 4) Evidence and parity
adb shell screenrecord --time-limit 30 /sdcard/rec.mp4 && adb pull /sdcard/rec.mp4
ffmpeg -i rec.mp4 -vf "fps=4,scale=240:-1,tile=6x4" -frames:v 1 sheet.png
adb exec-out screencap -p > shot_01.png
python3 -c "from PIL import Image; im=Image.open('frame.png').convert('RGB'); print('#%02X%02X%02X' % im.getpixel((X,Y)))"   # eyedropper

# 5) Release
keytool -genkey -v -keystore ~/billpay-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
flutter build appbundle --release && ls -lh build/app/outputs/bundle/release/app-release.aab
```
