'use strict';
const config = require('../config');
const { DomainError } = require('../domain/errors');

function send(res, status, body) {
  if (body === undefined) {
    res.writeHead(status);
    return res.end();
  }
  res.writeHead(status, { 'content-type': 'application/json; charset=utf-8' });
  return res.end(JSON.stringify(body));
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.setEncoding('utf8');
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > config.maxBodyBytes) {
        reject(new DomainError('PAYLOAD_TOO_LARGE', 'request body too large', 413));
        req.destroy();
      }
    });
    req.on('end', () => {
      if (!raw) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new DomainError('INVALID_JSON', 'request body is not valid JSON', 400));
      }
    });
    req.on('error', reject);
  });
}

module.exports = { send, readJson };
