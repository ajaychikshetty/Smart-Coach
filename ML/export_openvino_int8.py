import os
from ultralytics import YOLO

# 1. Define your paths (Verify these match your Drive)
model_path = '/Users/ajaychikshetty/MajorProject/ML/model.pt'
data_yaml = '/Users/ajaychikshetty/MajorProject/ML/data.yaml'

# 2. Check if the model exists before starting
if not os.path.exists(model_path):
    print(f"❌ Error: {model_path} not found. Check if training finished!")
else:
    print(f"✅ Loading model for conversion: {model_path}")
    model = YOLO(model_path)

    # 3. Export to OpenVINO INT8
    # This automatically handles the NNCF quantization for Raspberry Pi
    print("🚀 Starting Export to OpenVINO INT8 (this may take 5-10 mins)...")
    export_path = model.export(
        format="openvino",
        int8=True,        # 🚨 Crucial for Raspberry Pi performance
        data=data_yaml,   # Uses your dataset for calibration
        imgsz=640,       # Matches your training size
        half=False        # INT8 handles precision; no need for FP16
    )

    print("-" * 50)
    print(f"🎉 EXPORT COMPLETE!")
    print(f"📂 OpenVINO Folder: {export_path}")
    print("-" * 50)
    print("Next Step: Download the folder from your Drive and move it to your Pi.")