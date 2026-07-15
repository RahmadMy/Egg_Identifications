const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config();

// Import routes
const userRoutes = require('./routes/userRoutes');
const modelRoutes = require('./routes/modelRoutes');
const historyRoutes = require('./routes/historyRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Serve gambar yang diupload secara statis
// Akses via: http://localhost:5000/uploads/namafile.jpg
app.use('/uploads', express.static(path.join(__dirname, 'public', 'uploads')));

// Use routes
app.use('/api/users', userRoutes);
app.use('/api/models', modelRoutes);
app.use('/api/history', historyRoutes);

app.get('/', (req, res) => {
  res.json({ message: 'Welcome to the backend API' });
});

app.listen(PORT, () => {
  console.log(`Server is running on port ${PORT}`);
});
