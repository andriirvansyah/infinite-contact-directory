const express = require('express');
const contactController = require('../controllers/contactController');
const authenticate = require('../middleware/auth');
const validate = require('../middleware/validate');
const { uploadPhoto } = require('../middleware/upload');
const {
  createContactValidator,
  updateContactValidator,
  contactIdValidator,
  listContactsValidator,
  searchContactsValidator,
} = require('../validators/contactValidators');

const router = express.Router();

// Protect every contact route with JWT authentication
router.use(authenticate);

// IMPORTANT: Define /search before /:id so Express doesn't treat "search" as an ObjectId
router.get('/search', searchContactsValidator, validate, contactController.searchContacts);

router.get('/', listContactsValidator, validate, contactController.listContacts);
router.get('/:id', contactIdValidator, validate, contactController.getContact);

router.post(
  '/',
  uploadPhoto.single('photo'),
  createContactValidator,
  validate,
  contactController.createContact
);

router.put(
  '/:id',
  uploadPhoto.single('photo'),
  updateContactValidator,
  validate,
  contactController.updateContact
);

router.post(
  '/:id/photo',
  contactIdValidator,
  validate,
  uploadPhoto.single('photo'),
  contactController.uploadContactPhoto
);

router.delete('/:id', contactIdValidator, validate, contactController.deleteContact);

module.exports = router;
