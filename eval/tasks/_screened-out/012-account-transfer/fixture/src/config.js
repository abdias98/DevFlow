'use strict';

module.exports = {
  port: Number(process.env.PORT) || 3000,
  maxBodyBytes: 64 * 1024,
  auditLimit: Number(process.env.AUDIT_LIMIT) || 200,
};
