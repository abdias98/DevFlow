'use strict';
const { products } = require('../store/memoryStore');

function list() {
  return products.all().map(({ id, name, priceCents, stock }) => ({ sku: id, name, priceCents, inStock: stock > 0 }));
}

function find(sku) {
  const p = products.get(sku);
  return p && { sku: p.id, name: p.name, priceCents: p.priceCents, stock: p.stock };
}

module.exports = { list, find };
