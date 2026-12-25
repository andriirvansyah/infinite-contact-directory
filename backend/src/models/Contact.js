const mongoose = require('mongoose');

const contactSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    fullName: {
      type: String,
      required: [true, 'Nama lengkap wajib diisi'],
      trim: true,
      minlength: [1, 'Nama lengkap wajib diisi'],
      maxlength: [120, 'Nama lengkap maksimal 120 karakter'],
    },
    phoneNumber: {
      type: String,
      trim: true,
      default: '',
      maxlength: [32, 'Nomor telepon maksimal 32 karakter'],
    },
    whatsappNumber: {
      type: String,
      trim: true,
      default: '',
      maxlength: [32, 'Nomor WhatsApp maksimal 32 karakter'],
    },
    instagram: {
      type: String,
      trim: true,
      default: '',
      maxlength: [120, 'Instagram maksimal 120 karakter'],
    },
    facebook: {
      type: String,
      trim: true,
      default: '',
      maxlength: [200, 'Facebook maksimal 200 karakter'],
    },
    tiktok: {
      type: String,
      trim: true,
      default: '',
      maxlength: [120, 'TikTok maksimal 120 karakter'],
    },
    telegram: {
      type: String,
      trim: true,
      default: '',
      maxlength: [120, 'Telegram maksimal 120 karakter'],
    },
    email: {
      type: String,
      trim: true,
      lowercase: true,
      default: '',
      maxlength: [160, 'Email maksimal 160 karakter'],
    },
    photoUrl: {
      type: String,
      trim: true,
      default: '',
      maxlength: [500, 'URL foto maksimal 500 karakter'],
    },
    address: {
      type: String,
      trim: true,
      default: '',
      maxlength: [500, 'Alamat maksimal 500 karakter'],
    },
    notes: {
      type: String,
      trim: true,
      default: '',
      maxlength: [2000, 'Catatan maksimal 2000 karakter'],
    },
  },
  {
    timestamps: true,
    toJSON: {
      transform(_doc, ret) {
        ret.id = ret._id.toString();
        if (ret.userId) {
          ret.userId = ret.userId.toString();
        }
        delete ret.__v;
        return ret;
      },
    },
    toObject: {
      transform(_doc, ret) {
        ret.id = ret._id.toString();
        if (ret.userId) {
          ret.userId = ret.userId.toString();
        }
        delete ret.__v;
        return ret;
      },
    },
  }
);

// Compound indexes for isolated per-user queries, deterministic pagination, and search
contactSchema.index({ userId: 1, createdAt: -1, _id: -1 });
contactSchema.index({ userId: 1, fullName: 1 });
contactSchema.index({ userId: 1, phoneNumber: 1 });
contactSchema.index({ userId: 1, whatsappNumber: 1 });

module.exports = mongoose.model('Contact', contactSchema);
