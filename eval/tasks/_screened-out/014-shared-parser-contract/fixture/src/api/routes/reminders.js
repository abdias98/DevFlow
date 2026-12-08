'use strict';
const { parseDuration, newId, readJson, sendJson, time } = require('../../shared');
const { reminders } = require('../../store');

const MAX_TEXT = 280;

function validate(body) {
  if (typeof body.text !== 'string' || body.text.trim() === '') return { error: 'text is required' };
  if (body.text.length > MAX_TEXT) return { error: `text is longer than ${MAX_TEXT} characters` };
  const delayMs = parseDuration(body.in);
  if (delayMs === null) return { error: 'invalid duration' };
  return { text: body.text.trim(), delayMs };
}

async function create(req, res) {
  let body;
  try { body = await readJson(req); } catch { return sendJson(res, 400, { error: 'invalid JSON' }); }
  const input = validate(body);
  if (input.error) return sendJson(res, 400, { error: input.error });
  const createdAt = time.now();
  const reminder = reminders.put({
    id: newId('rem'),
    text: input.text,
    createdAt: time.toIso(createdAt),
    dueAt: time.toIso(createdAt + input.delayMs),
  });
  return sendJson(res, 201, reminder);
}

function list(req, res) {
  const all = reminders.list().sort((a, b) => a.dueAt.localeCompare(b.dueAt));
  return sendJson(res, 200, all);
}

function remove(req, res, { id }) {
  return reminders.remove(id) ? sendJson(res, 204) : sendJson(res, 404, { error: 'not found' });
}

module.exports = {
  match(method, path) {
    if (path === '/reminders') return method === 'GET' || method === 'POST' ? {} : null;
    const m = /^\/reminders\/([\w-]+)$/.exec(path);
    return m && method === 'DELETE' ? { id: m[1] } : null;
  },
  async handle(req, res, params) {
    if (req.method === 'POST') return create(req, res);
    if (req.method === 'GET') return list(req, res);
    return remove(req, res, params);
  },
};
