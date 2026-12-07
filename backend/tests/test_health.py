import io
from fastapi.testclient import TestClient
from PIL import Image

from app.main import app

client = TestClient(app)

def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "ok"
    assert "MahjongCamp" in data["service"]
    assert "inference_provider" in data

def test_score_winning_hand():
    payload = {
        "tiles": [
            "1s", "2s", "3s",
            "4p", "5p", "6p",
            "7m", "8m", "9m",
            "east", "east", "east",
            "red", "red"
        ]
    }
    response = client.post("/api/v1/score", json=payload)
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "valid_win"
    assert data["is_winning_hand"] is True
    assert data["total_fan"] >= 1

def test_score_incomplete_hand():
    payload = {
        "tiles": ["1s", "2s", "3s"]
    }
    response = client.post("/api/v1/score", json=payload)
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "incomplete_hand"
    assert data["is_winning_hand"] is False

def test_scan_and_score_endpoint():
    img = Image.new("RGB", (100, 100), color="green")
    img_byte_arr = io.BytesIO()
    img.save(img_byte_arr, format="JPEG")
    img_bytes = img_byte_arr.getvalue()

    files = {"file": ("test.jpg", img_bytes, "image/jpeg")}
    response = client.post("/api/v1/scan-and-score", files=files)
    assert response.status_code == 200
    data = response.json()
    assert "inference_ms" in data
    assert "detections" in data
    assert "scoring" in data
