import os

class Settings:
    PROJECT_NAME: str = "MahjongCamp AR Scan-to-Score API"
    API_V1_STR: str = "/api/v1"
    INFERENCE_PROVIDER: str = os.getenv("INFERENCE_PROVIDER", "mock")
    CONFIDENCE_THRESHOLD: float = float(os.getenv("CONFIDENCE_THRESHOLD", "0.45"))
    NMS_IOU_THRESHOLD: float = float(os.getenv("NMS_IOU_THRESHOLD", "0.45"))
    YOLO_MODEL_PATH: str = os.getenv("YOLO_MODEL_PATH", "app/models/weights/mahjong_yolo.pt")

    ROBOFLOW_API_KEY: str = os.getenv("ROBOFLOW_API_KEY", "")
    ROBOFLOW_MODEL_ID: str = os.getenv("ROBOFLOW_MODEL_ID", "mahjong-tiles/1")
    ROBOFLOW_API_URL: str = os.getenv("ROBOFLOW_API_URL", "https://detect.roboflow.com")

settings = Settings()
