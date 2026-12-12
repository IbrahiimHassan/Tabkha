'use strict';

/**
 * IB-10 "Snap & Speak": turns a dish photo + Arabic voice note (or typed
 * text) into a draft listing. The model call is injected (`gemini.generate`)
 * so everything here is testable without the network.
 */

const ALLERGENS = ['gluten', 'dairy', 'nuts', 'peanuts', 'eggs', 'fish', 'shellfish', 'soy', 'sesame'];
const MAX_IMAGE_BYTES = 4 * 1024 * 1024;
const MAX_AUDIO_BYTES = 4 * 1024 * 1024;
const MAX_TEXT_CHARS = 1000;

class ListingError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code; // maps 1:1 to an HttpsError code
  }
}

/** JSON schema handed to Gemini (structured output). */
const DRAFT_SCHEMA = {
  type: 'OBJECT',
  properties: {
    titleEn: { type: 'STRING' },
    titleAr: { type: 'STRING' },
    descEn: { type: 'STRING' },
    descAr: { type: 'STRING' },
    price: { type: 'NUMBER' },
    servings: { type: 'INTEGER' },
    tags: { type: 'ARRAY', items: { type: 'STRING' } },
    allergens: { type: 'ARRAY', items: { type: 'STRING' } },
  },
  required: ['titleEn', 'titleAr', 'descEn', 'descAr', 'price', 'servings'],
};

const str = (v, max) => (typeof v === 'string' ? v.trim().slice(0, max) : '');

/**
 * Checks and cleans what the model (or the device, on publish) returned.
 * Throws ListingError('internal') when it is unusable, so a bad answer never
 * reaches the cook.
 */
function validateDraft(raw) {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
    throw new ListingError('internal', 'The model did not return an object.');
  }
  const draft = {
    titleEn: str(raw.titleEn, 80),
    titleAr: str(raw.titleAr, 80),
    descEn: str(raw.descEn, 500),
    descAr: str(raw.descAr, 500),
    price: Number(raw.price),
    servings: Number(raw.servings),
    tags: [],
    allergens: [],
  };
  if (!draft.titleEn && !draft.titleAr) {
    throw new ListingError('internal', 'The listing has no dish name.');
  }
  if (!Number.isFinite(draft.price) || draft.price <= 0 || draft.price > 100000) {
    throw new ListingError('internal', 'The listing has an invalid price.');
  }
  draft.price = Math.round(draft.price * 100) / 100;
  if (!Number.isFinite(draft.servings) || draft.servings < 1) draft.servings = 1;
  draft.servings = Math.min(50, Math.floor(draft.servings));

  const clean = (list) =>
    Array.isArray(list)
      ? [...new Set(list.filter((x) => typeof x === 'string').map((x) => x.trim().toLowerCase()).filter(Boolean))]
      : [];
  draft.tags = clean(raw.tags).map((t) => t.slice(0, 30)).slice(0, 8);
  draft.allergens = clean(raw.allergens).filter((a) => ALLERGENS.includes(a));
  return draft;
}

function buildPrompt({ text, labels }) {
  const lines = [
    'You help a home cook in Egypt list a dish on a food marketplace.',
    'You get a photo of the dish and, usually, a short voice note from the cook (often Egyptian Arabic) or typed text describing it.',
    'Write a draft listing. Return JSON only.',
    '- titleEn / titleAr: a short, appetising dish name in each language.',
    '- descEn / descAr: one or two sentences, based only on what you can see or what the cook said. Do not invent ingredients.',
    '- price: a fair price in Egyptian pounds (EGP) for the whole portion, unless the cook states a price; if she does, use hers.',
    '- servings: how many people it feeds, as the cook says, otherwise 1.',
    `- allergens: only from this list, only if clearly present: ${ALLERGENS.join(', ')}.`,
    '- tags: up to 5 short lowercase words such as traditional, vegetarian, vegan, dessert, spicy.',
  ];
  if (labels && labels.length) lines.push(`On-device image labels (hints, may be wrong): ${labels.join(', ')}.`);
  if (text) lines.push(`The cook typed: """${text}"""`);
  return lines.join('\n');
}

function decodeBase64(value, field, maxBytes) {
  if (typeof value !== 'string' || !value) {
    throw new ListingError('invalid-argument', `${field} is required.`);
  }
  const buf = Buffer.from(value, 'base64');
  if (buf.length === 0) throw new ListingError('invalid-argument', `${field} is empty.`);
  if (buf.length > maxBytes) throw new ListingError('invalid-argument', `${field} is too large.`);
  return buf;
}

/** Validates the callable input and returns normalized parts. */
function parseInput(data) {
  if (!data || typeof data !== 'object') throw new ListingError('invalid-argument', 'Missing request.');
  const image = decodeBase64(data.imageBase64, 'imageBase64', MAX_IMAGE_BYTES);
  const imageMime =
    typeof data.imageMime === 'string' && data.imageMime.startsWith('image/') ? data.imageMime : 'image/jpeg';

  let audio = null;
  let audioMime = null;
  if (data.audioBase64) {
    audio = decodeBase64(data.audioBase64, 'audioBase64', MAX_AUDIO_BYTES);
    audioMime =
      typeof data.audioMime === 'string' && data.audioMime.startsWith('audio/') ? data.audioMime : 'audio/mp4';
  }
  const text = typeof data.text === 'string' ? data.text.trim().slice(0, MAX_TEXT_CHARS) : '';
  if (!audio && !text) {
    throw new ListingError('invalid-argument', 'Add a voice note or a few typed words about the dish.');
  }
  const labels = Array.isArray(data.labels)
    ? data.labels.filter((l) => typeof l === 'string').map((l) => l.slice(0, 40)).slice(0, 10)
    : [];
  return { image, imageMime, audio, audioMime, text, labels };
}

module.exports = { ALLERGENS, DRAFT_SCHEMA, ListingError, validateDraft, buildPrompt, parseInput };
