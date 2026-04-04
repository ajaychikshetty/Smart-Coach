from fastapi import FastAPI, File, UploadFile
from fastapi.responses import JSONResponse
from ultralytics import YOLO
import cv2
import numpy as np
import base64
import time
import os

app = FastAPI(title="Mumbai Local Headcount API")

# ─────────────────────────────────────────────
# Load lightweight model (IMPORTANT)
# ─────────────────────────────────────────────
MODEL_PATH = "model.pt"
model = YOLO(MODEL_PATH)

print("✅ Model loaded")

# ─────────────────────────────────────────────
# Warmup (avoids first request delay)
# ─────────────────────────────────────────────
dummy = np.zeros((320, 320, 3), dtype=np.uint8)
model.predict(dummy, imgsz=320, device="cpu", verbose=False)
print("🔥 Model warmed up")

# ─────────────────────────────────────────────
# Predict API
# ─────────────────────────────────────────────
@app.post("/predict")
async def predict(image: UploadFile = File(...)):
    try:
        print("📥 Request received")

        start_total = time.time()

        # ── Read image ──
        contents = await image.read()
        np_arr = np.frombuffer(contents, np.uint8)
        frame = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)

        if frame is None:
            return JSONResponse(
                status_code=400,
                content={"error": "Could not decode image"}
            )

        # 🔥 Resize (MOST IMPORTANT FIX)
        frame = cv2.resize(frame, (320, 320))

        # ── YOLO inference ──
        start_infer = time.time()

        results = model.predict(
            source=frame,
            conf=0.3,
            imgsz=320,
            iou=0.45,
            device="cpu",   # 🔥 stable + predictable
            verbose=False,
        )

        infer_time = time.time() - start_infer
        print(f"⚡ Inference time: {infer_time:.2f}s")

        # ── Count detections ──
        head_count = len(results[0].boxes)

        # ── Annotated image ──
        annotated = results[0].plot()

        # 🔥 Compress image (faster response)
        _, buffer = cv2.imencode(
            ".jpg",
            annotated,
            [cv2.IMWRITE_JPEG_QUALITY, 75]
        )

        b64_image = base64.b64encode(buffer).decode("utf-8")

        total_time = time.time() - start_total
        print(f"🚀 Total time: {total_time:.2f}s")

        return JSONResponse(content={
            "count": head_count,
            "annotated_image": b64_image
        })

    except Exception as e:
        print("❌ Error:", str(e))
        return JSONResponse(
            status_code=500,
            content={"error": str(e)}
        )


# ─────────────────────────────────────────────
# Health API
# ─────────────────────────────────────────────
@app.get("/health")
async def health():
    return {"status": "ok"}


if __name__ == "__main__":
    import uvicorn
    port = int(os.environ.get("PORT", 10000))
    uvicorn.run("server:app", host="0.0.0.0", port=port)