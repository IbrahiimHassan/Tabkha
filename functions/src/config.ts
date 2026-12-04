import {defineSecret} from 'firebase-functions/params';

export const REGION = 'europe-west1';
export const PAYMOB_ENABLED = process.env.PAYMOB_ENABLED === 'true';
export const paymobSecret = PAYMOB_ENABLED ? defineSecret('PAYMOB_SECRET_KEY') : undefined;
export const paymobHmacSecret = PAYMOB_ENABLED ? defineSecret('PAYMOB_HMAC_SECRET') : undefined;

export function paymobConfig() {
  const publicKey = process.env.PAYMOB_PUBLIC_KEY ?? '';
  const integrationId = Number(process.env.PAYMOB_CARD_INTEGRATION_ID);
  const secretKey = paymobSecret?.value() ?? '';
  if (!PAYMOB_ENABLED || !/^(egy_)?pk_test_/.test(publicKey) ||
      !/^(egy_)?sk_test_/.test(secretKey) || !Number.isSafeInteger(integrationId) || integrationId < 1) {
    throw new Error('Paymob test credentials are not configured');
  }
  const projectId = process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT;
  if (!projectId) throw new Error('Firebase project is not configured');
  return {publicKey, secretKey, integrationId,
    webhookUrl: `https://${REGION}-${projectId}.cloudfunctions.net/paymobWebhook`};
}
