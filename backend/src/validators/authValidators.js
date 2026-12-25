const { body } = require('express-validator');

const registerValidator = [
  body('name')
    .trim()
    .notEmpty()
    .withMessage('Nama wajib diisi')
    .isLength({ min: 2, max: 80 })
    .withMessage('Nama harus 2–80 karakter'),
  body('email')
    .trim()
    .notEmpty()
    .withMessage('Email wajib diisi')
    .isEmail()
    .withMessage('Format email tidak valid')
    .normalizeEmail({ gmail_remove_dots: false })
    .isLength({ max: 160 })
    .withMessage('Email maksimal 160 karakter'),
  body('password')
    .notEmpty()
    .withMessage('Password wajib diisi')
    .isLength({ min: 8, max: 128 })
    .withMessage('Password minimal 8 karakter')
    .matches(/^(?=.*[A-Za-z])(?=.*\d).+$/)
    .withMessage('Password harus mengandung minimal satu huruf dan satu angka'),
];

const loginValidator = [
  body('email')
    .trim()
    .notEmpty()
    .withMessage('Email wajib diisi')
    .isEmail()
    .withMessage('Format email tidak valid')
    .normalizeEmail({ gmail_remove_dots: false }),
  body('password')
    .notEmpty()
    .withMessage('Password wajib diisi'),
];

const refreshValidator = [
  body('refreshToken')
    .trim()
    .notEmpty()
    .withMessage('Refresh token wajib dikirim'),
];

const logoutValidator = [
  body('refreshToken')
    .optional()
    .isString()
    .withMessage('Refresh token tidak valid'),
];

module.exports = {
  registerValidator,
  loginValidator,
  refreshValidator,
  logoutValidator,
};
