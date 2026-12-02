import {createHmac, timingSafeEqual} from 'node:crypto';

const fields = ['amount_cents', 'created_at', 'currency', 'error_occured', 'has_parent_transaction',
  'id', 'integration_id', 'is_3d_secure', 'is_auth', 'is_capture', 'is_refunded',
  'is_standalone_payment', 'is_voided', 'order.id', 'owner', 'pending',
  'source_data.pan', 'source_data.sub_type', 'source_data.type', 'success'] as const;

export function transactionMessage(obj: Record<string, unknown>): string {
  return fields.map((path) => {
    let value: unknown = obj;
    for (const part of path.split('.')) {
      value = value && typeof value === 'object' ? (value as Record<string, unknown>)[part] : undefined;
    }
    if (!['string', 'number', 'boolean'].includes(typeof value)) {
      throw new Error(`Missing transaction field: ${path}`);
    }
    return String(value);
  }).join('');
}

export function verifyTransactionHmac(obj: Record<string, unknown>, received: unknown, secret: string): boolean {
  if (typeof received !== 'string' || !/^[a-fA-F0-9]{128}$/.test(received) || !secret) return false;
  try {
    const expected = createHmac('sha512', secret).update(transactionMessage(obj)).digest();
    return timingSafeEqual(expected, Buffer.from(received, 'hex'));
  } catch { return false; }
}
