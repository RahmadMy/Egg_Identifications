const express = require('express');
const router = express.Router();
const historyController = require('../controllers/historyController');

router.post('/', historyController.createHistory);
router.get('/', historyController.getAllHistory);
router.get('/user/:id_users', historyController.getHistoryByUser);
router.put('/:id', historyController.updateHistory);
router.delete('/:id', historyController.deleteHistory);

module.exports = router;
