const StatsD = require('statsd-client');

const statsd = new StatsD({
  host: 'localhost',
  port: 8125,
  
});

module.exports = statsd;