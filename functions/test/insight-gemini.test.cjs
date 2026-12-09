const {test} = require('node:test');
const assert = require('node:assert/strict');
const {generateWeeklyText} = require('../lib/insights/gemini');

async function withResponse(response, action) {
  const originalFetch = global.fetch;
  const oldKey = process.env.GEMINI_API_KEY;
  const oldModel = process.env.GEMINI_MODEL;
  process.env.GEMINI_API_KEY = 'fixture-key';
  process.env.GEMINI_MODEL = 'fixture-model';
  const requests = [];
  global.fetch = async (url, options) => {requests.push({url, options}); return response;};
  try { return await action(requests); }
  finally {
    global.fetch = originalFetch;
    if (oldKey === undefined) delete process.env.GEMINI_API_KEY; else process.env.GEMINI_API_KEY = oldKey;
    if (oldModel === undefined) delete process.env.GEMINI_MODEL; else process.env.GEMINI_MODEL = oldModel;
  }
}

test('Gemini failures expose useful configuration, busy and unavailable codes without provider secrets', async () => {
  for (const [status, code] of [[401, 'failed-precondition'], [403, 'failed-precondition'],
    [404, 'failed-precondition'], [429, 'resource-exhausted'], [503, 'unavailable']]) {
    await withResponse({ok: false, status}, async () => {
      await assert.rejects(generateWeeklyText({completedOrders: 1}, 'en'), {code});
    });
  }
});

test('Gemini gets only supplied kitchen metrics and structured response constraints', async () => {
  const response = {ok: true, json: async () => ({candidates: [{content: {parts: [{text: '{"text":"A short useful report."}'}]}}]})};
  await withResponse(response, async requests => {
    assert.equal(await generateWeeklyText({completedOrders: 2, bestSellingDish: 'Mahshi'}, 'ar'), 'A short useful report.');
    const body = JSON.parse(requests[0].options.body);
    assert.equal(body.generationConfig.responseMimeType, 'application/json');
    assert.match(body.contents[0].parts[0].text, /Arabic/);
    assert.match(body.contents[0].parts[0].text, /Mahshi/);
    assert.equal(body.contents[0].parts.length, 1);
  });
});

test('malformed or empty model reports never become a saved success', async () => {
  for (const text of ['{"text":""}', '{"text":23}', '{"text":"' + 'x'.repeat(1501) + '"}', 'not JSON']) {
    await withResponse({ok: true, json: async () => ({candidates: [{content: {parts: [{text}]}}]})}, async () => {
      await assert.rejects(generateWeeklyText({}, 'en'));
    });
  }
});
