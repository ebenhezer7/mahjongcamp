import time
import io
from pathlib import Path
from typing import List, Tuple, Optional, Any
from PIL import Image, ImageOps

from app.core.config import settings
from app.core.tile_taxonomy import get_tile_info
from app.models.tile import TileDetection, BoundingBox

class MahjongDetectorService:
    def __init__(self) -> None:
        self.provider = settings.INFERENCE_PROVIDER
        self._yolo_model: Optional[Any] = None
        self._roboflow_client: Optional[Any] = None

    def _load_yolo_model(self) -> Any:
        if self._yolo_model is None:
            model_path = Path(settings.YOLO_MODEL_PATH)
            if not model_path.is_file():
                raise RuntimeError(
                    f"Model YOLO tidak ditemukan di '{settings.YOLO_MODEL_PATH}'. "
                    "Pastikan file .pt tersedia dan YOLO_MODEL_PATH sudah benar di backend/.env."
                )
            from ultralytics import YOLO
            self._yolo_model = YOLO(str(model_path))
        return self._yolo_model

    def _load_roboflow_client(self) -> Any:
        if self._roboflow_client is None:
            api_key = (settings.ROBOFLOW_API_KEY or "").strip()
            if not api_key:
                raise RuntimeError(
                    "ROBOFLOW_API_KEY belum diisi. Set ROBOFLOW_API_KEY di backend/.env "
                    "untuk mengaktifkan deteksi melalui Roboflow."
                )
            from inference_sdk import InferenceHTTPClient
            self._roboflow_client = InferenceHTTPClient(
                api_url=settings.ROBOFLOW_API_URL,
                api_key=api_key
            )
        return self._roboflow_client

    def detect_tiles(self, image_bytes: bytes) -> Tuple[List[TileDetection], float]:
        if not image_bytes or len(image_bytes) == 0:
            raise ValueError("Empty image data provided")

        try:
            image = Image.open(io.BytesIO(image_bytes))
            image.verify()
            image = Image.open(io.BytesIO(image_bytes))
            image = ImageOps.exif_transpose(image)
            if image.mode != "RGB":
                image = image.convert("RGB")
        except Exception as e:
            raise ValueError(f"Invalid or corrupted image format: {str(e)}")

        start_time = time.perf_counter()
        raw_detections: List[TileDetection] = []

        provider = (self.provider or "").strip().lower()
        if provider == "ultralytics":
            raw_detections = self._detect_ultralytics(image)
        elif provider == "roboflow":
            raw_detections = self._detect_roboflow(image)
        elif provider == "mock":
            raw_detections = self._detect_mock(image)
        else:
            raise RuntimeError(
                f"INFERENCE_PROVIDER '{self.provider}' tidak valid. "
                "Gunakan 'ultralytics', 'roboflow', atau 'mock'."
            )

        # 1. Filter by confidence threshold
        filtered = [
            d for d in raw_detections
            if d.confidence >= settings.CONFIDENCE_THRESHOLD
        ]

        # 2. Apply NMS deduplication
        deduplicated = self.apply_nms(filtered, settings.NMS_IOU_THRESHOLD)

        # 3. Sort left to right by center x coordinate
        deduplicated.sort(key=lambda d: d.bbox.x + d.bbox.width / 2.0)

        elapsed_ms = round((time.perf_counter() - start_time) * 1000, 2)
        return deduplicated, elapsed_ms

    def _detect_ultralytics(self, image: Image.Image) -> List[TileDetection]:
        try:
            model = self._load_yolo_model()
            results = model.predict(
                source=image,
                conf=settings.CONFIDENCE_THRESHOLD,
                iou=settings.NMS_IOU_THRESHOLD,
                verbose=False
            )
        except RuntimeError:
            raise
        except Exception as e:
            raise RuntimeError(f"Deteksi Ultralytics gagal dijalankan: {e}") from e

        detections: List[TileDetection] = []
        if not results:
            return detections

        r = results[0]
        if r.boxes is None or len(r.boxes) == 0:
            return detections

        names = r.names
        boxes = r.boxes

        for box in boxes:
            cls_id = int(box.cls[0].item())
            class_name = names.get(cls_id, f"tile_{cls_id}")
            confidence = float(box.conf[0].item())

            # xywhn gives normalized [center_x, center_y, width, height]
            xywhn = box.xywhn[0].tolist()
            cx, cy, w, h = xywhn[0], xywhn[1], xywhn[2], xywhn[3]

            top_left_x = cx - w / 2.0
            top_left_y = cy - h / 2.0
            bbox = self.clamp_box(top_left_x, top_left_y, w, h)

            info = get_tile_info(class_name)
            detections.append(
                TileDetection(
                    code=info["code"],
                    name_id=info["name_id"],
                    short_label=info["short_label"],
                    confidence=round(confidence, 4),
                    bbox=bbox
                )
            )
        return detections

    def _detect_roboflow(self, image: Image.Image) -> List[TileDetection]:
        try:
            client = self._load_roboflow_client()
            result = client.infer(image, model_id=settings.ROBOFLOW_MODEL_ID)
        except RuntimeError:
            raise
        except Exception as e:
            raise RuntimeError(f"Deteksi Roboflow gagal dijalankan: {e}") from e

        detections: List[TileDetection] = []
        predictions = result.get("predictions", [])
        img_width, img_height = image.size

        for pred in predictions:
            class_name = pred.get("class", "1s")
            confidence = float(pred.get("confidence", 0.0))

            # Roboflow returns center_x, center_y, width, height in pixel coordinates
            cx_px = float(pred.get("x", 0.0))
            cy_px = float(pred.get("y", 0.0))
            w_px = float(pred.get("width", 0.0))
            h_px = float(pred.get("height", 0.0))

            top_left_x_px = cx_px - w_px / 2.0
            top_left_y_px = cy_px - h_px / 2.0

            norm_x = top_left_x_px / img_width
            norm_y = top_left_y_px / img_height
            norm_w = w_px / img_width
            norm_h = h_px / img_height

            bbox = self.clamp_box(norm_x, norm_y, norm_w, norm_h)
            info = get_tile_info(class_name)

            detections.append(
                TileDetection(
                    code=info["code"],
                    name_id=info["name_id"],
                    short_label=info["short_label"],
                    confidence=round(confidence, 4),
                    bbox=bbox
                )
            )
        return detections

    def _detect_mock(self, image: Image.Image) -> List[TileDetection]:
        mock_tile_codes = [
            "1s", "2s", "3s",
            "4p", "5p", "6p",
            "7m", "8m", "9m",
            "east", "east", "east",
            "red", "red",
            "f1"
        ]

        detections: List[TileDetection] = []
        box_w = 0.05
        box_h = 0.12
        margin = 0.01
        start_x = 0.03

        for idx, code in enumerate(mock_tile_codes):
            info = get_tile_info(code)
            x_pos = start_x + idx * (box_w + margin)
            if x_pos + box_w > 0.98:
                x_pos = 0.03 + (idx % 8) * (box_w + margin)
                y_pos = 0.55
            else:
                y_pos = 0.35

            bbox = self.clamp_box(x_pos, y_pos, box_w, box_h)
            detections.append(
                TileDetection(
                    code=info["code"],
                    name_id=info["name_id"],
                    short_label=info["short_label"],
                    confidence=0.92,
                    bbox=bbox
                )
            )
        return detections

    def clamp_box(self, x: float, y: float, w: float, h: float) -> BoundingBox:
        cx = max(0.0, min(1.0, x))
        cy = max(0.0, min(1.0, y))
        cw = max(0.0, min(1.0 - cx, w))
        ch = max(0.0, min(1.0 - cy, h))
        return BoundingBox(
            x=round(cx, 4),
            y=round(cy, 4),
            width=round(cw, 4),
            height=round(ch, 4)
        )

    def apply_nms(
        self,
        detections: List[TileDetection],
        iou_threshold: float
    ) -> List[TileDetection]:
        if not detections:
            return []

        # Sort detections descending by confidence
        sorted_dets = sorted(detections, key=lambda d: d.confidence, reverse=True)
        keep: List[TileDetection] = []

        for current in sorted_dets:
            should_keep = True
            for kept in keep:
                iou = self.calculate_iou(current.bbox, kept.bbox)
                if iou >= iou_threshold:
                    should_keep = False
                    break
            if should_keep:
                keep.append(current)

        return keep

    def calculate_iou(self, box1: BoundingBox, box2: BoundingBox) -> float:
        x1_1 = box1.x
        y1_1 = box1.y
        x2_1 = box1.x + box1.width
        y2_1 = box1.y + box1.height

        x1_2 = box2.x
        y1_2 = box2.y
        x2_2 = box2.x + box2.width
        y2_2 = box2.y + box2.height

        inter_x1 = max(x1_1, x1_2)
        inter_y1 = max(y1_1, y1_2)
        inter_x2 = min(x2_1, x2_2)
        inter_y2 = min(y2_1, y2_2)

        inter_w = max(0.0, inter_x2 - inter_x1)
        inter_h = max(0.0, inter_y2 - inter_y1)
        inter_area = inter_w * inter_h

        area1 = box1.width * box1.height
        area2 = box2.width * box2.height
        union_area = area1 + area2 - inter_area

        if union_area <= 0.0:
            return 0.0

        return inter_area / union_area

detector_service = MahjongDetectorService()
