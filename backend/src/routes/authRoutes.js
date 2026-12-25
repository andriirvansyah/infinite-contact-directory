const express = require('express');
const authController = require('../controllers/authController');
const authenticate = require('../middleware/auth');
const validate = require('../middleware/validate');
const { authRateLimiter } = require('../middleware/rateLimiter');
const {
  registerValidator,
  loginValidator,
  refreshValidator,
  logoutValidator,
} = require('../validators/authValidators');

const router = express.Router();

router.post('/register', authRateLimiter, registerValidator, validate, authController.register);
router.post('/login', authRateLimiter, loginValidator, validate, authController.login);
router.post('/refresh', authRateLimiter, refreshValidator, validate, authController.refresh);
router.post('/logout', authenticate, logoutValidator, validate, authController.logout);
router.get('/me', authenticate, authController.me);

module.exports = router;
