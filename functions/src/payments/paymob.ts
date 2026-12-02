import {GatewayConfig, GatewayResult} from '../checkout/service';
import {Data, object, PricedCheckout} from '../checkout/domain';

export async function createIntention(config: GatewayConfig, checkout: PricedCheckout,
  reference: string, customer: Data): Promise<GatewayResult> {
  if (typeof customer.phone !== 'string' || !customer.phone.trim() ||
      typeof customer.email !== 'string' || !customer.email.includes('@')) {
    throw new Error('A customer email and phone are required for payment');
  }
  const names = String(customer.name ?? 'Tabkha Customer').trim().split(/\s+/);
  const response = await fetch('https://accept.paymob.com/v1/intention/', {
    method: 'POST',
    headers: {Authorization: `Token ${config.secretKey}`, 'Content-Type': 'application/json'},
    signal: AbortSignal.timeout(15000),
    body: JSON.stringify({amount: checkout.totalCents, currency: 'EGP',
      payment_methods: [config.integrationId], special_reference: reference,
      notification_url: config.webhookUrl, expiration: 600,
      items: [{name: `Tabkha · ${checkout.kitchenName}`, amount: checkout.totalCents, quantity: 1}],
      billing_data: {first_name: names[0], last_name: names.slice(1).join(' ') || names[0],
        email: customer.email, phone_number: customer.phone, country: 'EG', city: 'Cairo',
        street: checkout.input.address?.street ?? 'Kitchen pickup',
        building: 'NA', floor: 'NA', apartment: 'NA', state: 'NA', postal_code: 'NA', shipping_method: 'NA'},
    }),
  });
  if (!response.ok) throw new Error(`Paymob returned HTTP ${response.status}`);
  const data = object(await response.json());
  if (typeof data.client_secret !== 'string' || typeof data.id !== 'string' ||
      !Number.isSafeInteger(data.intention_order_id) || !Array.isArray(data.payment_methods) ||
      data.payment_methods.length === 0 || data.payment_methods.some((method) => object(method).live !== false)) {
    throw new Error('Paymob did not return a valid sandbox intention');
  }
  return {clientSecret: data.client_secret, intentionId: data.id, orderId: data.intention_order_id as number};
}
