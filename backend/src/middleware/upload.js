const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');
const { config } = require('../config/env');
const ApiError = require('../utils/ApiError');

const ALLOWED_MIME_TYPES = {
  'image/jpeg': '.jpg',
  'image/jpg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
};

function ensureUploadDir() {
  if (!fs.existsSync(config.upload.dir)) {
    fs.mkdirSync(config.upload.dir, { recursive: true });
  }
}

const storage = multer.diskStorage({
  destination(_req, _file, cb) {
    ensureUploadDir();
    cb(null, config.upload.dir);
  },
  filename(_req, file, cb) {
    const ext = ALLOWED_MIME_TYPES[file.mimetype] || '.jpg';
    cb(null, `${crypto.randomUUID()}${ext}`);
  },
});

function fileFilter(_req, file, cb) {
  if (!ALLOWED_MIME_TYPES[file.mimetype]) {
    return cb(
      ApiError.badRequest('Format foto harus JPG, PNG, atau WebP')
    );
  }
  return cb(null, true);
}

const uploadPhoto = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: config.upload.maxSizeMb * 1024 * 1024,
    files: 1,
  },
});

function removeLocalPhoto(photoUrl) {
  if (!photoUrl || typeof photoUrl !== 'string') return;
  if (!photoUrl.startsWith('/uploads/')) return;
  const filename = path.basename(photoUrl);
  // Prevent directory traversal
  const resolved = path.resolve(config.upload.dir, filename);
  if (!resolved.startsWith(config.upload.dir + path.sep)) return;
  if (fs.existsSync(resolved)) {
    try {
      fs.unlinkSync(resolved);
    } catch (_) {
      // Ignore cleanup failure
    }
  }
}

module.exports = {
  uploadPhoto,
  ensureUploadDir,
  removeLocalPhoto,
};
