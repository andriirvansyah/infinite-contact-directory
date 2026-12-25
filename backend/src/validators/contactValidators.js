const { body, param, query } = require('express-validator');

const optionalString = (field, maxLen, label) =>
  body(field)
    .optional({ nullable: true })
    .isString()
    .withMessage(`${label} harus berupa teks`)
    .trim()
    .isLength({ max: maxLen })
    .withMessage(`${label} maksimal ${maxLen} karakter`);

const optionalPhone = (field, label) =>
  body(field)
    .optional({ nullable: true })
    .isString()
    .withMessage(`${label} harus berupa teks`)
    .trim()
    .isLength({ max: 32 })
    .withMessage(`${label} maksimal 32 karakter`)
    .custom((value) => {
      if (!value) return true;
      if (!/^[+\d][\d\s\-()]{3,30}$/.test(value)) {
        throw new Error(`Format ${label.toLowerCase()} tidak valid`);
      }
      return true;
    });

const optionalEmail = body('email')
  .optional({ nullable: true })
  .isString()
  .trim()
  .custom((value) => {
    if (!value) return true;
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(value)) {
      throw new Error('Format email kontak tidak valid');
    }
    return true;
  })
  .isLength({ max: 160 })
  .withMessage('Email maksimal 160 karakter');

const optionalPhotoUrl = body('photoUrl')
  .optional({ nullable: true })
  .isString()
  .trim()
  .isLength({ max: 500 })
  .withMessage('URL foto maksimal 500 karakter')
  .custom((value) => {
    if (!value) return true;
    if (value.startsWith('/uploads/')) return true;
    try {
      const parsed = new URL(value);
      if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
        throw new Error('URL foto harus diawali http://, https://, atau /uploads/');
      }
      return true;
    } catch (_) {
      throw new Error('URL foto tidak valid');
    }
  });

const createContactValidator = [
  body('fullName')
    .trim()
    .notEmpty()
    .withMessage('Nama lengkap wajib diisi')
    .isLength({ min: 1, max: 120 })
    .withMessage('Nama lengkap maksimal 120 karakter'),
  optionalPhone('phoneNumber', 'Nomor telepon'),
  optionalPhone('whatsappNumber', 'Nomor WhatsApp'),
  optionalString('instagram', 120, 'Instagram'),
  optionalString('facebook', 200, 'Facebook'),
  optionalString('tiktok', 120, 'TikTok'),
  optionalString('telegram', 120, 'Telegram'),
  optionalEmail,
  optionalPhotoUrl,
  optionalString('address', 500, 'Alamat'),
  optionalString('notes', 2000, 'Catatan'),
];

const updateContactValidator = [
  param('id').isMongoId().withMessage('ID kontak tidak valid'),
  body('fullName')
    .optional()
    .isString()
    .trim()
    .notEmpty()
    .withMessage('Nama lengkap tidak boleh kosong')
    .isLength({ min: 1, max: 120 })
    .withMessage('Nama lengkap maksimal 120 karakter'),
  optionalPhone('phoneNumber', 'Nomor telepon'),
  optionalPhone('whatsappNumber', 'Nomor WhatsApp'),
  optionalString('instagram', 120, 'Instagram'),
  optionalString('facebook', 200, 'Facebook'),
  optionalString('tiktok', 120, 'TikTok'),
  optionalString('telegram', 120, 'Telegram'),
  optionalEmail,
  optionalPhotoUrl,
  optionalString('address', 500, 'Alamat'),
  optionalString('notes', 2000, 'Catatan'),
];

const contactIdValidator = [
  param('id').isMongoId().withMessage('ID kontak tidak valid'),
];

const listContactsValidator = [
  query('page')
    .optional()
    .isInt({ min: 1 })
    .withMessage('Parameter page harus bilangan bulat >= 1'),
  query('limit')
    .optional()
    .isInt({ min: 1, max: 100 })
    .withMessage('Parameter limit harus antara 1 dan 100'),
];

const searchContactsValidator = [
  query('q')
    .optional()
    .isString()
    .trim()
    .isLength({ max: 120 })
    .withMessage('Kata kunci pencarian maksimal 120 karakter'),
  ...listContactsValidator,
];

module.exports = {
  createContactValidator,
  updateContactValidator,
  contactIdValidator,
  listContactsValidator,
  searchContactsValidator,
};
