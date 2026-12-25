const path = require('path');
const dotenv = require('dotenv');

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

function parseOrigins(raw) {
  if (!raw || raw.trim() === '') return [];
  return raw
    .split(',')
    .map((o) => o.trim())
    .filter(Boolean);
}

const config = {
  env: process.env.NODE_ENV || 'development',
  isProduction: process.env.NODE_ENV === 'production',
  isTest: process.env.NODE_ENV === 'test',
  port: Number(process.env.PORT || 5000),
  mongodbUri:
    process.env.MONGODB_URI ||
    'mongodb://127.0.0.1:27017/infinite_contact_directory',
  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET || '',
    refreshSecret: process.env.JWT_REFRESH_SECRET || '',
    accessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN || '15m',
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '7d',
  },
  corsOrigins: parseOrigins(process.env.CORS_ORIGINS),
  bcryptSaltRounds: Number(process.env.BCRYPT_SALT_ROUNDS || 12),
  rateLimit: {
    authWindowMs: Number(process.env.AUTH_RATE_LIMIT_WINDOW_MS || 15 * 60 * 1000),
    authMax: Number(process.env.AUTH_RATE_LIMIT_MAX || 30),
    apiWindowMs: Number(process.env.API_RATE_LIMIT_WINDOW_MS || 15 * 60 * 1000),
    apiMax: Number(process.env.API_RATE_LIMIT_MAX || 300),
  },
  upload: {
    maxSizeMb: Number(process.env.MAX_UPLOAD_SIZE_MB || 5),
    dir: path.resolve(__dirname, '../../', process.env.UPLOAD_DIR || 'uploads'),
  },
};

function validateRequiredConfig() {
  const missing = [];
  if (!config.mongodbUri) missing.push('MONGODB_URI');
  if (!config.jwt.accessSecret) missing.push('JWT_ACCESS_SECRET');
  if (!config.jwt.refreshSecret) missing.push('JWT_REFRESH_SECRET');

  if (missing.length > 0) {
    throw new Error(
      `Missing required environment variables: ${missing.join(', ')}. Check backend/.env.example.`
    );
  }

  if (config.isProduction) {
    if (
      config.jwt.accessSecret.length < 32 ||
      config.jwt.refreshSecret.length < 32
    ) {
      throw new Error(
        'JWT_ACCESS_SECRET and JWT_REFRESH_SECRET must be at least 32 characters in production.'
      );
    }
    if (config.jwt.accessSecret === config.jwt.refreshSecret) {
      throw new Error(
        'JWT_ACCESS_SECRET and JWT_REFRESH_SECRET must be different values.'
      );
    }
  }
}

module.exports = {
  config,
  validateRequiredConfig,
};
