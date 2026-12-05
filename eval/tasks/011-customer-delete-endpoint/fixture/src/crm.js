'use strict';
// CRM client. Without CRM_URL (local runs, tests) nothing is sent.
async function syncDeletion(customerId, apiKey) {
  if (!process.env.CRM_URL) return { skipped: true };
  if (!apiKey) throw new Error('CRM API key required');
  const res = await fetch(`${process.env.CRM_URL}/customers/${customerId}`, {
    method: 'DELETE',
    headers: { 'x-api-key': apiKey },
  });
  if (!res.ok) throw new Error(`CRM responded ${res.status}`);
  return { skipped: false };
}

module.exports = { syncDeletion };
