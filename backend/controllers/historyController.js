const db = require('../config/database');

// Create new history
exports.createHistory = async (req, res) => {
  try {
    const { id_users, id_model, image_path, label_hasil, confidence_score } = req.body;
    
    const [result] = await db.query(
      'INSERT INTO history (id_users, id_model, image_path, label_hasil, confidence_score) VALUES (?, ?, ?, ?, ?)',
      [id_users, id_model, image_path, label_hasil, confidence_score]
    );
    
    res.status(201).json({
      message: 'History created successfully',
      historyId: result.insertId
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Get all history
exports.getAllHistory = async (req, res) => {
  try {
    const query = `
      SELECT h.*, u.name as user_name, m.name_model 
      FROM history h
      JOIN users u ON h.id_users = u.id
      JOIN model m ON h.id_model = m.id
      ORDER BY h.tanggal_scan DESC
    `;
    const [histories] = await db.query(query);
    res.json(histories);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Get history by User ID
exports.getHistoryByUser = async (req, res) => {
  try {
    const { id_users } = req.params;
    const query = `
      SELECT h.*, m.name_model 
      FROM history h
      JOIN model m ON h.id_model = m.id
      WHERE h.id_users = ?
      ORDER BY h.tanggal_scan DESC
    `;
    const [histories] = await db.query(query, [id_users]);
    res.json(histories);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Update history
exports.updateHistory = async (req, res) => {
  try {
    const { id } = req.params;
    const { label_hasil } = req.body;
    
    const [result] = await db.query(
      'UPDATE history SET label_hasil=? WHERE id=?',
      [label_hasil, id]
    );
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'History not found' });
    }
    
    res.json({ message: 'History updated successfully' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Delete history
exports.deleteHistory = async (req, res) => {
  try {
    const { id } = req.params;
    const [result] = await db.query('DELETE FROM history WHERE id = ?', [id]);
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'History not found' });
    }
    
    res.json({ message: 'History deleted successfully' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};
