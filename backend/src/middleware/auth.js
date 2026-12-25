const ApiError = require('../utils/ApiError');
const User = require('../models/User');
const { verifyAccessToken } = require('../services/tokenService');
const asyncHandler = require('../utils/asyncHandler');

const authenticate = asyncHandler(async (req, _res, next) => {
  const authHeader = req.headers.authorization || '';
  if (!authHeader.startsWith('Bearer ')) {
    throw ApiError.unauthorized('Token autentikasi tidak ditemukan');
  }

  const token = authHeader.slice(7).trim();
  if (!token) {
    throw ApiError.unauthorized('Token autentikasi tidak valid');
  }

  let payload;
  try {
    payload = verifyAccessToken(token);
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      throw ApiError.unauthorized('Access token telah kedaluwarsa');
    }
    throw ApiError.unauthorized('Access token tidak valid');
  }

  if (!payload || payload.type !== 'access' || !payload.sub) {
    throw ApiError.unauthorized('Access token tidak valid');
  }

  const user = await User.findById(payload.sub);
  if (!user) {
    throw ApiError.unauthorized('Pengguna tidak ditemukan atau telah dihapus');
  }

  req.user = user;
  req.userId = user._id;
  next();
});

module.exports = authenticate;
