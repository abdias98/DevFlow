'use strict';
const catalog = require('../catalog/products');
const shipping = require('../shipping/carrierClient');
const { send } = require('./respond');

function listProducts(req, res) {
  send(res, 200, catalog.list());
}

function getProduct(req, res, { sku }) {
  const p = catalog.find(sku);
  return p ? send(res, 200, p) : send(res, 404, { error: 'not found' });
}

async function shippingQuote(req, res, params, query) {
  const postcode = query.get('postcode');
  if (!postcode) return send(res, 400, { error: 'postcode is required' });
  send(res, 200, { postcode, priceCents: await shipping.quote(postcode) });
}

module.exports = { listProducts, getProduct, shippingQuote };
