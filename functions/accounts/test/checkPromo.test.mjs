import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const { checkPromo } = createRequire(import.meta.url)('../src/checkPromo');

const dbWith = (docs) => ({ doc: (path) => ({ get: async () => {
  const d = docs[path.split('/')[1]];
  return { exists: d !== undefined, data: () => d };
} }) });
const good = { active: true, percent: 25, usedCount: 3, maxUses: 10 };

test('a valid code returns its percent, uppercase and trimmed', async () => {
  assert.deepEqual(await checkPromo(dbWith({ '25OFF': good }), ' 25off '), { valid: true, code: '25OFF', percent: 25 });
});
test('unknown, inactive, used up and malformed codes are all just "not valid"', async () => {
  const db = dbWith({
    OFF: { ...good, active: false },
    FULL: { ...good, usedCount: 10 },
    BAD: { ...good, percent: 0 },
    HUGE: { ...good, percent: 101 },
    NAN: { ...good, percent: 'x' },
  });
  for (const c of ['NOPE', 'OFF', 'FULL', 'BAD', 'HUGE', 'NAN', '', '  ', 'a b', 'x'.repeat(41), '../x', null, undefined, 42]) {
    assert.deepEqual(await checkPromo(db, c), { valid: false }, String(c));
  }
});
test('it never leaks usage numbers', async () => {
  const r = await checkPromo(dbWith({ '25OFF': good }), '25OFF');
  assert.deepEqual(Object.keys(r).sort(), ['code', 'percent', 'valid']);
});
