const { config, validateRequiredConfig } = require('./config/env');
const { connectDatabase, disconnectDatabase } = require('./config/database');
const createApp = require('./app');

async function startServer() {
  validateRequiredConfig();
  await connectDatabase();

  const app = createApp();
  const server = app.listen(config.port, '0.0.0.0', () => {
    console.log(
      `[Server] Infinite Contact Directory API running on http://0.0.0.0:${config.port} (${config.env})`
    );
  });

  const shutdown = async (signal) => {
    console.log(`\n[Server] Received ${signal}. Shutting down gracefully...`);
    server.close(async () => {
      await disconnectDatabase();
      console.log('[Server] Closed cleanly.');
      process.exit(0);
    });
    setTimeout(() => {
      console.error('[Server] Forced shutdown after timeout.');
      process.exit(1);
    }, 10000).unref();
  };

  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('SIGTERM', () => shutdown('SIGTERM'));
}

startServer().catch((err) => {
  console.error('[Server] Failed to start:', err.message);
  process.exit(1);
});
