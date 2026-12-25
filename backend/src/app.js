const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const { config } = require('./config/env');
const routes = require('./routes');
const { apiRateLimiter } = require('./middleware/rateLimiter');
const { ensureUploadDir } = require('./middleware/upload');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');

function createApp() {
  const app = express();

  app.set('trust proxy', 1);

  // Security headers (allow cross-origin loading of uploaded avatar images by Flutter/web)
  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    })
  );

  // CORS configuration
  const corsOptions = {
    origin(origin, callback) {
      // Allow mobile apps / curl / server-to-server requests with no Origin header
      if (!origin) return callback(null, true);
      if (
        !config.isProduction ||
        config.corsOrigins.includes('*') ||
        config.corsOrigins.includes(origin)
      ) {
        return callback(null, true);
      }
      return callback(new Error(`Origin tidak diizinkan oleh CORS: ${origin}`));
    },
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  };
  app.use(cors(corsOptions));

  // Body parsing with sensible limits
  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: true, limit: '1mb' }));

  // Logging
  if (!config.isTest) {
    app.use(morgan(config.isProduction ? 'combined' : 'dev'));
  }

  // Serve uploaded contact photos statically
  ensureUploadDir();
  app.use(
    '/uploads',
    express.static(config.upload.dir, {
      dotfiles: 'ignore',
      index: false,
      maxAge: '7d',
    })
  );

  // Health check endpoint
  app.get('/health', (_req, res) => {
    res.status(200).json({
      success: true,
      message: 'Infinite Contact Directory API is running',
      data: {
        status: 'ok',
        environment: config.env,
        timestamp: new Date().toISOString(),
      },
    });
  });

  // General rate limit for API routes
  app.use('/api', apiRateLimiter, routes);

  // 404 and centralized error handling
  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

module.exports = createApp;
