
const express = require('express');
const multer = require('multer');
const { uploadFileHandler, getFileHandler, deleteFileHandler, methodNotAllowed, badRequest } = require('../controllers/fileController');

const router = express.Router();
const upload = multer({ storage: multer.memoryStorage() });


router.post('/file', upload.single('file'), uploadFileHandler);

//Should return 400 Bad Request
router.get('/file', badRequest);
router.delete('/file', badRequest);

//Should return 405 Method Not Allowed
router.head('/file', methodNotAllowed);
router.options('/file', methodNotAllowed);
router.patch('/file', methodNotAllowed);
router.put('/file', methodNotAllowed);

//Should return 405 Method Not Allowed
router.post('/file/:id', methodNotAllowed);
router.head('/file/:id', methodNotAllowed); 
router.options('/file/:id', methodNotAllowed);
router.patch('/file/:id', methodNotAllowed);
router.put('/file/:id', methodNotAllowed);


router.get('/file/:id', getFileHandler); 


router.delete('/file/:id', deleteFileHandler);

module.exports = router;