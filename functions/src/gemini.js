'use strict';

const { GoogleGenAI } = require('@google/genai');

/**
 * Real model client. Two backends, chosen by what is configured:
 *  - GEMINI_API_KEY set  -> Gemini Developer API (Google AI Studio key; has a
 *    free tier with rate limits).
 *  - otherwise           -> Gemini on Vertex AI using the function's own
 *    service account (paid, no key to store).
 */
function createGemini({ apiKey, project, location, model }) {
  const ai = apiKey ? new GoogleGenAI({ apiKey }) : new GoogleGenAI({ vertexai: true, project, location });
  return {
    backend: apiKey ? 'developer-api' : 'vertex',
    async generate({ prompt, image, imageMime, audio, audioMime, schema }) {
      const parts = [{ text: prompt }, { inlineData: { mimeType: imageMime, data: image.toString('base64') } }];
      if (audio) parts.push({ inlineData: { mimeType: audioMime, data: audio.toString('base64') } });
      const res = await ai.models.generateContent({
        model,
        contents: [{ role: 'user', parts }],
        config: {
          responseMimeType: 'application/json',
          responseSchema: schema,
          temperature: 0.4,
          maxOutputTokens: 1024,
        },
      });
      return res.text;
    },
  };
}

module.exports = { createGemini };
