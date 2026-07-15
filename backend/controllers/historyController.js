const db     = require('../config/database');
const multer = require('multer');
const path   = require('path');
const fs     = require('fs');

// ─── Konfigurasi Multer (simpan gambar ke public/uploads/) ────────────────────
const uploadDir = path.join(__dirname, '..', 'public', 'uploads');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadDir),
  filename: (_req, file, cb) => {
    const uniqueSuffix = Date.now() + '_' + Math.round(Math.random() * 1e6);
    const ext = path.extname(file.originalname) || '.jpg';
    cb(null, `egg_${uniqueSuffix}${ext}`);
  },
});

const fileFilter = (_req, file, cb) => {
  const allowed = ['image/jpeg', 'image/png', 'image/jpg', 'image/webp'];
  if (allowed.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new Error('Hanya file gambar (JPG/PNG/WEBP) yang diizinkan'), false);
  }
};

// Export middleware multer agar bisa dipakai di routes
exports.upload = multer({ storage, fileFilter, limits: { fileSize: 10 * 1024 * 1024 } });

// ─── Create new history (dengan upload gambar) ────────────────────────────────
exports.createHistory = async (req, res) => {
  try {
    let { id_users, label_hasil, confidence_score } = req.body;

    // Nama file gambar: dari multer jika ada file, atau dari field image_patch
    const image_patch = req.file
      ? req.file.filename
      : (req.body.image_patch || 'unknown.jpg');

    console.log('createHistory → body:', req.body, '| file:', req.file?.filename);

    if (!id_users || !label_hasil || confidence_score === undefined) {
      return res.status(400).json({
        message: 'Field wajib: id_users, label_hasil, confidence_score',
        received: { id_users, label_hasil, confidence_score },
      });
    }

    // Normalisasi label → ENUM('Bad', 'Good')
    const lbl = String(label_hasil).toLowerCase().trim();
    if (lbl.includes('good') || lbl.includes('baik') || lbl.includes('fresh')) {
      label_hasil = 'Good';
    } else if (lbl.includes('bad') || lbl.includes('rotten') ||
               lbl.includes('rusak') || lbl.includes('damage')) {
      label_hasil = 'Bad';
    }

    // Pastikan confidence adalah float
    confidence_score = parseFloat(confidence_score);
    if (isNaN(confidence_score)) {
      return res.status(400).json({ message: 'confidence_score harus berupa angka' });
    }

    const [result] = await db.query(
      'INSERT INTO history (id_users, image_patch, label_hasil, confidence_score) VALUES (?, ?, ?, ?)',
      [id_users, image_patch, label_hasil, confidence_score]
    );

    console.log(`✅ Tersimpan: ID=${result.insertId}, user=${id_users}, label=${label_hasil}, file=${image_patch}`);

    res.status(201).json({
      message   : 'History berhasil disimpan',
      historyId : result.insertId,
      image_patch,
    });
  } catch (error) {
    console.error('createHistory error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};

// ─── Get all history (admin) ──────────────────────────────────────────────────
exports.getAllHistory = async (req, res) => {
  try {
    const query = `
      SELECT h.id, h.id_users, u.name AS user_name, h.image_patch,
             h.tanggal_scan, h.label_hasil, h.confidence_score
      FROM history h
      JOIN users u ON h.id_users = u.id
      ORDER BY h.tanggal_scan DESC
    `;
    const [histories] = await db.query(query);
    res.json(histories);
  } catch (error) {
    console.error('getAllHistory error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};

// ─── Get history by User ID ───────────────────────────────────────────────────
exports.getHistoryByUser = async (req, res) => {
  try {
    const { id_users } = req.params;
    const [histories] = await db.query(
      `SELECT id, id_users, image_patch, tanggal_scan, label_hasil, confidence_score
       FROM history
       WHERE id_users = ?
       ORDER BY tanggal_scan DESC`,
      [id_users]
    );
    res.json(histories);
  } catch (error) {
    console.error('getHistoryByUser error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};

// ─── Get single history by ID ─────────────────────────────────────────────────
exports.getHistoryById = async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await db.query('SELECT * FROM history WHERE id = ?', [id]);
    if (rows.length === 0) {
      return res.status(404).json({ message: 'History tidak ditemukan' });
    }
    res.json(rows[0]);
  } catch (error) {
    console.error('getHistoryById error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};

// ─── Delete history by ID ─────────────────────────────────────────────────────
exports.deleteHistory = async (req, res) => {
  try {
    const { id } = req.params;

    // Hapus file gambar jika ada
    const [rows] = await db.query('SELECT image_patch FROM history WHERE id = ?', [id]);
    if (rows.length > 0 && rows[0].image_patch) {
      const filePath = path.join(uploadDir, rows[0].image_patch);
      if (fs.existsSync(filePath)) {
        fs.unlinkSync(filePath);
        console.log(`🗑️  File dihapus: ${filePath}`);
      }
    }

    const [result] = await db.query('DELETE FROM history WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'History tidak ditemukan' });
    }
    res.json({ message: 'History berhasil dihapus' });
  } catch (error) {
    console.error('deleteHistory error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};

// ─── Delete all history by User ID ───────────────────────────────────────────
exports.deleteHistoryByUser = async (req, res) => {
  try {
    const { id_users } = req.params;
    const [result] = await db.query('DELETE FROM history WHERE id_users = ?', [id_users]);
    res.json({
      message     : `${result.affectedRows} history berhasil dihapus`,
      deletedCount: result.affectedRows,
    });
  } catch (error) {
    console.error('deleteHistoryByUser error:', error);
    res.status(500).json({ message: 'Server error', detail: error.message });
  }
};
