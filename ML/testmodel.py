from ultralytics import YOLO
import cv2
import os

# 1. Load model
model_path = '/Users/ajaychikshetty/MajorProject/ML/model.pt'
model = YOLO(model_path)

# 2. Input image
image_path = '/Users/ajaychikshetty/MajorProject/ML/test_images/test2.png'

# 3. Create output folder if not exists
output_dir = '/Users/ajaychikshetty/MajorProject/ML/output_images'
os.makedirs(output_dir, exist_ok=True)

# 4. Run inference
results = model.predict(
    source=image_path,
    conf=0.15,
    imgsz=640,
    iou=0.45,
    device='mps'
)

# 5. Headcount
head_count = len(results[0].boxes)

print("-" * 30)
print(f"📈 MUMBAI LOCAL HEADCOUNT: {head_count}")
print("-" * 30)

# 6. Get annotated image
annotated_frame = results[0].plot()

# 7. Save image
output_path = os.path.join(output_dir, 'output_test2.png')
cv2.imwrite(output_path, annotated_frame)

print(f"✅ Output saved at: {output_path}")