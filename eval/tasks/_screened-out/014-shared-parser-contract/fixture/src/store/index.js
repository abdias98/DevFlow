'use strict';
const { createCollection } = require('./memory');

const reminders = createCollection();
const subscriptions = createCollection();

module.exports = { reminders, subscriptions };
