'use strict';

const { GoogleGenAI } = require('@google/genai');

/**
 * Text-only Gemini client, the same setup as Ibrahim's
 * functions/accounts/src/gemini.js (his always sends an image, so it is
 * copied here rather than shared):
 *  - GEMINI_API_KEY set -> Gemini Developer API (Google AI Studio key).
 *  - otherwise          -> Gemini on Vertex AI with the function's own
 *    service account (no key to store).
 */
function createGemini({ apiKey, project, location, model }) {
  const ai = apiKey ? new GoogleGenAI({ apiKey }) : new GoogleGenAI({ vertexai: true, project, location });
  return {
    backend: apiKey ? 'developer-api' : 'vertex',
    async generate({ prompt, schema }) {
      const res = await ai.models.generateContent({
        model,
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        config: {
          responseMimeType: 'application/json',
          responseSchema: schema,
          temperature: 0.2,
          maxOutputTokens: 1024,
        },
      });
      return res.text;
    },
  };
}

module.exports = { createGemini };
