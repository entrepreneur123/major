// Stage configuration + the whole in-game economy in one place.
import { ARTWORKS } from './data/artworks.js';

export const PLANNED_STAGES = 200;          // design target
export const STAGE_COUNT = Math.min(50, ARTWORKS.length); // shipped in the prototype

/** 1–20: 5×5, 21–50: 7×7, 51+: 10×10 */
export function gridFor(stage) {
  if (stage <= 20) return 5;
  if (stage <= 50) return 7;
  return 10;
}

export function artFor(stage) {
  return ARTWORKS[stage - 1] || null;
}


// ---- rewards ---------------------------------------------------------------
export const STAGE_CLEAR_GOLD = 100;   // first clear of a stage
export const STAGE_REPLAY_GOLD = 20;   // replays (kept small so farming is not worth it)
export const PHOTO_CLEAR_GOLD = { 5: 30, 7: 60, 10: 120, 15: 250 }; // first clear per size
export const PHOTO_REPLAY_GOLD = 10;

export function stageReward(firstClear) {
  return firstClear ? STAGE_CLEAR_GOLD : STAGE_REPLAY_GOLD;
}
export function photoReward(grid, firstClear) {
  return firstClear ? PHOTO_CLEAR_GOLD[grid] ?? 30 : PHOTO_REPLAY_GOLD;
}

/**
 * Star rating from the help used. Pieces can be parked anywhere on the board (like a real
 * puzzle mat), so wrong drops are not punished; hints and paid peeks are.
 */
export function assistsFor(hintsUsed, peeks) {
  return hintsUsed + Math.max(0, peeks - FREE_PEEKS);
}
export function starsFor(assists, total) {
  if (assists <= 0) return 3;
  if (assists <= Math.max(2, Math.round(total * 0.1))) return 2;
  return 1;
}

// ---- costs -------------------------------------------------------------------
export const PHOTO_COST = 1000;   // gold to turn one photo into a puzzle (all 4 sizes)
export const HINT_COST = 50;      // gold, once the free hints are used up
export const FREE_PEEKS = 3;      // per puzzle
export const PEEK_COST = 30;      // gold per peek after that
export const BONUS_GOLD = 100;
// Puzzle Pass (monthly subscription): Spread pours every loose piece onto the board.
export const PASS_PRICE = '$2.99';
export const PASS_DAYS = 30;
export const SPREAD_FREE_TRIALS = 1; // one free try so players see what they get    // free gift in the shop
export const BONUS_COOLDOWN_MS = 4 * 60 * 60 * 1000;

/** Snap tolerance in screen px for a cell drawn `cell` px wide. */
export function snapTolerance(cell) {
  return Math.max(0.35 * cell, Math.min(14, 0.45 * cell));
}

// ---- 30-day check-in ---------------------------------------------------------
// type: 'gold' | 'gems' | 'magic' (unlocks a photo magic; gems instead if owned)
export const ATTENDANCE = [
  { gold: 100 }, { gold: 150 }, { gold: 200 }, { gems: 10 }, { gold: 250 }, { gold: 300 }, { gems: 50, big: true },
  { gold: 200 }, { gold: 250 }, { gems: 20 }, { gold: 300 }, { gold: 350 }, { gold: 400 }, { gems: 80, big: true },
  { gold: 300 }, { gold: 350 }, { gems: 30 }, { gold: 400 }, { gold: 450 }, { gold: 500 }, { gems: 120, big: true },
  { gold: 400 }, { gold: 450 }, { gems: 40 }, { gold: 500 }, { gold: 550 }, { gold: 600 }, { gems: 150, big: true },
  { gold: 1000, big: true }, { magic: 'hologram', gemsIfOwned: 300, big: true },
];
