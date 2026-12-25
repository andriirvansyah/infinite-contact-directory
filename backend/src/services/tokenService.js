const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { config } = require('../config/env');

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

function generateAccessToken(userId) {
  return jwt.sign(
    { sub: userId.toString(), type: 'access' },
    config.jwt.accessSecret,
    { expiresIn: config.jwt.accessExpiresIn }
  );
}

function generateRefreshToken(userId) {
  // jti ensures each refresh token is strictly unique even within the same second
  const jti = crypto.randomBytes(16).toString('hex');
  return jwt.sign(
    { sub: userId.toString(), type: 'refresh', jti },
    config.jwt.refreshSecret,
    { expiresIn: config.jwt.refreshExpiresIn }
  );
}

function verifyAccessToken(token) {
  return jwt.verify(token, config.jwt.accessSecret);
}

function verifyRefreshToken(token) {
  return jwt.verify(token, config.jwt.refreshSecret);
}

function getTokenExpiryDate(token) {
  const decoded = jwt.decode(token);
  if (decoded && decoded.exp) {
    return new Date(decoded.exp * 1000);
  }
  return new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
}

function generateAuthTokens(userId) {
  const accessToken = generateAccessToken(userId);
  const refreshToken = generateRefreshToken(userId);
  return {
    accessToken,
    refreshToken,
    refreshTokenHash: hashToken(refreshToken),
    refreshTokenExpiresAt: getTokenExpiryDate(refreshToken),
  };
}

function pruneExpiredTokens(tokens = [], maxSessions = 10) {
  const now = new Date();
  const active = tokens.filter((t) => t.expiresAt && t.expiresAt > now);
  if (active.length <= maxSessions) return active;
  return active.slice(active.length - maxSessions);
}

module.exports = {
  hashToken,
  generateAccessToken,
  generateRefreshToken,
  verifyAccessToken,
  verifyRefreshToken,
  generateAuthTokens,
  pruneExpiredTokens,
};
