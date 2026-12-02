import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import {
  CONTROL_GAP,
  PED_BAND,
  WORN_FOOTER,
  WORN_HEADER,
  WORN_LABELS,
  WORN_LEFT,
  WORN_RIGHT,
  gridSlots,
  isWornSlot,
  kilograms,
  middleLayout,
  previewX,
  selectedItem,
  weightSegments,
  wornCount,
  wornSlots,
} from '../src/helpers/layout';

describe('worn slots (#928)', () => {
  it('are the 14 slots 31 to 44, seven on each side, each once', () => {
    const all = [...WORN_LEFT, ...WORN_RIGHT].sort((a, b) => a - b);
    expect(WORN_LEFT).toHaveLength(7);
    expect(WORN_RIGHT).toHaveLength(7);
    expect(all).toEqual(Array.from({ length: 14 }, (_, i) => 31 + i));
  });

  it('follow the mockup: head to legs on the left, jacket to shoes on the right', () => {
    expect(WORN_LEFT.map((slot) => WORN_LABELS[slot])).toEqual([
      'ui_slot_hat', 'ui_slot_mask', 'ui_slot_glasses', 'ui_slot_earrings', 'ui_slot_chain', 'ui_slot_undershirt', 'ui_slot_pants',
    ]);
    expect(WORN_RIGHT.map((slot) => WORN_LABELS[slot])).toEqual([
      'ui_slot_jacket', 'ui_slot_armor', 'ui_slot_gloves', 'ui_slot_bracelet', 'ui_slot_watch', 'ui_slot_bag', 'ui_slot_shoes',
    ]);
  });

  it('only exist in a player inventory', () => {
    expect(isWornSlot('player', 31)).toBe(true);
    expect(isWornSlot('player', 44)).toBe(true);
    expect(isWornSlot('player', 30)).toBe(false);
    expect(isWornSlot('player', 45)).toBe(false);
    expect(isWornSlot('stash', 35)).toBe(false);
  });

  it('leave the grid of a player, not the grid of a stash', () => {
    const items = Array.from({ length: 50 }, (_, i) => ({ slot: i + 1 }));
    expect(gridSlots('player', items).map((item) => item.slot)).toEqual([
      ...Array.from({ length: 30 }, (_, i) => i + 1),
      ...Array.from({ length: 6 }, (_, i) => 45 + i),
    ]);
    expect(gridSlots('stash', items)).toHaveLength(50);
  });

  it('come in the side order, empty where the inventory has nothing', () => {
    const items = [{ slot: 38, name: 'mask' }, { slot: 31, name: 'hat' }];
    expect(wornSlots(items, WORN_LEFT).slice(0, 3)).toEqual([{ slot: 31, name: 'hat' }, { slot: 38, name: 'mask' }, { slot: 39 }]);
  });

  it('are counted when they hold an item', () => {
    expect(wornCount([{ slot: 31, name: 'hat' }, { slot: 32 }, { slot: 5, name: 'water' }, { slot: 44, name: 'bag' }])).toBe(2);
  });
});

describe('weight gauge (#927)', () => {
  it('lights the share of 20 segments the weight takes', () => {
    expect(weightSegments(18400, 30000)).toEqual({ lit: 12, level: 'ok' });
    expect(weightSegments(15000, 30000, 10)).toEqual({ lit: 5, level: 'ok' });
  });

  it('lights one segment for any carried weight, none for nothing', () => {
    expect(weightSegments(10, 30000).lit).toBe(1);
    expect(weightSegments(0, 30000).lit).toBe(0);
  });

  it('turns heavy from 80 % and full at the maximum, never more than every segment', () => {
    expect(weightSegments(24000, 30000).level).toBe('heavy');
    expect(weightSegments(30000, 30000)).toEqual({ lit: 20, level: 'full' });
    expect(weightSegments(45000, 30000)).toEqual({ lit: 20, level: 'full' });
  });

  it('stays dark without a maximum weight', () => {
    expect(weightSegments(500, undefined)).toEqual({ lit: 0, level: 'ok' });
    expect(weightSegments(500, 0)).toEqual({ lit: 0, level: 'ok' });
    expect(weightSegments(Number.NaN, 30000)).toEqual({ lit: 0, level: 'ok' });
  });

  it('writes kilograms with one decimal', () => {
    expect(kilograms(18400)).toBe('18,4');
    expect(kilograms(30000, 'en')).toBe('30.0');
  });
});

describe('item card selection (#927)', () => {
  const items = [{ slot: 1, name: 'water' }, { slot: 2 }];

  it('shows the item of the selected slot', () => {
    expect(selectedItem(items, 1)).toEqual({ slot: 1, name: 'water' });
  });

  it('ends when the slot is empty or nothing is selected', () => {
    expect(selectedItem(items, 2)).toBeNull();
    expect(selectedItem(items, 9)).toBeNull();
    expect(selectedItem(items, null)).toBeNull();
  });
});

describe('preview place (#928)', () => {
  it('is the middle by default', () => {
    expect(previewX(undefined)).toBe(0.5);
    expect(previewX('')).toBe(0.5);
    expect(previewX('left')).toBe(0.5);
  });

  it('reads a fraction of the screen width, with a comma too', () => {
    expect(previewX('0.62')).toBe(0.62);
    expect(previewX('0,55')).toBe(0.55);
    expect(previewX(0.4)).toBe(0.4);
  });

  it('keeps the three panels on screen', () => {
    expect(previewX('0.9')).toBe(0.7);
    expect(previewX(0.1)).toBe(0.3);
  });
});

// Seen in game at 1920×1080 (2026-12-02): the ped stood from 26 % to 77 % of the screen height, the worn panel ended
// at 73 % and the item card (« Survolez un objet… », UTILISER, DONNER) sat over its legs and feet.
describe('middle column around the ped (#928)', () => {
  const layout = middleLayout();

  it('keeps the whole ped, head to feet, inside the worn slots and their see-through middle', () => {
    expect(layout.bodyTop).toBeLessThan(PED_BAND.top);
    expect(layout.bodyBottom).toBeGreaterThan(PED_BAND.bottom);
  });

  it('spans at least 24 % to 80 % of the screen height with the worn panel', () => {
    expect(layout.panelTop).toBeLessThanOrEqual(0.24);
    expect(layout.panelBottom).toBeGreaterThanOrEqual(0.8);
  });

  it('puts the item card under the ped, not over its legs', () => {
    expect(layout.controlTop).toBeGreaterThan(PED_BAND.bottom);
    expect(layout.controlTop).toBeGreaterThanOrEqual(layout.panelBottom);
  });

  it('leaves room on screen for the item card (two lines of description: about 9 % of the height)', () => {
    expect(layout.panelTop).toBeGreaterThan(0.05);
    expect(layout.controlTop + 0.09).toBeLessThanOrEqual(0.97);
  });

  it('stacks header, body, footer and gap in order', () => {
    expect(layout.bodyTop - layout.panelTop).toBeCloseTo(WORN_HEADER);
    expect(layout.panelBottom - layout.bodyBottom).toBeCloseTo(WORN_FOOTER);
    expect(layout.controlTop - layout.panelBottom).toBeCloseTo(CONTROL_GAP);
  });

  it('matches the sizes of index.scss (padding, header, gap)', () => {
    const scss = readFileSync(join(__dirname, '..', 'src', 'index.scss'), 'utf8');
    const vh = (name: string) => {
      const match = scss.match(new RegExp(`\\$${name}:\\s*([\\d.]+)vh;`));
      expect(match, `$${name} in index.scss`).not.toBeNull();
      return Number(match?.[1]) / 100;
    };
    expect(vh('wornPadTop') + vh('wornHeader') + vh('wornHeaderGap')).toBeCloseTo(WORN_HEADER);
    expect(vh('wornPadBottom')).toBeCloseTo(WORN_FOOTER);
    expect(scss).toMatch(/\.inventory-column \{[^}]*gap: 1\.4vh;/);
  });

  it('follows a band measured elsewhere', () => {
    const moved = middleLayout({ top: 0.3, bottom: 0.7 });
    expect(moved.bodyTop).toBeLessThan(0.3);
    expect(moved.bodyBottom).toBeGreaterThan(0.7);
  });
});
