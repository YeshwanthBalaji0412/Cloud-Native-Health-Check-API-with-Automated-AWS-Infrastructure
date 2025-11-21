const { insertHealthCheck } = require('../services/healthzService.js');
const { setNoCacheHeaders, sendResponse } = require('../utils/responseUtils.js');
const logger = require('../utils/logger');
const statsd = require('../utils/statsd');

async function healthCheck(req, res) {
  const startTime = Date.now();
  logger.info(`Received ${req.method} request to /healthz`);

  if (Object.keys(req.body).length > 0 || Object.keys(req.query).length > 0) {
    logger.info('Request rejected due to body or query parameters');
    setNoCacheHeaders(res);
    sendResponse(res, 400);
    statsd.increment('api.healthz.count');
    statsd.timing('api.healthz.duration', Date.now() - startTime);
    return;
  }

  const result = await insertHealthCheck();
  setNoCacheHeaders(res);

  if (result.success) {
    logger.info('Health check successful, record inserted');
    sendResponse(res, 200);
  } else {
    logger.error('Health check failed, database insert unsuccessful');
    sendResponse(res, 503);
  }

  statsd.increment('api.healthz.count');
  statsd.timing('api.healthz.duration', Date.now() - startTime);
}

function methodNotAllowed(req, res) {
  const startTime = Date.now();
  logger.info(`Received unsupported ${req.method} request to /healthz`);
  setNoCacheHeaders(res);
  sendResponse(res, 405);
  statsd.increment('api.healthz.count');
  statsd.timing('api.healthz.duration', Date.now() - startTime);
}

module.exports = { healthCheck, methodNotAllowed };