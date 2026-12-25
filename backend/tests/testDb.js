process.env.NODE_ENV = 'test';
process.env.JWT_ACCESS_SECRET = 'test_access_secret_key_that_is_very_long_and_random_12345';
process.env.JWT_REFRESH_SECRET = 'test_refresh_secret_key_that_is_very_long_and_random_67890';
process.env.JWT_ACCESS_EXPIRES_IN = '15m';
process.env.JWT_REFRESH_EXPIRES_IN = '7d';

const mongoose = require('mongoose');
const { MongoMemoryServer } = require('mongodb-memory-server');
const { connectDatabase, disconnectDatabase } = require('../src/config/database');

let mongoServer;

async function setupTestDb() {
  const externalUri = process.env.TEST_MONGODB_URI;
  if (externalUri) {
    await connectDatabase(externalUri);
    await mongoose.connection.db.dropDatabase();
    return;
  }
  mongoServer = await MongoMemoryServer.create();
  await connectDatabase(mongoServer.getUri());
}

async function clearTestDb() {
  if (mongoose.connection.readyState === 1) {
    const collections = mongoose.connection.collections;
    for (const key of Object.keys(collections)) {
      await collections[key].deleteMany({});
    }
  }
}

async function teardownTestDb() {
  await disconnectDatabase();
  if (mongoServer) {
    await mongoServer.stop();
  }
}

module.exports = {
  setupTestDb,
  clearTestDb,
  teardownTestDb,
};
