const {test} = require('node:test');
const assert = require('node:assert/strict');
const {createHmac} = require('node:crypto');
const {transactionMessage, verifyTransactionHmac} = require('../lib/payments/hmac');

const sample = {amount_cents: 100, created_at: '2020-03-25T18:39:44.719228', currency: 'EGP',
  error_occured: false, has_parent_transaction: false, id: 2556706, integration_id: 6741,
  is_3d_secure: true, is_auth: false, is_capture: false, is_refunded: false,
  is_standalone_payment: true, is_voided: false, order: {id: 4778239}, owner: 4705,
  pending: false, source_data: {pan: '2346', sub_type: 'MasterCard', type: 'card'}, success: true};

test('HMAC uses the documented Paymob field order and lowercase boolean values', () => {
  const expected = '1002020-03-25T18:39:44.719228EGPfalsefalse25567066741truefalsefalsefalsetruefalse47782394705false2346MasterCardcardtrue';
  assert.equal(transactionMessage(sample), expected);
  const signature = createHmac('sha512', 'test-hmac-key').update(expected).digest('hex');
  assert.equal(verifyTransactionHmac(sample, signature, 'test-hmac-key'), true);
  assert.equal(verifyTransactionHmac({...sample, amount_cents: 1}, signature, 'test-hmac-key'), false);
  assert.equal(verifyTransactionHmac(sample, signature, 'wrong-key'), false);
});

test('missing, malformed or truncated signatures and missing transaction fields fail closed', () => {
  for (const signature of [undefined, '', 'abcd', ['abcd'], 'g'.repeat(128)]) {
    assert.equal(verifyTransactionHmac(sample, signature, 'test-hmac-key'), false);
  }
  assert.equal(verifyTransactionHmac({...sample, source_data: {}}, 'a'.repeat(128), 'test-hmac-key'), false);
});
