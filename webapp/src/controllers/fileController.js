const { uploadFile, getFile, deleteFile } = require('../services/fileService');
const { setNoCacheHeaders, sendResponse } = require('../utils/responseUtils');
const logger = require('../utils/logger');
const statsd = require('../utils/statsd');

async function uploadFileHandler(req, res) {
  const startTime = Date.now();
  logger.info(`Received ${req.method} request to /v1/file`);

  try {
    if (!req.file) {
      logger.info('No file provided in request');
      setNoCacheHeaders(res);
      statsd.increment('api.file.upload.count');
      statsd.timing('api.file.upload.duration', Date.now() - startTime);
      return res.status(400).json({ error: 'No file part' });
    }

    if (req.file.originalname === '') {
      logger.info('No file selected in request');
      setNoCacheHeaders(res);
      statsd.increment('api.file.upload.count');
      statsd.timing('api.file.upload.duration', Date.now() - startTime);
      return res.status(400).json({ error: 'No selected file' });
    }

    const result = await uploadFile(req.file);
    setNoCacheHeaders(res);

    if (!result.success) {
      logger.error('Failed to upload file', { error: result.error });
      statsd.increment('api.file.upload.count');
      statsd.timing('api.file.upload.duration', Date.now() - startTime);
      return res.status(500).json({ error: result.error });
    }

    logger.info(`File uploaded successfully: ${result.data.file_name}`);
    statsd.increment('api.file.upload.count');
    statsd.timing('api.file.upload.duration', Date.now() - startTime);
    return res.status(201).json({ message: 'file added', data: result.data });
  } catch (error) {
    logger.error('Internal server error during file upload', { stack: error.stack });
    setNoCacheHeaders(res);
    statsd.increment('api.file.upload.count');
    statsd.timing('api.file.upload.duration', Date.now() - startTime);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

async function getFileHandler(req, res) {
  const startTime = Date.now();
  logger.info(`Received ${req.method} request to /v1/file/${req.params.id}`);

  try {
    const result = await getFile(req.params.id);
    setNoCacheHeaders(res);

    if (!result.success) {
      logger.info(`File not found: ${req.params.id}`);
      statsd.increment('api.file.get.count');
      statsd.timing('api.file.get.duration', Date.now() - startTime);
      return res.status(404).json({ error: result.error });
    }

    logger.info(`File retrieved successfully: ${result.data.file_name}`);
    statsd.increment('api.file.get.count');
    statsd.timing('api.file.get.duration', Date.now() - startTime);
    return res.status(200).json(result.data);
  } catch (error) {
    logger.error('Internal server error during file retrieval', { stack: error.stack });
    setNoCacheHeaders(res);
    statsd.increment('api.file.get.count');
    statsd.timing('api.file.get.duration', Date.now() - startTime);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

async function deleteFileHandler(req, res) {
  const startTime = Date.now();
  logger.info(`Received ${req.method} request to /v1/file/${req.params.id}`);

  try {
    const result = await deleteFile(req.params.id);
    setNoCacheHeaders(res);

    if (!result.success) {
      logger.info(`File not found for deletion: ${req.params.id}`);
      statsd.increment('api.file.delete.count');
      statsd.timing('api.file.delete.duration', Date.now() - startTime);
      return res.status(404).json({ error: result.error });
    }

    logger.info(`File deleted successfully: ${req.params.id}`);
    statsd.increment('api.file.delete.count');
    statsd.timing('api.file.delete.duration', Date.now() - startTime);
    return res.status(204).send();
  } catch (error) {
    logger.error('Internal server error during file deletion', { stack: error.stack });
    setNoCacheHeaders(res);
    statsd.increment('api.file.delete.count');
    statsd.timing('api.file.delete.duration', Date.now() - startTime);
    return res.status(500).json({ error: 'Internal server error' });
  }
}

function methodNotAllowed(req, res) {
  const startTime = Date.now();
  logger.info(`Received unsupported ${req.method} request to /v1/file`);
  setNoCacheHeaders(res);
  sendResponse(res, 405, { error: 'Method Not Allowed' });
  statsd.increment('api.file.methodNotAllowed.count');
  statsd.timing('api.file.methodNotAllowed.duration', Date.now() - startTime);
}

function badRequest(req, res) {
  const startTime = Date.now();
  logger.info(`Received invalid ${req.method} request to /v1/file`);
  setNoCacheHeaders(res);
  sendResponse(res, 400, { error: 'Bad Request' });
  statsd.increment('api.file.badRequest.count');
  statsd.timing('api.file.badRequest.duration', Date.now() - startTime);
}

module.exports = { uploadFileHandler, getFileHandler, deleteFileHandler, methodNotAllowed, badRequest };