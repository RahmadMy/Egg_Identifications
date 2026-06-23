"""
app.py — Flask Web App untuk Testing Model Klasifikasi Telur (CNN + SVM)
Jalankan: python app.py
Buka browser: http://127.0.0.1:5000
"""

import os
import io
import base64
import warnings
warnings.filterwarnings('ignore')

import numpy as np
import cv2
import joblib
from flask import Flask, render_template, request, jsonify
from flask_cors import CORS
from tensorflow.keras.models import load_model

# =============================================================================
# KONFIGURASI
# =============================================================================
BASE_DIR   = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR  = os.path.join(BASE_DIR, "saved_model")
UPLOAD_DIR = os.path.join(BASE_DIR, "static", "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)

IMG_SIZE    = (128, 128)
CLASS_NAMES = ["Bad Egg", "Good Egg"]
ALLOWED_EXT = {'jpg', 'jpeg', 'png', 'bmp', 'webp'}

app = Flask(__name__)
app.config['MAX_CONTENT_LENGTH'] = 10 * 1024 * 1024   # maks 10 MB
CORS(app)  # Izinkan request dari Flutter Web (browser)

# =============================================================================
# LOAD MODEL (sekali saat startup)
# =============================================================================
print("=" * 55)
print("  Loading models...")

feature_extractor = load_model(os.path.join(MODEL_DIR, 'feature_extractor.h5'))
svm_model         = joblib.load(os.path.join(MODEL_DIR, 'svm_model.pkl'))
scaler            = joblib.load(os.path.join(MODEL_DIR, 'scaler.pkl'))

print("  [OK] feature_extractor.h5  loaded")
print("  [OK] svm_model.pkl         loaded")
print("  [OK] scaler.pkl            loaded")
print("  Models ready!")
print("=" * 55)

# =============================================================================
# HELPER — PREDIKSI
# =============================================================================
def allowed_file(filename: str) -> bool:
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXT


def predict_from_array(img_rgb: np.ndarray) -> dict:
    """Terima array RGB (H, W, 3), kembalikan dict hasil prediksi."""
    img = cv2.resize(img_rgb, IMG_SIZE).astype(np.float32) / 255.0
    img = np.expand_dims(img, axis=0)                  # (1, 128, 128, 3)

    feat = feature_extractor.predict(img, verbose=0)   # (1, 128)
    feat = scaler.transform(feat)

    label_idx   = int(svm_model.predict(feat)[0])
    proba       = svm_model.predict_proba(feat)[0]     # [p_bad, p_good]
    confidence  = float(proba[label_idx]) * 100

    return {
        "label"      : CLASS_NAMES[label_idx],
        "label_id"   : label_idx,                      # 0=Bad, 1=Good
        "confidence" : round(confidence, 2),
        "prob_bad"   : round(float(proba[0]) * 100, 2),
        "prob_good"  : round(float(proba[1]) * 100, 2),
    }


def array_to_base64(img_rgb: np.ndarray, size=(300, 300)) -> str:
    """Konversi numpy array ke base64 JPEG string untuk ditampilkan di browser."""
    img_resized = cv2.resize(img_rgb, size)
    img_bgr     = cv2.cvtColor(img_resized, cv2.COLOR_RGB2BGR)
    _, buffer   = cv2.imencode('.jpg', img_bgr, [cv2.IMWRITE_JPEG_QUALITY, 90])
    return base64.b64encode(buffer).decode('utf-8')


# =============================================================================
# ROUTES
# =============================================================================
@app.route('/')
def index():
    return render_template('index.html')


@app.route('/predict', methods=['POST'])
def predict():
    if 'file' not in request.files:
        return jsonify({"error": "Tidak ada file yang diunggah."}), 400

    file = request.files['file']

    if file.filename == '':
        return jsonify({"error": "Nama file kosong."}), 400

    if not allowed_file(file.filename):
        return jsonify({"error": "Format file tidak didukung. Gunakan JPG / PNG."}), 400

    try:
        # Baca gambar dari upload
        file_bytes = np.frombuffer(file.read(), np.uint8)
        img_bgr    = cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)

        if img_bgr is None:
            return jsonify({"error": "Gagal membaca gambar. Pastikan file valid."}), 400

        img_rgb = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2RGB)

        # Prediksi
        result = predict_from_array(img_rgb)

        # Encode gambar untuk ditampilkan
        result["image_b64"] = array_to_base64(img_rgb)

        return jsonify(result)

    except Exception as e:
        return jsonify({"error": f"Terjadi kesalahan: {str(e)}"}), 500


# =============================================================================
# MAIN
# =============================================================================
if __name__ == '__main__':
    print("\n  Server berjalan di: http://127.0.0.1:8000")
    print("  Tekan Ctrl+C untuk menghentikan server.\n")
    app.run(debug=False, host='0.0.0.0', port=8000)
