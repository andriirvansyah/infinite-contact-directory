const { validationResult } = require('express-validator');
const ApiError = require('../utils/ApiError');

function validate(req, _res, next) {
  const result = validationResult(req);
  if (!result.isEmpty()) {
    const errors = result.array().map((err) => ({
      field: err.path || err.param || 'unknown',
      message: err.msg,
    }));
    return next(ApiError.badRequest('Validasi input gagal', errors));
  }
  return next();
}

module.exports = validate;
