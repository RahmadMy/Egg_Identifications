const db = require('../config/database');

// Get all models
exports.getAllModels = async (req, res) => {
  try {
    const [models] = await db.query('SELECT * FROM model');
    res.json(models);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Get single model
exports.getModelById = async (req, res) => {
  try {
    const { id } = req.params;
    const [models] = await db.query('SELECT * FROM model WHERE id = ?', [id]);
    
    if (models.length === 0) {
      return res.status(404).json({ message: 'Model not found' });
    }
    
    res.json(models[0]);
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Add new model
exports.createModel = async (req, res) => {
  try {
    const { name_model, akurasi, precision, recall, last_update } = req.body;
    
    const [result] = await db.query(
      'INSERT INTO model (name_model, akurasi, `precision`, recall, last_update) VALUES (?, ?, ?, ?, ?)',
      [name_model, akurasi, precision, recall, last_update]
    );
    
    res.status(201).json({
      message: 'Model created successfully',
      modelId: result.insertId
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Update model
exports.updateModel = async (req, res) => {
  try {
    const { id } = req.params;
    const { name_model, akurasi, precision, recall, last_update } = req.body;
    
    const [result] = await db.query(
      'UPDATE model SET name_model=?, akurasi=?, `precision`=?, recall=?, last_update=? WHERE id=?',
      [name_model, akurasi, precision, recall, last_update, id]
    );
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Model not found' });
    }
    
    res.json({ message: 'Model updated successfully' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};

// Delete model
exports.deleteModel = async (req, res) => {
  try {
    const { id } = req.params;
    const [result] = await db.query('DELETE FROM model WHERE id = ?', [id]);
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Model not found' });
    }
    
    res.json({ message: 'Model deleted successfully' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Server error' });
  }
};
