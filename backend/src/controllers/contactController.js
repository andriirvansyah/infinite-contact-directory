const asyncHandler = require('../utils/asyncHandler');
const { sendSuccess } = require('../utils/apiResponse');
const ApiError = require('../utils/ApiError');
const contactService = require('../services/contactService');

const listContacts = asyncHandler(async (req, res) => {
  const { page = 1, limit = 50 } = req.query;
  const result = await contactService.listContacts({
    userId: req.userId,
    page,
    limit,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Daftar kontak berhasil diambil',
    data: result.contacts,
    meta: result.meta,
  });
});

const searchContacts = asyncHandler(async (req, res) => {
  const { q = '', page = 1, limit = 50 } = req.query;
  const result = await contactService.searchContacts({
    userId: req.userId,
    query: q,
    page,
    limit,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Hasil pencarian kontak',
    data: result.contacts,
    meta: result.meta,
  });
});

const getContact = asyncHandler(async (req, res) => {
  const contact = await contactService.getContactById({
    userId: req.userId,
    contactId: req.params.id,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Detail kontak berhasil diambil',
    data: contact,
  });
});

const createContact = asyncHandler(async (req, res) => {
  const contact = await contactService.createContact({
    userId: req.userId,
    payload: req.body,
    uploadedFile: req.file,
  });

  return sendSuccess(res, {
    statusCode: 201,
    message: 'Kontak berhasil ditambahkan',
    data: contact,
  });
});

const updateContact = asyncHandler(async (req, res) => {
  const contact = await contactService.updateContact({
    userId: req.userId,
    contactId: req.params.id,
    payload: req.body,
    uploadedFile: req.file,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Kontak berhasil diperbarui',
    data: contact,
  });
});

const uploadContactPhoto = asyncHandler(async (req, res) => {
  if (!req.file) {
    throw ApiError.badRequest('File foto wajib diunggah');
  }

  const contact = await contactService.updateContact({
    userId: req.userId,
    contactId: req.params.id,
    payload: {},
    uploadedFile: req.file,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Foto profil kontak berhasil diperbarui',
    data: contact,
  });
});

const deleteContact = asyncHandler(async (req, res) => {
  const contact = await contactService.deleteContact({
    userId: req.userId,
    contactId: req.params.id,
  });

  return sendSuccess(res, {
    statusCode: 200,
    message: 'Kontak berhasil dihapus',
    data: { id: contact.id },
  });
});

module.exports = {
  listContacts,
  searchContacts,
  getContact,
  createContact,
  updateContact,
  uploadContactPhoto,
  deleteContact,
};
