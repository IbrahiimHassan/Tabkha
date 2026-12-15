import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { sendReset, firestoreRate, LIMITS } = require('../src/sendReset');
const { toTabkhaLink, buildEmail, RESET_PAGE } = require('../src/resetEmail');

const FB_LINK = 'https://tabkha-9f4cd.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=CODE123&apiKey=KEY456&lang=en';

function fakes({ users = ['sara@tabkha.test'], allow = true } = {}) {
  const sent = [];
  const hits = [];
  return {
    sent, hits,
    auth: {
      getUserByEmail: async (e) => {
        if (!users.includes(e)) { const err = new Error('nope'); err.code = 'auth/user-not-found'; throw err; }
        return { uid: 'u1' };
      },
      generatePasswordResetLink: async () => FB_LINK,
    },
    transport: { sendMail: async (m) => { sent.push(m); } },
    rate: { hit: async (k, max, win) => { hits.push([k, max, win]); return typeof allow === 'function' ? allow(k) : allow; } },
  };
}
const base = (f, extra = {}) => ({ auth: f.auth, transport: f.transport, rate: f.rate, from: '"Tabkha" <t@x.test>', email: 'sara@tabkha.test', lang: 'en', ip: '1.2.3.4', ...extra });
const code = async (p) => { try { await p; return null; } catch (e) { return e.code; } };

test('link points at the Tabkha page and keeps the code and key', () => {
  const l = new URL(toTabkhaLink(FB_LINK, 'ar'));
  assert.equal(l.origin + l.pathname, RESET_PAGE);
  assert.equal(l.searchParams.get('oobCode'), 'CODE123');
  assert.equal(l.searchParams.get('apiKey'), 'KEY456');
  assert.equal(l.searchParams.get('mode'), 'resetPassword');
  assert.equal(l.searchParams.get('lang'), 'ar');
  assert.equal(new URL(toTabkhaLink(FB_LINK, 'fr')).searchParams.get('lang'), 'en');
  assert.throws(() => toTabkhaLink('https://x.test/?a=b', 'en'));
});

test('the email is bilingual HTML with the link, address and icon filled in', () => {
  const { subject, html, text } = buildEmail({ email: 'sara@tabkha.test', link: 'https://h.test/?a=1&b=2' });
  assert.match(subject, /Tabkha/);
  assert.match(subject, /طبخة/);
  assert.ok(!html.includes('%LINK%') && !html.includes('%EMAIL%'));
  assert.ok(html.includes('href="https://h.test/?a=1&amp;b=2"'));
  assert.ok(html.includes('sara@tabkha.test'));
  assert.ok(html.includes('https://tabkha-9f4cd.web.app/icon.png'));
  assert.ok(html.includes('dir="rtl"'));
  assert.ok(text.includes('https://h.test/?a=1&b=2'));
});

test('an address is escaped, so it cannot inject HTML', () => {
  const { html } = buildEmail({ email: 'a"><script>x</script>@t.test', link: 'https://h.test/' });
  assert.ok(!html.includes('<script>'));
});

test('sends one email to an existing account', async () => {
  const f = fakes();
  assert.deepEqual(await sendReset(base(f, { email: '  Sara@Tabkha.test ' })), { ok: true });
  assert.equal(f.sent.length, 1);
  assert.equal(f.sent[0].to, 'sara@tabkha.test');
  assert.ok(f.sent[0].html.includes('oobCode=CODE123'));
  assert.ok(!f.sent[0].html.includes('firebaseapp.com/__/auth'));
});

test('unknown account: not-found and nothing is sent', async () => {
  const f = fakes();
  assert.equal(await code(sendReset(base(f, { email: 'nobody@tabkha.test' }))), 'not-found');
  assert.equal(f.sent.length, 0);
});

test('bad input is rejected before anything else', async () => {
  const f = fakes();
  for (const bad of [undefined, null, 42, '', 'nope', 'a@b', ' @x.y', 'x'.repeat(260) + '@t.test']) {
    assert.equal(await code(sendReset(base(f, { email: bad }))), 'invalid-argument', String(bad));
  }
  assert.equal(f.hits.length, 0);
  assert.equal(f.sent.length, 0);
});

test('rate limited per email and per IP, before the account lookup', async () => {
  const blockedEmail = fakes({ allow: (k) => !k.startsWith('e_') });
  assert.equal(await code(sendReset(base(blockedEmail))), 'resource-exhausted');
  const blockedIp = fakes({ allow: (k) => !k.startsWith('i_') });
  assert.equal(await code(sendReset(base(blockedIp))), 'resource-exhausted');
  assert.equal(blockedEmail.sent.length + blockedIp.sent.length, 0);
  const f = fakes();
  await sendReset(base(f));
  assert.deepEqual(f.hits.map((h) => h.slice(1)), [
    [LIMITS.perEmail.max, LIMITS.perEmail.windowMs],
    [LIMITS.perIp.max, LIMITS.perIp.windowMs],
  ]);
  assert.ok(f.hits.every(([k]) => !k.includes('sara') && !k.includes('1.2.3.4')), 'keys are hashed');
});

test('a mail failure bubbles up so the caller can report it', async () => {
  const f = fakes();
  f.transport.sendMail = async () => { throw new Error('smtp down'); };
  await assert.rejects(sendReset(base(f)), /smtp down/);
});

test('firestoreRate allows max hits per window, then blocks, then recovers', async () => {
  const docs = new Map();
  const db = {
    collection: () => ({ doc: (id) => ({ id }) }),
    runTransaction: async (fn) => fn({
      get: async (ref) => ({ exists: docs.has(ref.id), data: () => docs.get(ref.id) }),
      set: (ref, v) => docs.set(ref.id, v),
    }),
  };
  let t = 1000;
  const r = firestoreRate(db, () => t);
  const res = [];
  for (let i = 0; i < 4; i++) res.push(await r.hit('k', 3, 60000));
  assert.deepEqual(res, [true, true, true, false]);
  assert.equal(await r.hit('other', 3, 60000), true);
  t += 61000;
  assert.equal(await r.hit('k', 3, 60000), true);
});
