const rateLimit = require('express-rate-limit');
const { config } = require('../config/env');

const authRateLimiter = rateLimit({
  windowMs: config.rateLimit.authWindowMs,
  max: config.isTest ? 1000 : config.rateLimit.authMax,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Terlalu banyak percobaan autentikasi. Silakan coba lagi nanti.',
  },
});

const apiRateLimiter = rateLimit({
  windowMs: config.rateLimit.apiWindowMs,
  max: config.isTest ? 5000 : config.rateLimit.apiMax,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Terlalu banyak permintaan. Silakan coba lagi beberapa saat.',
  },
});

module.exports = {
  authRateLimiter,
  apiRateLimiter,
};
