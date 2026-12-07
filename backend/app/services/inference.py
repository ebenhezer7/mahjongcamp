import time
import io
from typing import List, Tuple
from PIL import Image

from app.core.config import settings
from app.core.tile_taxonomy import get_tile_info
from app.models.tile import TileDetection, BoundingBox

class MahjongDetectorService:
    def __init__(self) -> None:
        self.provider = settings.INFERENCE_PROVIDER

    def detect_tiles(self, image_bytes: bytes) -> Tuple[List[TileDetection], float]:
        start_time = time.perf_counter()

        try:
            image = Image.open(io.BytesIO(image_bytes))
            img_width, img_height = image.size
        except Exception:
            img_width, img_height = 1000, 1000

        # Sample realistic winning hand detections when running in mock / fallback mode
        mock_tile_codes = [
            "1s", "2s", "3s",
            "4p", "5p", "6p",
            "7m", "8m", "9m",
            "east", "east", "east",
            "red", "red",
            "f1"
        ]

        detections: List[TileDetection] = []
        total_tiles = len(mock_tile_codes)

        for idx, code in enumerate(mock_tile_codes):
            info = get_tile_info(code)
            box_width = 0.05
            box_height = 0.12
            margin = 0.01
            start_x = 0.03

            x_pos = start_x + idx * (box_width + margin)
            if x_pos + box_width > 0.98:
                x_pos = 0.03 + (idx % 8) * (box_width + margin)
                y_pos = 0.55
            else:
                y_pos = 0.35

            detection = TileDetection(
                code=info["code"],
                name_id=info["name_id"],
                short_label=info["short_label"],
                confidence=0.92,
                bbox=BoundingBox(
                    x=round(x_pos, 4),
                    y=round(y_pos, 4),
                    width=round(box_width, 4),
                    height=round(box_height, 4),
                )
            )
            detections.append(detection)

        # Sort detections from left to right by x position
        detections.sort(key=lambda d: d.bbox.x)

        elapsed_ms = round((time.perf_counter() - start_time) * 1000, 2)
        return detections, elapsed_ms

detector_service = MahjongDetectorService()
