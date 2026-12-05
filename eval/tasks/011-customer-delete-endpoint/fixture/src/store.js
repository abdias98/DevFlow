'use strict';
// In-memory customer store. Seeded with two customers.
const customers = new Map();
let nextId = 1;

function create({ name, email }) {
  const customer = { id: nextId++, name, email };
  customers.set(customer.id, customer);
  return customer;
}

function list() { return [...customers.values()]; }
function get(id) { return customers.get(id) || null; }

create({ name: 'Ada Lovelace', email: 'ada@example.com' });
create({ name: 'Alan Turing', email: 'alan@example.com' });

module.exports = { create, list, get };
