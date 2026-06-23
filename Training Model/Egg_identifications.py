
# =============================================================================
# EGG QUALITY CLASSIFICATION - CNN + SVM HYBRID MODEL
# Dataset: Good Eggs (500) + Bad Eggs (500)
# Pipeline: CNN (Feature Extractor) --> SVM (Classifier)
# =============================================================================

import os
import numpy as np
import matplotlib.pyplot as plt
import warnings
warnings.filterwarnings('ignore')

from sklearn.svm import SVC
from sklearn.metrics import (classification_report, confusion_matrix,
                             accuracy_score, ConfusionMatrixDisplay)
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.model_selection import train_test_split, GridSearchCV
import joblib

import tensorflow as tf
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.models import Model, load_model
from tensorflow.keras.layers import (Dense, Dropout, GlobalAveragePooling2D,
                                     BatchNormalization, Input)
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.callbacks import (EarlyStopping, ModelCheckpoint,
                                        ReduceLROnPlateau)
from tensorflow.keras.utils import to_categorical

from PIL import Image
import cv2

print("=" * 60)
print("   EGG QUALITY CLASSIFICATION - CNN + SVM")
print("=" * 60)

# =============================================================================
# 1. KONFIGURASI
# =============================================================================
IMG_SIZE    = (128, 128)
BATCH_SIZE  = 32
EPOCHS_CNN  = 30
BASE_DIR    = os.path.dirname(os.path.abspath(__file__))
DATA_DIR    = os.path.join(BASE_DIR, "Data Telur")
SAVE_DIR    = os.path.join(BASE_DIR, "saved_model")
os.makedirs(SAVE_DIR, exist_ok=True)

GOOD_DIR = os.path.join(DATA_DIR, "Good Eggs")
BAD_DIR  = os.path.join(DATA_DIR, "Bad Eggs")

CLASS_NAMES = ["Bad Egg", "Good Egg"]   # 0 = Bad, 1 = Good

# =============================================================================
# 2. LOAD & PREPROCESS DATASET
# =============================================================================
def load_images(folder, label, img_size=IMG_SIZE):
    images, labels = [], []
    for fname in sorted(os.listdir(folder)):
        fpath = os.path.join(folder, fname)
        if not fname.lower().endswith(('.jpg', '.jpeg', '.png')):
            continue
        try:
            img = cv2.imread(fpath)
            img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
            img = cv2.resize(img, img_size)
            images.append(img)
            labels.append(label)
        except Exception as e:
            print(f"  [SKIP] {fname}: {e}")
    return images, labels

print("\n[1] Loading dataset...")
bad_imgs,  bad_lbls  = load_images(BAD_DIR,  label=0)
good_imgs, good_lbls = load_images(GOOD_DIR, label=1)

print(f"    Bad  Eggs loaded : {len(bad_imgs)}")
print(f"    Good Eggs loaded : {len(good_imgs)}")

X = np.array(bad_imgs + good_imgs, dtype=np.float32) / 255.0
y = np.array(bad_lbls + good_lbls, dtype=np.int32)

# Train / Validation / Test split  (70 / 15 / 15)
X_train, X_temp, y_train, y_temp = train_test_split(
    X, y, test_size=0.30, stratify=y, random_state=42)
X_val, X_test, y_val, y_test = train_test_split(
    X_temp, y_temp, test_size=0.50, stratify=y_temp, random_state=42)

print(f"\n    Train : {len(X_train)} | Val : {len(X_val)} | Test : {len(X_test)}")

y_train_cat = to_categorical(y_train, 2)
y_val_cat   = to_categorical(y_val,   2)

# =============================================================================
# 3. DATA AUGMENTATION
# =============================================================================
datagen = ImageDataGenerator(
    rotation_range=20,
    width_shift_range=0.15,
    height_shift_range=0.15,
    shear_range=0.10,
    zoom_range=0.15,
    horizontal_flip=True,
    vertical_flip=False,
    fill_mode='nearest'
)

# =============================================================================
# 4. BANGUN MODEL CNN (MobileNetV2 + Custom Head)
# =============================================================================
print("\n[2] Building CNN model (MobileNetV2 + Custom Head)...")

base_model = MobileNetV2(
    weights='imagenet',
    include_top=False,
    input_shape=(IMG_SIZE[0], IMG_SIZE[1], 3)
)

# Freeze base layers
for layer in base_model.layers:
    layer.trainable = False

# Custom classification head
x = base_model.output
x = GlobalAveragePooling2D()(x)
x = BatchNormalization()(x)
x = Dense(256, activation='relu', name='feature_layer')(x)
x = Dropout(0.4)(x)
x = Dense(128, activation='relu', name='feature_layer_2')(x)
x = Dropout(0.3)(x)
output = Dense(2, activation='softmax', name='output_layer')(x)

cnn_model = Model(inputs=base_model.input, outputs=output)

cnn_model.compile(
    optimizer=Adam(learning_rate=1e-3),
    loss='categorical_crossentropy',
    metrics=['accuracy']
)

print(f"    Total params    : {cnn_model.count_params():,}")
print(f"    Trainable params: {sum([np.prod(v.shape) for v in cnn_model.trainable_weights]):,}")

# =============================================================================
# 5. TRAIN CNN (PHASE 1 - Frozen base)
# =============================================================================
print("\n[3] Training CNN - Phase 1 (frozen base)...")

callbacks = [
    EarlyStopping(monitor='val_accuracy', patience=7,
                  restore_best_weights=True, verbose=1),
    ModelCheckpoint(
        filepath=os.path.join(SAVE_DIR, 'cnn_best.h5'),
        monitor='val_accuracy', save_best_only=True, verbose=0),
    ReduceLROnPlateau(monitor='val_loss', factor=0.5,
                      patience=3, min_lr=1e-6, verbose=1)
]

train_gen = datagen.flow(X_train, y_train_cat, batch_size=BATCH_SIZE)

history1 = cnn_model.fit(
    train_gen,
    steps_per_epoch=len(X_train) // BATCH_SIZE,
    epochs=EPOCHS_CNN,
    validation_data=(X_val, y_val_cat),
    callbacks=callbacks,
    verbose=1
)

# =============================================================================
# 6. FINE-TUNING CNN (PHASE 2 - Unfreeze top layers)
# =============================================================================
print("\n[4] Fine-tuning CNN - Phase 2 (unfreeze top 30 layers)...")

for layer in base_model.layers[-30:]:
    layer.trainable = True

cnn_model.compile(
    optimizer=Adam(learning_rate=1e-4),
    loss='categorical_crossentropy',
    metrics=['accuracy']
)

history2 = cnn_model.fit(
    train_gen,
    steps_per_epoch=len(X_train) // BATCH_SIZE,
    epochs=15,
    validation_data=(X_val, y_val_cat),
    callbacks=callbacks,
    verbose=1
)

# =============================================================================
# 7. EVALUASI CNN
# =============================================================================
print("\n[5] Evaluating CNN on test set...")
cnn_loss, cnn_acc = cnn_model.evaluate(X_test, to_categorical(y_test, 2), verbose=0)
print(f"    CNN Test Accuracy : {cnn_acc * 100:.2f}%")
print(f"    CNN Test Loss     : {cnn_loss:.4f}")

# =============================================================================
# 8. EKSTRAKSI FITUR CNN UNTUK SVM
# =============================================================================
print("\n[6] Extracting CNN features for SVM...")

# Gunakan layer sebelum output sebagai feature extractor
feature_extractor = Model(
    inputs=cnn_model.input,
    outputs=cnn_model.get_layer('feature_layer_2').output
)

X_train_feat = feature_extractor.predict(X_train, batch_size=BATCH_SIZE, verbose=0)
X_val_feat   = feature_extractor.predict(X_val,   batch_size=BATCH_SIZE, verbose=0)
X_test_feat  = feature_extractor.predict(X_test,  batch_size=BATCH_SIZE, verbose=0)

print(f"    Feature shape: {X_train_feat.shape}")

# Normalisasi fitur
scaler = StandardScaler()
X_train_feat = scaler.fit_transform(X_train_feat)
X_val_feat   = scaler.transform(X_val_feat)
X_test_feat  = scaler.transform(X_test_feat)

# =============================================================================
# 9. TRAIN SVM
# =============================================================================
print("\n[7] Training SVM classifier...")

# Gabungkan train + val untuk SVM
X_svm_train = np.vstack([X_train_feat, X_val_feat])
y_svm_train = np.concatenate([y_train, y_val])

svm_model = SVC(
    kernel='rbf',
    C=10.0,
    gamma='scale',
    probability=True,
    random_state=42
)
svm_model.fit(X_svm_train, y_svm_train)

# Prediksi
y_pred_svm = svm_model.predict(X_test_feat)
svm_acc    = accuracy_score(y_test, y_pred_svm)

print(f"\n    SVM Test Accuracy : {svm_acc * 100:.2f}%")
print("\n    Classification Report:")
print(classification_report(y_test, y_pred_svm, target_names=CLASS_NAMES))

# =============================================================================
# 10. SIMPAN MODEL
# =============================================================================
print("\n[8] Saving models...")

cnn_model.save(os.path.join(SAVE_DIR, 'cnn_model.h5'))
feature_extractor.save(os.path.join(SAVE_DIR, 'feature_extractor.h5'))
joblib.dump(svm_model, os.path.join(SAVE_DIR, 'svm_model.pkl'))
joblib.dump(scaler,    os.path.join(SAVE_DIR, 'scaler.pkl'))

print(f"    Models saved to: {SAVE_DIR}")
print(f"    - cnn_model.h5")
print(f"    - feature_extractor.h5")
print(f"    - svm_model.pkl")
print(f"    - scaler.pkl")

# =============================================================================
# 11. VISUALISASI
# =============================================================================
print("\n[9] Generating plots...")

def merge_history(h1, h2, key):
    return h1.history.get(key, []) + h2.history.get(key, [])

fig, axes = plt.subplots(2, 2, figsize=(14, 10))
fig.suptitle('Egg Quality Classification - CNN + SVM Training Results',
             fontsize=14, fontweight='bold')

# --- CNN Accuracy ---
ax = axes[0, 0]
acc_train = merge_history(history1, history2, 'accuracy')
acc_val   = merge_history(history1, history2, 'val_accuracy')
ax.plot(acc_train, label='Train Accuracy', color='#2ecc71', linewidth=2)
ax.plot(acc_val,   label='Val Accuracy',   color='#3498db', linewidth=2)
ax.set_title('CNN Training & Validation Accuracy')
ax.set_xlabel('Epoch')
ax.set_ylabel('Accuracy')
ax.legend()
ax.grid(alpha=0.3)

# --- CNN Loss ---
ax = axes[0, 1]
loss_train = merge_history(history1, history2, 'loss')
loss_val   = merge_history(history1, history2, 'val_loss')
ax.plot(loss_train, label='Train Loss', color='#e74c3c', linewidth=2)
ax.plot(loss_val,   label='Val Loss',   color='#e67e22', linewidth=2)
ax.set_title('CNN Training & Validation Loss')
ax.set_xlabel('Epoch')
ax.set_ylabel('Loss')
ax.legend()
ax.grid(alpha=0.3)

# --- Confusion Matrix CNN ---
ax = axes[1, 0]
y_pred_cnn = np.argmax(cnn_model.predict(X_test, verbose=0), axis=1)
cm_cnn = confusion_matrix(y_test, y_pred_cnn)
disp = ConfusionMatrixDisplay(confusion_matrix=cm_cnn,
                               display_labels=CLASS_NAMES)
disp.plot(ax=ax, colorbar=False, cmap='Blues')
ax.set_title(f'CNN Confusion Matrix (Acc: {cnn_acc*100:.1f}%)')

# --- Confusion Matrix SVM ---
ax = axes[1, 1]
cm_svm = confusion_matrix(y_test, y_pred_svm)
disp2 = ConfusionMatrixDisplay(confusion_matrix=cm_svm,
                                display_labels=CLASS_NAMES)
disp2.plot(ax=ax, colorbar=False, cmap='Greens')
ax.set_title(f'CNN+SVM Confusion Matrix (Acc: {svm_acc*100:.1f}%)')

plt.tight_layout()
plot_path = os.path.join(SAVE_DIR, 'training_results.png')
plt.savefig(plot_path, dpi=150, bbox_inches='tight')
plt.show()
print(f"    Plot saved to: {plot_path}")

# =============================================================================
# 12. RINGKASAN HASIL
# =============================================================================
print("\n" + "=" * 60)
print("   TRAINING SUMMARY")
print("=" * 60)
print(f"   Dataset          : {len(X)} gambar (500 Good + 500 Bad)")
print(f"   CNN Architecture : MobileNetV2 + Custom Head")
print(f"   CNN Accuracy     : {cnn_acc * 100:.2f}%")
print(f"   SVM Kernel       : RBF (C=10, gamma=scale)")
print(f"   CNN+SVM Accuracy : {svm_acc * 100:.2f}%")
print("=" * 60)
print("   SELESAI! Model berhasil dilatih dan disimpan.")
print("=" * 60)

# =============================================================================
# 13. FUNGSI PREDIKSI GAMBAR BARU
# =============================================================================
def predict_egg(image_path: str) -> dict:
    """
    Prediksi kualitas telur dari path gambar.
    Returns dict berisi label, confidence, dan probabilities.
    """
    # Load model
    fe  = load_model(os.path.join(SAVE_DIR, 'feature_extractor.h5'))
    svm = joblib.load(os.path.join(SAVE_DIR, 'svm_model.pkl'))
    sc  = joblib.load(os.path.join(SAVE_DIR, 'scaler.pkl'))

    img = cv2.imread(image_path)
    img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    img = cv2.resize(img, IMG_SIZE)
    img = img.astype(np.float32) / 255.0
    img = np.expand_dims(img, axis=0)

    feat = fe.predict(img, verbose=0)
    feat = sc.transform(feat)

    label_idx  = svm.predict(feat)[0]
    proba      = svm.predict_proba(feat)[0]
    confidence = proba[label_idx] * 100

    result = {
        "label"      : CLASS_NAMES[label_idx],
        "confidence" : f"{confidence:.2f}%",
        "Bad Egg"    : f"{proba[0]*100:.2f}%",
        "Good Egg"   : f"{proba[1]*100:.2f}%"
    }
    return result

# Contoh penggunaan fungsi prediksi:
# result = predict_egg("path/ke/gambar/telur.jpg")
# print(result)
