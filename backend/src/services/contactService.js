const Contact = require('../models/Contact');
const ApiError = require('../utils/ApiError');
const { removeLocalPhoto } = require('../middleware/upload');

const ALLOWED_FIELDS = [
  'fullName',
  'phoneNumber',
  'whatsappNumber',
  'instagram',
  'facebook',
  'tiktok',
  'telegram',
  'email',
  'photoUrl',
  'address',
  'notes',
];

function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function sanitizeContactPayload(body) {
  const data = {};
  for (const field of ALLOWED_FIELDS) {
    if (body[field] !== undefined) {
      data[field] = typeof body[field] === 'string' ? body[field].trim() : body[field];
    }
  }
  return data;
}

async function listContacts({ userId, page = 1, limit = 50, search = '' }) {
  const safePage = Math.max(1, Number.parseInt(page, 10) || 1);
  const safeLimit = Math.min(100, Math.max(1, Number.parseInt(limit, 10) || 50));
  const skip = (safePage - 1) * safeLimit;

  const filter = { userId };
  const trimmedSearch = typeof search === 'string' ? search.trim() : '';
  if (trimmedSearch) {
    const regex = new RegExp(escapeRegex(trimmedSearch), 'i');
    filter.$or = [
      { fullName: regex },
      { phoneNumber: regex },
      { whatsappNumber: regex },
      { email: regex },
    ];
  }

  const [contacts, total] = await Promise.all([
    Contact.find(filter)
      .sort({ createdAt: -1, _id: -1 }) // Tie-breaker _id guarantees deterministic pagination without duplicates
      .skip(skip)
      .limit(safeLimit),
    Contact.countDocuments(filter),
  ]);

  const totalPages = Math.max(1, Math.ceil(total / safeLimit));

  return {
    contacts,
    meta: {
      page: safePage,
      limit: safeLimit,
      total,
      totalPages,
      hasNextPage: safePage < totalPages,
      hasPrevPage: safePage > 1,
    },
  };
}

async function searchContacts({ userId, query, page = 1, limit = 50 }) {
  const q = typeof query === 'string' ? query.trim() : '';
  if (!q) {
    return listContacts({ userId, page, limit, search: '' });
  }
  return listContacts({ userId, page, limit, search: q });
}

async function getContactById({ userId, contactId }) {
  const contact = await Contact.findOne({ _id: contactId, userId });
  if (!contact) {
    throw ApiError.notFound('Kontak tidak ditemukan');
  }
  return contact;
}

async function createContact({ userId, payload, uploadedFile }) {
  const data = sanitizeContactPayload(payload);
  data.userId = userId;

  if (uploadedFile) {
    data.photoUrl = `/uploads/${uploadedFile.filename}`;
  }

  const contact = await Contact.create(data);
  return contact;
}

async function updateContact({ userId, contactId, payload, uploadedFile }) {
  const contact = await Contact.findOne({ _id: contactId, userId });
  if (!contact) {
    if (uploadedFile) {
      removeLocalPhoto(`/uploads/${uploadedFile.filename}`);
    }
    throw ApiError.notFound('Kontak tidak ditemukan');
  }

  const data = sanitizeContactPayload(payload);
  const oldPhotoUrl = contact.photoUrl;

  if (uploadedFile) {
    data.photoUrl = `/uploads/${uploadedFile.filename}`;
  } else if (payload.removePhoto === true || payload.removePhoto === 'true') {
    data.photoUrl = '';
  }

  Object.assign(contact, data);
  await contact.save();

  if ((uploadedFile || payload.removePhoto === true || payload.removePhoto === 'true') && oldPhotoUrl && oldPhotoUrl !== contact.photoUrl) {
    removeLocalPhoto(oldPhotoUrl);
  }

  return contact;
}

async function deleteContact({ userId, contactId }) {
  const contact = await Contact.findOneAndDelete({ _id: contactId, userId });
  if (!contact) {
    throw ApiError.notFound('Kontak tidak ditemukan');
  }

  if (contact.photoUrl) {
    removeLocalPhoto(contact.photoUrl);
  }

  return contact;
}

async function countUserContacts(userId) {
  return Contact.countDocuments({ userId });
}

module.exports = {
  listContacts,
  searchContacts,
  getContactById,
  createContact,
  updateContact,
  deleteContact,
  countUserContacts,
};
