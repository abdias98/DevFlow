'use strict';
const { send } = require('./respond');

const started = Date.now();

function health(req, res) {
  send(res, 200, { status: 'ok', uptimeS: Math.round((Date.now() - started) / 1000) });
}

module.exports = { health };
