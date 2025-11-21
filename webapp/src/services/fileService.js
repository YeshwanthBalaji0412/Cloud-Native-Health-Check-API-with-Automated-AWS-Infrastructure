const { File } = require('../models/file');
const s3Client = require('../config/s3');
const { PutObjectCommand, DeleteObjectCommand } = require('@aws-sdk/client-s3');
const logger = require('../utils/logger');
const statsd = require('../utils/statsd');

async function uploadFile(file) {
  try {
    const s3Key = `${Date.now()}-${file.originalname}`;
    const s3Url = `${process.env.S3_BUCKET_NAME}/${s3Key}`;

    const params = {
      Bucket: process.env.S3_BUCKET_NAME,
      Key: s3Key,
      Body: file.buffer,
      ContentType: file.mimetype,
    };

    const s3StartTime = Date.now();
    await s3Client.send(new PutObjectCommand(params));
    statsd.timing('s3.upload.duration', Date.now() - s3StartTime);
    logger.info(`File uploaded to S3: ${s3Key}`);

    const dbStartTime = Date.now();
    const fileRecord = await File.create({
      file_name: file.originalname,
      url: s3Url,
    });
    statsd.timing('db.query.file.insert.duration', Date.now() - dbStartTime);
    logger.info(`File record created in database: ${fileRecord.id}`);

    return {
      success: true,
      data: {
        id: fileRecord.id,
        file_name: fileRecord.file_name,
        url: fileRecord.url,
        upload_date: fileRecord.upload_date.toISOString().split('T')[0],
      },
    };
  } catch (error) {
    logger.error('Error uploading file', { stack: error.stack });
    return { success: false, error: 'Failed to upload file' };
  }
}

async function getFile(id) {
  try {
    const dbStartTime = Date.now();
    const file = await File.findByPk(id);
    statsd.timing('db.query.file.get.duration', Date.now() - dbStartTime);

    if (!file) {
      logger.info(`File not found in database: ${id}`);
      return { success: false, error: 'File not found' };
    }

    logger.info(`File retrieved from database: ${file.file_name}`);
    return {
      success: true,
      data: {
        id: file.id,
        file_name: file.file_name,
        url: file.url,
        upload_date: file.upload_date.toISOString().split('T')[0],
      },
    };
  } catch (error) {
    logger.error('Error retrieving file', { stack: error.stack });
    return { success: false, error: 'Failed to retrieve file' };
  }
}

async function deleteFile(id) {
  try {
    const dbStartTime = Date.now();
    const file = await File.findByPk(id);
    statsd.timing('db.query.file.get.duration', Date.now() - dbStartTime);

    if (!file) {
      logger.info(`File not found for deletion: ${id}`);
      return { success: false, error: 'File not found' };
    }

    const params = {
      Bucket: process.env.S3_BUCKET_NAME,
      Key: file.url.split('/').slice(1).join('/'),
    };

    const s3StartTime = Date.now();
    await s3Client.send(new DeleteObjectCommand(params));
    statsd.timing('s3.delete.duration', Date.now() - s3StartTime);
    logger.info(`File deleted from S3: ${file.url}`);

    const dbDeleteStartTime = Date.now();
    await file.destroy();
    statsd.timing('db.query.file.delete.duration', Date.now() - dbDeleteStartTime);
    logger.info(`File record deleted from database: ${id}`);

    return { success: true, data: {} };
  } catch (error) {
    logger.error('Error deleting file', { stack: error.stack });
    return { success: false, error: 'Failed to delete file' };
  }
}

module.exports = { uploadFile, getFile, deleteFile };