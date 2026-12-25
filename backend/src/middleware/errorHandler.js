const multer = require('multer');
const { config } = require('../config/env');
const { sendError } = require('../utils/apiResponse');

function notFoundHandler(req, res) {
  return sendError(res, {
    statusCode: 404,
    message: `Endpoint tidak ditemukan: ${req.method} ${req.originalUrl}`,
  });
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, _req, res, _next) {
  if (err instanceof multer.MulterError) {
    if (err.code === 'LIMIT_FILE_SIZE') {
      return sendError(res, {
        statusCode: 400,
        message: `Ukuran file maksimal ${config.upload.maxSizeMb} MB`,
      });
    }
    return sendError(res, {
      statusCode: 400,
      message: err.message || 'Gagal mengunggah file',
    });
  }

  if (err.name === 'CastError') {
    return sendError(res, {
      statusCode: 400,
      message: 'Format ID tidak valid',
    });
  }

  if (err.name === 'ValidationError') {
    const errors = Object.values(err.errors || {}).map((e) => ({
      field: e.path,
      message: e.message,
    }));
    return sendError(res, {
      statusCode: 400,
      message: 'Validasi data gagal',
      errors,
    });
  }

  if (err.code === 11000) {
    const field = Object.keys(err.keyPattern || {})[0] || 'field';
    return sendError(res, {
      statusCode: 409,
      message: `${field} sudah digunakan`,
    });
  }

  if (err.type === 'entity.parse.failed') {
    return sendError(res, {
      statusCode: 400,
      message: 'Format JSON tidak valid',
    });
  }

  const statusCode = err.statusCode || 500;
  const message =
    err.isOperational || !config.isProduction
      ? err.message || 'Terjadi kesalahan server'
      : 'Terjadi kesalahan internal server';

  if (statusCode >= 500 && !config.isTest) {
    console.error('[ERROR]', err);
  }

  return sendError(res, {
    statusCode,
    message,
    errors: err.errors || undefined,
  });
}

module.exports = {
  notFoundHandler,
  errorHandler,
};
