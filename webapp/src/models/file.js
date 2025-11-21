const { DataTypes } = require('sequelize');
const { sequelize } = require('./healthz.js');
const { v4: uuidv4 } = require('uuid');

const File = sequelize.define('file', {
  id: {
    type: DataTypes.UUID,
    defaultValue: () => uuidv4(),
    primaryKey: true,
  },
  file_name: {
    type: DataTypes.STRING,
    allowNull: false,
  },
  url: {
    type: DataTypes.STRING,
    allowNull: false,
  },
  upload_date: {
    type: DataTypes.DATE,
    allowNull: false,
    defaultValue: DataTypes.NOW,
  },
}, {
  tableName: 'files',
  timestamps: false,
});

module.exports = { File };