import { describe, expect, it } from 'vitest';
import { destroyCount } from '../src/helpers/destroy';

describe('destroyCount', () => {
  it('is the amount typed, the whole stack by default', () => {
    expect(destroyCount(5, 2)).toBe(2);
    expect(destroyCount(5, 0)).toBe(5);
    expect(destroyCount(5, 12)).toBe(5);
  });
});
