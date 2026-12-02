// Inventory layout rules (fork patch, Heritage-RP/PRODUCTION-SERVER#927, #928), pure so tests/layout.test.ts checks
// them: the 14 worn slots (31–44) drawn around the player's character, the segmented weight gauge, the slot whose item
// card is shown, the horizontal place of the character preview. No React, no store: the components call these.

/** First and last worn slot of a player inventory (clothing and accessories, read by the clothing resource). */
export const WORN_FIRST = 31;
export const WORN_LAST = 44;

/** Worn slots left of the character, top to bottom: hat, mask, glasses, ears, chain, undershirt, pants. */
export const WORN_LEFT: readonly number[] = [31, 38, 39, 40, 41, 32, 36];
/** Worn slots right of the character, top to bottom: jacket, body armour, gloves, bracelet, watch, bag, shoes. */
export const WORN_RIGHT: readonly number[] = [33, 34, 35, 42, 43, 44, 37];

/** Locale key of each worn slot's kind (`ui_slot_*` of locales/*.json). */
export const WORN_LABELS: Readonly<Record<number, string>> = {
  31: 'ui_slot_hat',
  32: 'ui_slot_undershirt',
  33: 'ui_slot_jacket',
  34: 'ui_slot_armor',
  35: 'ui_slot_gloves',
  36: 'ui_slot_pants',
  37: 'ui_slot_shoes',
  38: 'ui_slot_mask',
  39: 'ui_slot_glasses',
  40: 'ui_slot_earrings',
  41: 'ui_slot_chain',
  42: 'ui_slot_bracelet',
  43: 'ui_slot_watch',
  44: 'ui_slot_bag',
};

interface SlotLike {
  slot: number;
  name?: string;
}

/** True for a worn slot of a player inventory: any other inventory keeps a plain grid. */
export function isWornSlot(inventoryType: string, slot: number): boolean {
  return inventoryType === 'player' && slot >= WORN_FIRST && slot <= WORN_LAST;
}

/** The slots of the grid: every slot but the worn ones for a player, every slot for anything else. */
export function gridSlots<T extends SlotLike>(inventoryType: string, items: readonly T[]): T[] {
  return items.filter((item) => !isWornSlot(inventoryType, item.slot));
}

/** The worn slots of a player inventory in the order of `side`, an empty slot where the inventory has none. */
export function wornSlots<T extends SlotLike>(items: readonly T[], side: readonly number[]): (T | { slot: number })[] {
  return side.map((slot) => items.find((item) => item.slot === slot) ?? { slot });
}

/** How many worn slots hold an item (the `n / 14` of the worn panel's header). */
export function wornCount(items: readonly SlotLike[]): number {
  return items.filter((item) => item.name && isWornSlot('player', item.slot)).length;
}

export type WeightLevel = 'ok' | 'heavy' | 'full';

/**
 * The segmented weight gauge: how many of `count` segments are lit and the level that colours them. A carried weight
 * lights one segment at least; `heavy` from 80 %, `full` at the maximum or over it. No maximum (an inventory without
 * weight): nothing lit.
 */
export function weightSegments(weight: number, maxWeight: number | undefined, count = 20): { lit: number; level: WeightLevel } {
  if (!maxWeight || maxWeight <= 0 || !Number.isFinite(weight) || weight <= 0) return { lit: 0, level: 'ok' };
  const ratio = weight / maxWeight;
  const lit = Math.min(count, Math.max(1, Math.round(ratio * count)));
  return { lit, level: ratio >= 1 ? 'full' : ratio >= 0.8 ? 'heavy' : 'ok' };
}

/** A weight in grams as kilograms with one decimal (`18.4`), the locale's decimal separator. */
export function kilograms(grams: number, locale = 'fr'): string {
  return (Math.round(grams / 100) / 10).toLocaleString(locale, { minimumFractionDigits: 1, maximumFractionDigits: 1 });
}

/** The item a selection points at, when that slot of `items` still holds one: a moved or used item ends it. */
export function selectedItem<T extends SlotLike>(items: readonly T[], slot: number | null): T | null {
  if (slot === null) return null;
  const item = items.find((entry) => entry.slot === slot);
  return item && item.name ? item : null;
}

/** Default place of the character preview: the middle of the screen. */
export const PREVIEW_X = 0.5;

/**
 * Horizontal place of the character preview, as a fraction of the screen width (convar `inventory:pedx`): where the
 * game draws the ped of its frontend menu, so that the worn panel stands around it. Clamped to 0.3–0.7 so the three
 * panels stay on screen; anything else is the default.
 */
export function previewX(value: unknown): number {
  const number = typeof value === 'string' ? Number(value.trim().replace(',', '.')) : value;
  if (typeof number !== 'number' || !Number.isFinite(number) || (typeof value === 'string' && value.trim() === '')) {
    return PREVIEW_X;
  }
  return Math.min(0.7, Math.max(0.3, number));
}

/**
 * Where the game draws the ped of the character preview, top of the head to the feet, as fractions of the screen
 * height (frontend menu, `GivePedToPauseMenu(ped, 1)`): measured in game at 1920×1080, 285 px to 830 px. The frontend
 * menu scales with the screen height, so the same fractions hold at any 16:9 resolution.
 */
export const PED_BAND = { top: 0.26, bottom: 0.77 } as const;

/** Room left above the head and under the feet, inside the see-through middle of the worn panel. */
export const PED_MARGIN = 0.025;
/** Above the worn slots: the panel's top padding, its header and the gap under it (index.scss: 1.4 + 3.4 + 1.2 vh). */
export const WORN_HEADER = 0.06;
/** Under the worn slots: the panel's bottom padding (index.scss: 1.8 vh). */
export const WORN_FOOTER = 0.018;
/** Between the worn panel and the item card under it (index.scss: the column gap, 1.4 vh). */
export const CONTROL_GAP = 0.014;

/** The middle column top to bottom, in fractions of the screen height (CSS reads them as `--inv-worn-*`). */
export interface MiddleLayout {
  /** Top of the worn panel, and of the two other panels. */
  panelTop: number;
  /** The worn slots and the see-through middle: the whole ped stands between `bodyTop` and `bodyBottom`. */
  bodyTop: number;
  bodyBottom: number;
  /** Bottom of the worn panel. */
  panelBottom: number;
  /** Top of the item card and its actions, under the ped's feet. */
  controlTop: number;
}

/**
 * The middle column around the ped (PRODUCTION-SERVER#928): the worn slots and their see-through middle span the ped
 * with `PED_MARGIN` above and under it, the header above, the item card below — nothing of the page over the ped.
 */
export function middleLayout(band: { top: number; bottom: number } = PED_BAND): MiddleLayout {
  const bodyTop = band.top - PED_MARGIN;
  const bodyBottom = band.bottom + PED_MARGIN;
  const panelBottom = bodyBottom + WORN_FOOTER;
  return { panelTop: bodyTop - WORN_HEADER, bodyTop, bodyBottom, panelBottom, controlTop: panelBottom + CONTROL_GAP };
}
