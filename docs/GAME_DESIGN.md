# Jigsaw Joy — Prototype Design (v0.5.0-proto)

> Working title. Check the name for trademark conflicts before store submission.
> All numbers below are the values in code (`web/js/levels.js`, `web/js/effects.js`,
> `web/js/screens/shop.js`). Change them there, then here.

## Concept
A cute, relaxing jigsaw game for a broad US audience (rated Everyone). Two hooks:
1. **Stages** — a curated path of public-domain masterpieces and cute art.
   Plus a free **Gallery** of 36 more pictures, open from the start in every size.
2. **My Photo** — take or pick any photo and it becomes a puzzle on the device, in 4 sizes,
   optionally restyled (Pop Art, Comic…) and given a moving "magic" effect (Hologram…).

## Lobby
- The feature card shows **what you were last playing**: the last photo puzzle you placed a
  piece in (photo or Gallery), otherwise the last stage you placed a piece in, otherwise the
  furthest unlocked stage. It shows the picture with the unplaced pieces covered, a progress bar, and
  "Continue 15×15 · 40 / 225 placed".
- Side buttons: **Daily** (30-day attendance) and **Shop**, each with a "!" dot when
  something is ready. Wallet (gold + gems) at the top.
- Levels, Gallery and My Photos buttons below.

## Gallery (free)
- 36 public-domain pictures (Art Institute of Chicago, CC0) in 5 categories: Animals, Flowers,
  Fruit, Scenery, People. Square 1024 px crops in `assets/art/free_XX.jpg`, credits in
  `web/js/data/gallery.js`.
- Each one plays in 5×5 / 7×7 / 10×10 / 15×15, with stars per size and a resumable run (like a
  photo puzzle). First clear per size pays the photo rewards (30 / 60 / 120 / 250 gold).

## Stages
| Stages | Grid | Pieces | In prototype |
|---|---|---|---|
| 1–20 | 5×5 | 25 | yes |
| 21–50 | 7×7 | 49 | yes |
| 51–200 | 10×10 | 100 | planned ("Coming Soon" tile) |

Art for stages 1–50: public-domain works verified through the Art Institute of Chicago
and The Met open-access APIs (see `ART_CREDITS.md`).

## Board & tray (difficulty)
Benchmarked against Magic Jigsaw Puzzles, Jigsaw Puzzles Epic, Jigsaw Puzzle⁺ and Jigsaw Bug:
in those apps the board starts **empty**; a ghost picture or visible cut lines are opt-in
helpers, not the default. We follow that:
- **Empty mat.** No ghost picture and no cut lines on the board, in every stage and photo size.
- **Peek** (free, unlimited): the eye button floats the whole picture in a small card, like the
  picture on a puzzle box. It stays up while you play; drag it anywhere, tap it to switch
  between small (30% of the board) and big (62%), close it with × or the eye. Open/size/position
  are remembered. The card hides on completion. Peek never costs gold or stars.
- **Tray shows 6–8 pieces** (2 rows × 3–4 columns; 1 row × 4–6 on very short screens) with
  `<` `>` page buttons, a page counter, and swipe-to-page.
- **Free placement (like a real puzzle mat):** a piece dropped anywhere on the board stays
  there, so pieces can be laid out and compared. Parked pieces zoom and pan with the board, can
  be picked up again, and go back to the tray when dropped off the board. They are saved and
  restored exactly. A wrong spot gives no feedback and no penalty.
- Snap only when dropped near the right spot: tolerance `max(35% of a cell, min(14 px, 45%))`
  on screen. Parked pieces on that spot make room (they move to the snapped piece's old spot on
  the board, or back to the tray).
- **Spread** (Puzzle Pass): pours every remaining piece onto the empty spots of the board, one
  piece per spot and never on its own spot, so a 100- or 225-piece puzzle can be solved by
  moving pieces on the board instead of dragging each one from the tray.
- **Gather** (free): while any unplaced piece is parked on the board, the Spread button becomes
  Gather. It brings every parked piece back to the front of the tray (shuffled); placed pieces
  stay. With nothing parked it is Spread again.
- Two fingers always pinch/pan the board, even when the first finger was holding a piece
  (the piece goes back where it came from).
- Big boards (10×10, 15×15) get **Zoom** (pinch, double-tap or button, up to cells ≈ 64 px).
  Hints pan the view to their spot.
- Stars from hints used: 3★ = none, 2★ ≤ max(2, 10% of
  pieces), else 1★. Wrong drops are not counted (pieces can be parked anywhere).
- Stage 1 shows a one-time tutorial hand.

## Helpers
- **Peek** (eye): the picture card, see above.
- **Edges** (frame): tray shows only border pieces.
- **Hint** (bulb): flies one piece into place. 3 free (shared across puzzles), then 50 gold.

## Saving / resume
- Every placed piece is saved. Quit at 40 / 100 and the lobby and the level resume at 40,
  with the same piece shapes and tray order (seeded RNG).
- One run per stage and one per photo (with its size); up to 20 of each kind are kept
  (the oldest is dropped).
- Picking a different size for a photo that has a run asks before discarding it.

## Economy (prototype values)
- Start: 1,000 gold, 50 gems, 3 hints, and **one free photo puzzle** (ticket): the first photo
  costs nothing, so the 1,000 gold stay. (Saves from before v0.4 also get the ticket.)
- Stage clear: **100 gold** first time, 20 on replays.
- Photo clear (first time per size): 5×5 = 30, 7×7 = 60, 10×10 = 120, 15×15 = 250; replays 10.
- **Add a photo: 1,000 gold** (charged only after it is saved). One photo = all 4 sizes.
  Up to 30 photos (no silent deletion, since they were paid for).
- **Daily (30 days):** one claim per local calendar day; a missed day does not reset.
  Week 1: 100, 150, 200 gold, 10 gems, 250, 300 gold, **50 gems**.
  Week 2: 200, 250 gold, 20 gems, 300, 350, 400 gold, **80 gems**.
  Week 3: 300, 350 gold, 30 gems, 400, 450, 500 gold, **120 gems**.
  Week 4: 400, 450 gold, 40 gems, 500, 550, 600 gold, **150 gems**.
  Day 29: **1,000 gold**. Day 30: **Hologram magic** (300 gems if already owned). Then it repeats.
- **Shop:** Free Gift +100 gold every 4 h (where a rewarded ad would go later).
  Gold for gems: 1,000 / 60, 5,500 / 300, 12,000 / 600.
  Gem packs (TEST MODE — no real payment): 80 $0.99, 500 $4.99, 1,200 $9.99, 3,000 $19.99.
- **Puzzle Pass** (monthly subscription, TEST MODE): $2.99 / month, unlocks Spread on every
  puzzle. One free Spread to try it. Shown in the shop and when Spread is tapped without it,
  with the renewal terms.
- Reset progress keeps purchases (gems, unlocked styles/magic, Puzzle Pass), an unused free
  photo ticket, and settings.

## Photo decoration (spend)
- **Styles** (baked into the picture, try-before-buy preview): Original, Vivid (free);
  Pop Art 120, Comic 120, Vintage 90, Dreamy 90 gems.
- **Magic** (live effect over the picture, shown in the gallery, lobby and on completion):
  Hologram 300 (tilt-reactive), Sparkle 200, Living 250, Rainbow 150 gems.
  While solving, **every piece carries it too**: the detail is drawn into each piece image
  (hologram foil bands and rainbow rim, glitter and star glints, a rainbow edge, warm light
  and motes; board-wide gradients line up across pieces), and the pieces in the tray or in
  hand also get a moving sheen (CSS, masked to the piece). Pieces lying on the board stay
  still, so a 225-piece board costs nothing extra.
- Unlocks are permanent and work on every photo.

## Feel ("juice")
Procedural WebAudio SFX (toggleable; no background music), native haptics through
the Android bridge, squash/pop animations, particle bursts, confetti, combo words, shine sweep
and a 1.8 s full-picture reveal on completion. Reduced-motion is respected.

## Tech
- Game: HTML5 + vanilla ES modules, no runtime dependencies, works offline.
- Progress in `localStorage` (validated on load); photos in IndexedDB on the device only.
- Android shell: Kotlin WebView host (see `android/README.md`), secure asset loader,
  message-listener bridge restricted to the app origin, system photo picker / camera,
  no Internet permission.
- Big boards (225 pieces) stay smooth: each piece is rendered once to a canvas and then shown as
  a plain image (every canvas is its own GPU layer: 914 layers → 13 at 225 pieces), the resting
  drop shadow is drawn into the piece instead of a CSS filter, only pieces in motion get
  `will-change`, pinch/pan updates once per frame, and the board canvases are capped at 2048 px.
  Headless Chromium, CPU ×4, DPR 2.75, 225 pieces spread: pinch frames over 34 ms 50 → 0.
- **Heat / battery — power governor** (`js/engine/power.js`). The game draws only when something
  changes; looping decorations are the only things that would redraw a still screen, so:
  - *Idle sleep:* 8 s without a touch → `html.is-idle` pauses every looping animation (logo,
    pulsing tiles, badges, win rays, Magic effects, piece sheen) and the hologram loop stops.
    The next touch wakes them.
  - *Hologram:* one shared loop capped at 30 fps that runs only while something moves (finger,
    a real tilt of ≥ ~1°, or the slow sweep while awake) and only for holograms on screen
    (IntersectionObserver); it stops by itself.
  - *Tray sheen* on Magic pieces plays once per tray page and loops only on the piece in hand.
  - *Battery Saver* (Settings): decorations never loop; fewer particles.
  - *Android:* the WebView's JS timers are paused (`pauseTimers`) in the background, after the
    save has run.
  - The old hidden Peek layers (a full-board image and a 2048 px cut-line canvas, ≈16 MB) are gone.
  - Measured (headless Chromium, DPR 2.75, untouched screen, after the 8 s idle):
    home 60 → 0 frames/s, levels 60 → 0, hologram screens 60 frames/s + 115–420 paints/s → 0.
    While awake: hologram 60 → 30 frames/s; Magic photo puzzle tray 60 frames/s + 420 paints/s → ≈1.
- Why not an engine like Godot: the heat came from always-on decorations, not from the DOM.
  Godot would mean rewriting every screen and shipping its runtime in the APK; the same
  on-demand rule is applied here directly.

## Before a real launch
- Real Google Play Billing (and server-side receipt checks) instead of the test shop; the
  Puzzle Pass as a Play subscription (renewal, cancel, grace period, restore on reinstall).
- Privacy policy published at a URL; Data safety form.
- If kids are a target audience: Families policy (gem purchases need extra care).
- Trademark search for the name; Play App Signing + keystore backup.
