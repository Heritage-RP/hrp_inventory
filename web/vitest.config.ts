import { defineConfig } from 'vitest/config';

// The rules of the fork's page (src/helpers), pure TypeScript: no React plugin, no DOM.
export default defineConfig({
  test: {
    include: ['tests/**/*.test.ts'],
    environment: 'node',
  },
});
