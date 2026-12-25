class ApiError extends Error {
  constructor(statusCode, message, errors = null) {
    super(message);
    this.statusCode = statusCode;
    this.errors = errors;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }

  static badRequest(message = 'Permintaan tidak valid', errors = null) {
    return new ApiError(400, message, errors);
  }

  static unauthorized(message = 'Tidak terautentikasi') {
    return new ApiError(401, message);
  }

  static forbidden(message = 'Akses ditolak') {
    return new ApiError(403, message);
  }

  static notFound(message = 'Data tidak ditemukan') {
    return new ApiError(404, message);
  }

  static conflict(message = 'Data sudah ada') {
    return new ApiError(409, message);
  }
}

module.exports = ApiError;
