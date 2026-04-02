"""
Raspberry Pi 5 — Real-Time Headcount Inference
================================================
Model  : YOLOv8n exported to OpenVINO INT8
Target : Raspberry Pi 5 (4-core Cortex-A76 @ 2.4 GHz)
Runtime: OpenVINO CPU plugin (ARM Neon-optimised)

Expected performance (Pi 5, INT8, 640px):
    ~8-14 FPS — sufficient for crowd counting (not tracking)

AWS Integration:
    headcount_data dict is ready for IoT Core / Kinesis / DynamoDB.
    See aws_publish() stub at the bottom.

Usage:
    python inference_pi.py \
        --model ~/headcount/best_openvino_model \
        --source 0             # 0 = USB webcam, or RTSP URL
        --aws                  # enable AWS publishing
        --interval 5           # publish to AWS every N seconds
"""

import argparse
import time
import json
import datetime
import logging
from pathlib import Path

import cv2
from ultralytics import YOLO

# ── Logging setup ─────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("headcount")


# ─────────────────────────────────────────────────────────────
# CONFIGURATION
# ─────────────────────────────────────────────────────────────
DEFAULT_MODEL  = Path("~/headcount/best_openvino_model").expanduser()
CONF_THRESHOLD = 0.30   # Low conf → high recall (don't miss heads)
IOU_THRESHOLD  = 0.30   # Low NMS IoU → don't suppress overlapping heads
MAX_DETECTIONS = 1500   # Mumbai Local worst case
IMGSZ          = 640    # Must match training size


# ─────────────────────────────────────────────────────────────
# AWS INTEGRATION STUB
# ─────────────────────────────────────────────────────────────
# Install: pip install awsiotsdk boto3
# Uncomment and configure for production deployment.

# import boto3
# iot_client = boto3.client('iot-data', region_name='ap-south-1')
# TOPIC = "mumbai_local/headcount"

def aws_publish(headcount_data: dict) -> None:
    """
    Publish headcount_data to AWS IoT Core.
    headcount_data schema is defined in run_inference().

    Downstream options from IoT Core:
        → IoT Rules → DynamoDB  (time-series storage)
        → IoT Rules → Kinesis   (stream processing)
        → IoT Rules → Lambda    (alerts, dashboards)
        → IoT Rules → S3        (cold storage / ML re-training)

    Uncomment when credentials and IoT endpoint are configured:
    """
    # iot_client.publish(
    #     topic=TOPIC,
    #     qos=0,
    #     payload=json.dumps(headcount_data),
    # )
    log.debug(f"[AWS stub] Would publish: {json.dumps(headcount_data)}")


# ─────────────────────────────────────────────────────────────
# INFERENCE ENGINE
# ─────────────────────────────────────────────────────────────
def load_model(model_path: Path) -> YOLO:
    """Load OpenVINO INT8 model via ultralytics."""
    log.info(f"Loading OpenVINO model: {model_path}")
    # ultralytics auto-detects the OpenVINO export format
    model = YOLO(str(model_path), task="detect")
    log.info("Model loaded successfully.")
    return model


def run_inference(
    model_path: Path,
    source: str,
    enable_aws: bool,
    publish_interval_s: float,
    show_preview: bool,
) -> None:
    """
    Main inference loop.

    headcount_data — the primary output dict:
    ──────────────────────────────────────────
    {
        "timestamp_utc"  : "2025-07-15T09:23:11Z",   # ISO-8601
        "timestamp_epoch": 1752572591,                 # Unix epoch (int)
        "headcount"      : 47,                         # ← KEY VARIABLE
        "confidence_mean": 0.712,                      # avg det confidence
        "confidence_min" : 0.312,                      # lowest det conf
        "inference_ms"   : 84.2,                       # latency
        "source"         : "rtsp://cam1.local/stream", # camera ID
        "location_id"    : "coach_3_door_A",           # optional
    }

    This dict is intentionally flat so it maps directly to:
        DynamoDB item, IoT message payload, Kinesis record,
        or a Pandas DataFrame row.
    """
    model   = load_model(model_path)
    cap     = cv2.VideoCapture(int(source) if source.isdigit() else source)

    if not cap.isOpened():
        raise RuntimeError(f"Cannot open video source: {source}")

    log.info(f"Inference started | source={source} | conf={CONF_THRESHOLD}")

    last_publish_time = time.time()

    # ── These are the variables you'll connect to AWS / alerts ──
    headcount       : int   = 0   # Number of heads detected THIS frame
    headcount_data  : dict  = {}  # Full structured payload (see schema above)

    frame_id = 0

    while True:
        ret, frame = cap.read()
        if not ret:
            log.warning("Frame read failed — end of stream or camera error.")
            break

        frame_id += 1
        t_start = time.perf_counter()

        # ── Run inference ───────────────────────────────────────
        results = model.predict(
            source=frame,
            imgsz=IMGSZ,
            conf=CONF_THRESHOLD,
            iou=IOU_THRESHOLD,
            max_det=MAX_DETECTIONS,
            device="cpu",          # Pi 5: always CPU (OpenVINO handles opt)
            verbose=False,
            stream=False,
        )

        t_end         = time.perf_counter()
        inference_ms  = (t_end - t_start) * 1000

        # ── Extract headcount ───────────────────────────────────
        # results[0].boxes.xyxy  → Nx4 tensor of bounding boxes
        # results[0].boxes.conf  → N   tensor of confidence scores
        # results[0].boxes.cls   → N   tensor of class indices (all 0)

        detections      = results[0].boxes
        headcount       = len(detections)              # ← PRIMARY METRIC
        now_utc         = datetime.datetime.utcnow()

        if headcount > 0:
            conf_scores     = detections.conf.cpu().numpy()
            confidence_mean = float(conf_scores.mean())
            confidence_min  = float(conf_scores.min())
        else:
            confidence_mean = 0.0
            confidence_min  = 0.0

        # ── Build structured payload ────────────────────────────
        headcount_data = {
            "timestamp_utc"  : now_utc.strftime("%Y-%m-%dT%H:%M:%SZ"),
            "timestamp_epoch": int(now_utc.timestamp()),
            "headcount"      : headcount,              # ← USE THIS DOWNSTREAM
            "confidence_mean": round(confidence_mean, 4),
            "confidence_min" : round(confidence_min, 4),
            "inference_ms"   : round(inference_ms, 2),
            "source"         : source,
            "frame_id"       : frame_id,
            # Optional: tag with coach / station / door ID
            "location_id"    : "coach_1_door_A",
        }

        # ── Console log every frame ─────────────────────────────
        log.info(
            f"Frame {frame_id:5d} | heads={headcount:4d} | "
            f"conf={confidence_mean:.3f} | {inference_ms:.1f}ms"
        )

        # ── AWS publish at configured interval ──────────────────
        now = time.time()
        if enable_aws and (now - last_publish_time) >= publish_interval_s:
            aws_publish(headcount_data)
            last_publish_time = now

        # ── Optional visual preview (disable for headless Pi) ───
        if show_preview:
            annotated = results[0].plot()
            cv2.putText(
                annotated,
                f"Heads: {headcount}",
                (10, 40),
                cv2.FONT_HERSHEY_SIMPLEX,
                1.2, (0, 255, 0), 2,
            )
            cv2.imshow("Mumbai Local Headcount", annotated)
            if cv2.waitKey(1) & 0xFF == ord("q"):
                break

    cap.release()
    cv2.destroyAllWindows()
    log.info("Inference stopped.")


# ─────────────────────────────────────────────────────────────
# ENTRY POINT
# ─────────────────────────────────────────────────────────────
def parse_args():
    p = argparse.ArgumentParser(description="Pi 5 Headcount Inference")
    p.add_argument("--model",    type=str, default=str(DEFAULT_MODEL))
    p.add_argument("--source",   type=str, default="0",
                   help="0=webcam, or RTSP URL e.g. rtsp://cam.local/stream")
    p.add_argument("--aws",      action="store_true", help="Enable AWS publish")
    p.add_argument("--interval", type=float, default=5.0,
                   help="AWS publish interval in seconds")
    p.add_argument("--preview",  action="store_true",
                   help="Show annotated preview (disable on headless Pi)")
    return p.parse_args()


if __name__ == "__main__":
    args = parse_args()
    run_inference(
        model_path        = Path(args.model),
        source            = args.source,
        enable_aws        = args.aws,
        publish_interval_s= args.interval,
        show_preview      = args.preview,
    )
