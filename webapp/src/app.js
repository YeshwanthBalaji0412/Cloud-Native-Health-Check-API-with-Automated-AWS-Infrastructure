const express = require('express');
const { sequelize, syncDatabase } = require('./models/healthz.js');
const healthzRoutes = require('./routes/healthzRoute.js');
// const cicdRoutes = require('./routes/cicdRoute.js');
const fileRoutes = require('./routes/fileRoute.js');
const logger = require('./utils/logger');

const app = express();
const port = 8080;

app.get('/', (req, res) => {
  logger.info('Received GET request to /');
  res.status(200).send('healthy application');
});

app.use(express.json());
app.use('/healthz', healthzRoutes);
// app.use('/cicd', cicdRoutes); 
app.use('/v1', fileRoutes);

process.on('uncaughtException', (err) => {
  logger.error('Uncaught exception', { stack: err.stack });
  process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
  logger.error('Unhandled rejection', { reason, stack: reason.stack });
});

(async () => {
  try {
    await sequelize.authenticate();
    logger.info('Database connected successfully');
    await syncDatabase();
    app.listen(port, () => logger.info(`Server running on port ${port}`));
  } catch (err) {
    logger.error('Error starting the server', { stack: err.stack });
    process.exit(1);
  }
})();