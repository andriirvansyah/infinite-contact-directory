const mongoose = require('mongoose');
const { config } = require('./env');

async function connectDatabase(uri = config.mongodbUri) {
  mongoose.set('strictQuery', true);

  mongoose.connection.on('error', (err) => {
    if (!config.isTest) {
      console.error('[MongoDB] Connection error:', err.message);
    }
  });

  mongoose.connection.on('disconnected', () => {
    if (!config.isTest) {
      console.warn('[MongoDB] Disconnected');
    }
  });

  const conn = await mongoose.connect(uri, {
    autoIndex: true,
    serverSelectionTimeoutMS: 10000,
  });

  if (!config.isTest) {
    console.log(`[MongoDB] Connected: ${conn.connection.host}/${conn.connection.name}`);
  }
  return conn;
}

async function disconnectDatabase() {
  if (mongoose.connection.readyState !== 0) {
    await mongoose.connection.close();
  }
}

module.exports = {
  connectDatabase,
  disconnectDatabase,
};
