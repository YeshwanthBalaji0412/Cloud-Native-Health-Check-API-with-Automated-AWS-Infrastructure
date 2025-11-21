const { HealthCheck } = require('../models/healthz.js');
const logger = require('../utils/logger');
const statsd = require('../utils/statsd');

async function insertHealthCheck() {
  const dbStartTime = Date.now();
  try {
    await HealthCheck.create({ datetime: new Date() });
    statsd.timing('db.query.healthz.insert.duration', Date.now() - dbStartTime);
    logger.info('Health check record inserted into database');
    return { success: true };
  } catch (error) {
    statsd.timing('db.query.healthz.insert.duration', Date.now() - dbStartTime);
    logger.error('Failed to insert health check record', { stack: error.stack });
    return { success: false };
  }
}

module.exports = { insertHealthCheck };