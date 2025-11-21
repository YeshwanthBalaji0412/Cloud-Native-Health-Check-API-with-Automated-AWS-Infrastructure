//import database connection and sequelize data types
const connectToDatabase = require('../config/database.js');
const { DataTypes } = require('sequelize');
//establishing database connection
const sequelize = connectToDatabase();
//health_check table created and stores data of checkId and datetime
function HealthCheckModel() {
  return sequelize.define(
    'health_check', 
    {
      checkId: {
        type: DataTypes.INTEGER,
        primaryKey: true,
        autoIncrement: true,
      },
      datetime: {
        type: DataTypes.DATE,
        allowNull: false,
      },
    },
    {
      tableName: 'health_check',
      timestamps: false, 
    }
  );
}

const HealthCheck = HealthCheckModel();
//update tables based on model
async function syncDatabase() {
  try {
    await sequelize.sync({ alter: true });
  } catch (err) {
  }
}

module.exports = { sequelize, HealthCheck, syncDatabase };
