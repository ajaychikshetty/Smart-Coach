import torch
from ultralytics import YOLO

# 1. Force clear the VRAM
torch.cuda.empty_cache()

# 2. Reload the model
model = YOLO("yolo26n.pt")

# 3. Start training with standard-compliant safe settings
model.train(
    data='/content/jhu_crowd_head.yaml',
    epochs=50,
    imgsz=640,
    batch=4,              # 🚨 Keep this at 4 to prevent the Tesla T4 from hanging
    device=0,
    workers=2,
    project='/content/drive/MyDrive/Mumbai_Local_Project/runs',
    name='mumbai_v1_ironclad',
    exist_ok=True,
    cache=False,          # No RAM caching to prevent kernel restarts
    amp=True,             # Essential for 16GB GPUs

    # --- Performance Safety ---
    overlap_mask=False,   # 🚨 Fixes the memory spike in dense crowds
    plots=False,          # 🚨 Disabling plots during training saves a lot of memory
    save=True,

    # --- Crowd specific ---
    close_mosaic=20       # Turn off mosaic earlier to stabilize the loss
)