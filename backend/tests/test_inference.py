import io
import pytest
from unittest.mock import MagicMock
from PIL import Image
from fastapi.testclient import TestClient

from app.main import app
from app.core.config import settings
from app.models.tile import TileDetection, BoundingBox
from app.services.inference import MahjongDetectorService, detector_service

client = TestClient(app)

def create_sample_image_bytes(width: int = 200, height: int = 200) -> bytes:
    img = Image.new("RGB", (width, height), color="green")
    byte_arr = io.BytesIO()
    img.save(byte_arr, format="JPEG")
    return byte_arr.getvalue()

def test_coordinate_normalization():
    service = MahjongDetectorService()

    # Test out of bounds top-left clamp
    box1 = service.clamp_box(-0.1, -0.2, 0.5, 0.8)
    assert box1.x == 0.0
    assert box1.y == 0.0
    assert box1.width == 0.5
    assert box1.height == 0.8

    # Test right/bottom overflow clamp
    box2 = service.clamp_box(0.8, 0.8, 0.5, 0.5)
    assert box2.x == 0.8
    assert box2.y == 0.8
    assert box2.width == 0.2
    assert box2.height == 0.2

    # Test normal coordinates clamp
    box3 = service.clamp_box(0.15, 0.25, 0.10, 0.20)
    assert box3.x == 0.15
    assert box3.y == 0.25
    assert box3.width == 0.10
    assert box3.height == 0.20

def test_confidence_threshold_filtering():
    service = MahjongDetectorService()
    img_bytes = create_sample_image_bytes()

    # Create mock raw detections with high and low confidence
    raw_dets = [
        TileDetection(
            code="1s",
            name_id="1 Bambu",
            short_label="1S",
            confidence=0.85,
            bbox=BoundingBox(x=0.1, y=0.1, width=0.1, height=0.1)
        ),
        TileDetection(
            code="2s",
            name_id="2 Bambu",
            short_label="2S",
            confidence=0.20, # Below default 0.45 threshold
            bbox=BoundingBox(x=0.3, y=0.1, width=0.1, height=0.1)
        )
    ]

    service._detect_mock = MagicMock(return_value=raw_dets)
    detections, _ = service.detect_tiles(img_bytes)

    assert len(detections) == 1
    assert detections[0].code == "1s"
    assert detections[0].confidence == 0.85

def test_iou_nms_deduplication():
    service = MahjongDetectorService()

    # Create two overlapping boxes at almost identical location
    det_high_conf = TileDetection(
        code="1s",
        name_id="1 Bambu",
        short_label="1S",
        confidence=0.92,
        bbox=BoundingBox(x=0.10, y=0.10, width=0.10, height=0.20)
    )
    det_low_conf = TileDetection(
        code="1s",
        name_id="1 Bambu",
        short_label="1S",
        confidence=0.75,
        bbox=BoundingBox(x=0.11, y=0.11, width=0.10, height=0.20)
    )

    # IoU between these two boxes should be high (> 0.45)
    iou = service.calculate_iou(det_high_conf.bbox, det_low_conf.bbox)
    assert iou > 0.45

    # Run NMS deduplication
    dedup = service.apply_nms([det_high_conf, det_low_conf], iou_threshold=0.45)
    assert len(dedup) == 1
    assert dedup[0].confidence == 0.92

def test_left_to_right_sorting():
    service = MahjongDetectorService()
    img_bytes = create_sample_image_bytes()

    # Detections in random order (x=0.6, x=0.1, x=0.35)
    raw_dets = [
        TileDetection(
            code="east",
            name_id="Angin Timur",
            short_label="E",
            confidence=0.90,
            bbox=BoundingBox(x=0.60, y=0.2, width=0.05, height=0.1)
        ),
        TileDetection(
            code="1s",
            name_id="1 Bambu",
            short_label="1S",
            confidence=0.95,
            bbox=BoundingBox(x=0.10, y=0.2, width=0.05, height=0.1)
        ),
        TileDetection(
            code="4p",
            name_id="4 Tong",
            short_label="4P",
            confidence=0.88,
            bbox=BoundingBox(x=0.35, y=0.2, width=0.05, height=0.1)
        ),
    ]

    service._detect_mock = MagicMock(return_value=raw_dets)
    detections, _ = service.detect_tiles(img_bytes)

    assert len(detections) == 3
    assert detections[0].code == "1s"    # x=0.10
    assert detections[1].code == "4p"    # x=0.35
    assert detections[2].code == "east"  # x=0.60

def test_corrupt_image_rejection():
    # Test passing corrupt byte data to detect_tiles directly
    service = MahjongDetectorService()
    corrupt_bytes = b"NOT_AN_IMAGE_FILE_DATA"

    with pytest.raises(ValueError) as exc_info:
        service.detect_tiles(corrupt_bytes)
    assert "Invalid or corrupted image format" in str(exc_info.value)

    # Test API endpoint returns 400 Bad Request
    files = {"file": ("corrupt.jpg", corrupt_bytes, "image/jpeg")}
    response = client.post("/api/v1/detect", files=files)
    assert response.status_code == 400
    assert "Invalid or corrupted image format" in response.json()["detail"]

def test_octet_stream_image_content_type():
    img_bytes = create_sample_image_bytes()
    files = {"file": ("scan_input.jpg", img_bytes, "application/octet-stream")}
    response = client.post("/api/v1/scan-and-score", files=files)
    assert response.status_code == 200
    data = response.json()
    assert "inference_ms" in data
    assert "detections" in data
    assert "scoring" in data

    detect_response = client.post("/api/v1/detect", files=files)
    assert detect_response.status_code == 200
    assert "detections" in detect_response.json()


@pytest.mark.parametrize("content_type", ["text/plain", "application/pdf", "application/json"])
def test_non_image_content_type_rejected(content_type: str):
    img_bytes = create_sample_image_bytes()
    files = {"file": ("not_image.txt", img_bytes, content_type)}
    for endpoint in ("/api/v1/detect", "/api/v1/scan-and-score"):
        response = client.post(endpoint, files=files)
        assert response.status_code == 400
        assert response.json()["detail"] == "File uploaded must be an image"

def test_ultralytics_pipeline_with_mock():
    service = MahjongDetectorService()
    service.provider = "ultralytics"

    # Mock Ultralytics YOLO model prediction result
    mock_box = MagicMock()
    mock_box.cls = [MagicMock(item=lambda: 0)]
    mock_box.conf = [MagicMock(item=lambda: 0.91)]
    # Center x=0.25, Center y=0.30, Width=0.10, Height=0.20
    mock_box.xywhn = [MagicMock(tolist=lambda: [0.25, 0.30, 0.10, 0.20])]

    mock_result = MagicMock()
    mock_result.boxes = [mock_box]
    mock_result.names = {0: "3s"}

    mock_yolo = MagicMock()
    mock_yolo.predict = MagicMock(return_value=[mock_result])
    service._load_yolo_model = MagicMock(return_value=mock_yolo)

    sample_img = Image.new("RGB", (100, 100), color="white")
    dets = service._detect_ultralytics(sample_img)

    assert len(dets) == 1
    assert dets[0].code == "3s"
    assert dets[0].confidence == 0.91
    # top_left_x = 0.25 - 0.10/2 = 0.20
    # top_left_y = 0.30 - 0.20/2 = 0.20
    assert dets[0].bbox.x == 0.20
    assert dets[0].bbox.y == 0.20
    assert dets[0].bbox.width == 0.10
    assert dets[0].bbox.height == 0.20


def test_no_silent_mock_fallback_for_unconfigured_providers(monkeypatch):
    img_bytes = create_sample_image_bytes()

    # 1. Ultralytics dengan path model .pt tidak ada harus melempar RuntimeError -> HTTP 503
    monkeypatch.setattr(settings, "YOLO_MODEL_PATH", "app/models/weights/nonexistent_model.pt")
    monkeypatch.setattr(detector_service, "provider", "ultralytics")
    monkeypatch.setattr(detector_service, "_yolo_model", None)

    with pytest.raises(RuntimeError, match="Model YOLO tidak ditemukan"):
        detector_service.detect_tiles(img_bytes)

    files = {"file": ("scan_input.jpg", img_bytes, "image/jpeg")}
    resp_ultra = client.post("/api/v1/scan-and-score", files=files)
    assert resp_ultra.status_code == 503
    assert "Model YOLO tidak ditemukan" in resp_ultra.json()["detail"]

    # 2. Roboflow dengan API key kosong harus melempar RuntimeError -> HTTP 503
    monkeypatch.setattr(settings, "ROBOFLOW_API_KEY", "")
    monkeypatch.setattr(detector_service, "provider", "roboflow")
    monkeypatch.setattr(detector_service, "_roboflow_client", None)

    with pytest.raises(RuntimeError, match="ROBOFLOW_API_KEY belum diisi"):
        detector_service.detect_tiles(img_bytes)

    resp_robo = client.post("/api/v1/detect", files=files)
    assert resp_robo.status_code == 503
    assert "ROBOFLOW_API_KEY belum diisi" in resp_robo.json()["detail"]
