'use strict';

const fs = require('fs');
const path = require('path');

// The hosted page that finishes the reset (firebase.json "hosting", hosting/reset).
const RESET_PAGE = 'https://tabkha-9f4cd.web.app/reset/';

const SUBJECT = 'Reset your Tabkha password | إعادة تعيين كلمة المرور في طبخة';

const TEMPLATE = fs.readFileSync(path.join(__dirname, 'template.html'), 'utf8');

function escapeHtml(s) {
  return String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/**
 * Firebase's own link points at its default page. Keep its code and key, but
 * send people to our page instead.
 */
function toTabkhaLink(firebaseLink, lang) {
  const u = new URL(firebaseLink);
  const oobCode = u.searchParams.get('oobCode');
  const apiKey = u.searchParams.get('apiKey');
  if (!oobCode || !apiKey) throw new Error('Unexpected reset link format');
  const out = new URL(RESET_PAGE);
  out.searchParams.set('mode', 'resetPassword');
  out.searchParams.set('oobCode', oobCode);
  out.searchParams.set('apiKey', apiKey);
  out.searchParams.set('lang', lang === 'ar' ? 'ar' : 'en');
  return out.toString();
}

function buildEmail({ email, link }) {
  const html = TEMPLATE.replace(/%LINK%/g, escapeHtml(link)).replace(/%EMAIL%/g, escapeHtml(email));
  const text = [
    'Hello,',
    '',
    `We received a request to reset the password for your Tabkha account ${email}.`,
    'Open this link to choose a new one (valid for 1 hour, one use):',
    link,
    '',
    "If you didn't ask for this, you can ignore this email.",
    '',
    '---',
    'مرحباً،',
    `وصلنا طلب لإعادة تعيين كلمة المرور لحسابك في طبخة ${email}.`,
    'افتح هذا الرابط لاختيار كلمة مرور جديدة (صالح لمدة ساعة، ويُستخدم مرة واحدة):',
    link,
    '',
    'إذا لم تطلب هذا، تجاهل هذه الرسالة.',
  ].join('\n');
  return { subject: SUBJECT, html, text };
}

module.exports = { RESET_PAGE, SUBJECT, buildEmail, toTabkhaLink, escapeHtml };
