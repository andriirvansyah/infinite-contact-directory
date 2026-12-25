const bcrypt = require('bcryptjs');
const User = require('../models/User');
const { config } = require('../config/env');
const ApiError = require('../utils/ApiError');
const asyncHandler = require('../utils/asyncHandler');
const { sendSuccess } = require('../utils/apiResponse');
const {
  hashToken,
  verifyRefreshToken,
  generateAuthTokens,
  pruneExpiredTokens,
} = require('../services/tokenService');
const { countUserContacts } = require('../services/contactService');

const register = asyncHandler(async (req, res) => {
  const { name, email, password } = req.body;
  const normalizedEmail = email.toLowerCase().trim();

  const existing = await User.findOne({ email: normalizedEmail });
  if (existing) {
    throw ApiError.conflict('Email sudah terdaftar. Silakan gunakan email lain atau login.');
  }

  const saltRounds = config.isTest ? 4 : config.bcryptSaltRounds;
  const passwordHash = await bcrypt.hash(password, saltRounds);

  const user = new User({
    name: name.trim(),
    email: normalizedEmail,
    passwordHash,
    refreshTokens: [],
  });

  const tokens = generateAuthTokens(user._id);
  user.refreshTokens = [
    {
      tokenHash: tokens.refreshTokenHash,
      expiresAt: tokens.refreshTokenExpiresAt,
    },
  ];
  await user.save();

  return sendSuccess(res, {
    statusCode: 201,
    message: 'Registrasi berhasil',
    data: {
      user: user.toJSON(),
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    },
  });
});

const login = asyncHandler(async (req, res) => {
  const { email, password } = req.body;
  const normalizedEmail = email.toLowerCase().trim();

  const user = await User.findOne({ email: normalizedEmail }).select(
    '+passwordHash +refreshTokens'
  );
  if (!user) {
    throw ApiError.unauthorized('Email atau password salah');
  }

  const isPasswordValid = await bcrypt.compare(password, user.passwordHash);
  if (!isPasswordValid) {
    throw ApiError.unauthorized('Email atau password salah');
  }

  const tokens = generateAuthTokens(user._id);
  const pruned = pruneExpiredTokens(user.refreshTokens, 9);
  pruned.push({
    tokenHash: tokens.refreshTokenHash,
    expiresAt: tokens.refreshTokenExpiresAt,
  });
  user.refreshTokens = pruned;
  await user.save();

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Login berhasil',
    data: {
      user: user.toJSON(),
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    },
  });
});

const refresh = asyncHandler(async (req, res) => {
  const { refreshToken } = req.body;

  let payload;
  try {
    payload = verifyRefreshToken(refreshToken);
  } catch (err) {
    throw ApiError.unauthorized(
      err.name === 'TokenExpiredError'
        ? 'Refresh token telah kedaluwarsa. Silakan login kembali.'
        : 'Refresh token tidak valid'
    );
  }

  if (!payload || payload.type !== 'refresh' || !payload.sub) {
    throw ApiError.unauthorized('Refresh token tidak valid');
  }

  const user = await User.findById(payload.sub).select('+refreshTokens');
  if (!user) {
    throw ApiError.unauthorized('Pengguna tidak ditemukan');
  }

  const incomingHash = hashToken(refreshToken);
  const existingTokens = pruneExpiredTokens(user.refreshTokens, 10);
  const tokenIndex = existingTokens.findIndex((t) => t.tokenHash === incomingHash);

  if (tokenIndex === -1) {
    // Reuse detection: clear stored refresh tokens for safety
    user.refreshTokens = [];
    await user.save();
    throw ApiError.unauthorized(
      'Refresh token tidak dikenali atau sudah digunakan. Silakan login kembali.'
    );
  }

  // Rotate: remove old token, issue and store new pair
  existingTokens.splice(tokenIndex, 1);
  const nextTokens = generateAuthTokens(user._id);
  existingTokens.push({
    tokenHash: nextTokens.refreshTokenHash,
    expiresAt: nextTokens.refreshTokenExpiresAt,
  });
  user.refreshTokens = pruneExpiredTokens(existingTokens, 10);
  await user.save();

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Token berhasil diperbarui',
    data: {
      user: user.toJSON(),
      accessToken: nextTokens.accessToken,
      refreshToken: nextTokens.refreshToken,
    },
  });
});

const logout = asyncHandler(async (req, res) => {
  const { refreshToken } = req.body || {};

  const user = await User.findById(req.userId).select('+refreshTokens');
  if (user) {
    if (refreshToken) {
      const targetHash = hashToken(refreshToken);
      user.refreshTokens = user.refreshTokens.filter(
        (t) => t.tokenHash !== targetHash
      );
    } else {
      user.refreshTokens = [];
    }
    await user.save();
  }

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Logout berhasil',
    data: null,
  });
});

const me = asyncHandler(async (req, res) => {
  const totalContacts = await countUserContacts(req.userId);
  return sendSuccess(res, {
    statusCode: 200,
    message: 'Profil pengguna berhasil diambil',
    data: {
      user: req.user.toJSON(),
      stats: {
        totalContacts,
      },
    },
  });
});

module.exports = {
  register,
  login,
  refresh,
  logout,
  me,
};
