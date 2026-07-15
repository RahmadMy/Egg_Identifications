const express = require('express');
const router  = express.Router();
const historyController = require('../controllers/historyController');

// Middleware upload (multer) — hanya untuk POST
const upload = historyController.upload.single('image'); // field name: 'image'

// POST   /api/history                    → Simpan hasil scan + upload gambar
router.post('/', upload, historyController.createHistory);

// GET    /api/history                    → Ambil semua history (admin)
router.get('/', historyController.getAllHistory);

// GET    /api/history/user/:id_users     → Ambil history milik user tertentu
// ⚠️  Harus di atas GET /:id agar tidak salah match
router.get('/user/:id_users', historyController.getHistoryByUser);

// GET    /api/history/:id                → Ambil satu history by ID
router.get('/:id', historyController.getHistoryById);

// DELETE /api/history/user/:id_users     → Hapus semua history milik user
// ⚠️  Harus di atas DELETE /:id agar tidak salah match
router.delete('/user/:id_users', historyController.deleteHistoryByUser);

// DELETE /api/history/:id                → Hapus satu history + file
router.delete('/:id', historyController.deleteHistory);

module.exports = router;
