
const { S3 } = require('@aws-sdk/client-s3');

const s3Client = new S3({
  region: process.env.AWS_REGION,

});

module.exports = s3Client;