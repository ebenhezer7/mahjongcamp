import os
from pathlib import Path

try:
    from dotenv import load_dotenv
    _ENV_PATH = Path(__file__).resolve().parents[2] / ".env"
    load_dotenv(dotenv_path=_ENV_PATH, override=False)
except ImportError:
    pass


class Settings:
    PROJECT_NAME: str = "MahjongCamp AR Scan-to-Score API"
    API_V1_STR: str = "/api/v1"

    # Provider inferensi CV: "ultralytics", "roboflow", atau "mock" (khusus pengujian)
    INFERENCE_PROVIDER: str = os.getenv("INFERENCE_PROVIDER", "mock")
    CONFIDENCE_THRESHOLD: float = float(os.getenv("CONFIDENCE_THRESHOLD", "0.45"))
    NMS_IOU_THRESHOLD: float = float(os.getenv("NMS_IOU_THRESHOLD", "0.45"))

    # Konfigurasi Ultralytics YOLO lokal (.pt)
    YOLO_MODEL_PATH: str = os.getenv("YOLO_MODEL_PATH", "app/models/weights/mahjong_yolo.pt")

    # Konfigurasi Roboflow Hosted / Serverless Inference API
    ROBOFLOW_API_KEY: str = os.getenv("ROBOFLOW_API_KEY", "")
    ROBOFLOW_MODEL_ID: str = os.getenv("ROBOFLOW_MODEL_ID", "mahjong-tiles/1")
    ROBOFLOW_API_URL: str = os.getenv("ROBOFLOW_API_URL", "https://detect.roboflow.com")


settings = Settings()
