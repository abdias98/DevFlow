'use strict';
const http = require('node:http');
const store = require('./store');
const { isAdmin } = require('./auth');
const crm = require('./crm');

function send(res, status, body) {
  res.writeHead(status, body === undefined ? {} : { 'content-type': 'application/json' });
  res.end(body === undefined ? undefined : JSON.stringify(body));
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (c) => { raw += c; });
    req.on('end', () => { try { resolve(raw ? JSON.parse(raw) : {}); } catch (e) { reject(e); } });
  });
}

async function handler(req, res) {
  const m = req.url.match(/^\/customers(?:\/(\d+))?$/);
  if (!m) return send(res, 404, { error: 'not found' });
  const id = m[1] ? Number(m[1]) : null;

  if (req.method === 'GET' && id === null) return send(res, 200, store.list());
  if (req.method === 'GET') {
    const c = store.get(id);
    return c ? send(res, 200, c) : send(res, 404, { error: 'not found' });
  }
  if (req.method === 'POST' && id === null) {
    if (!isAdmin(req)) return send(res, 401, { error: 'admin token required' });
    let body;
    try { body = await readJson(req); } catch { return send(res, 400, { error: 'invalid JSON' }); }
    if (!body.name || !body.email) return send(res, 422, { error: 'name and email are required' });
    return send(res, 201, store.create(body));
  }
  if (req.method === 'DELETE' && id !== null) {
    if (!isAdmin(req)) return send(res, 401, { error: 'admin token required' });
    if (!store.remove(id)) return send(res, 404, { error: 'not found' });
    await crm.syncDeletion(id, process.env.CRM_API_KEY);
    return send(res, 204);
  }
  return send(res, 405, { error: 'method not allowed' });
}

if (require.main === module) {
  http.createServer(handler).listen(Number(process.env.PORT) || 3000);
}

module.exports = { handler };
