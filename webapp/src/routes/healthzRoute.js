const express = require('express');
const { healthCheck, methodNotAllowed } = require('../controllers/healthzController.js');

const router = express.Router();

// Should return 405 Method Not Allowed
router.head('/', methodNotAllowed); 

// Route for GET request
router.get('/', healthCheck);

// Route for other HTTP methods (POST, PUT, DELETE, etc.)
router.all('/', methodNotAllowed);

// Route for OPTIONS method
router.options('/', methodNotAllowed);

module.exports = router;