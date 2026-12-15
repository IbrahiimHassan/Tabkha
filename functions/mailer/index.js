'use strict';

const admin = require('firebase-admin');
const nodemailer = require('nodemailer');
const { setGlobalOptions } = require('firebase-functions/v2');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineString, defineSecret } = require('firebase-functions/params');

const { sendReset, firestoreRate } = require('./src/sendReset');

admin.initializeApp();
setGlobalOptions({ region: 'europe-west1', maxInstances: 3 });

// The Gmail account that sends the emails, and its App password (a 16-character
// code from Google Account > Security > App passwords, NOT the account password):
//   firebase functions:secrets:set GMAIL_APP_PASSWORD
const gmailUser = defineString('GMAIL_USER', { default: 'tabkha.support@gmail.com' });
const gmailPassword = defineSecret('GMAIL_APP_PASSWORD');

// "Forgot password": checks the account exists, then emails a link to the
// Tabkha reset page. Open to signed-out users, so it is rate limited per
// email address and per IP.
exports.sendPasswordResetEmail = onCall({ secrets: [gmailPassword] }, async (request) => {
  const transport = nodemailer.createTransport({
    host: 'smtp.gmail.com',
    port: 465,
    secure: true,
    auth: { user: gmailUser.value(), pass: gmailPassword.value() },
  });
  try {
    return await sendReset({
      auth: admin.auth(),
      transport,
      rate: firestoreRate(admin.firestore()),
      from: `"Tabkha" <${gmailUser.value()}>`,
      email: request.data && request.data.email,
      lang: request.data && request.data.lang,
      ip: request.rawRequest && request.rawRequest.ip,
    });
  } catch (e) {
    if (e instanceof HttpsError) throw e;
    console.error('sendPasswordResetEmail failed', e && e.code, e && e.message);
    throw new HttpsError('unavailable', 'Could not send the email. Try again later.');
  }
});
