from enum import Enum
from typing import List, Optional
from pydantic import BaseModel, Field

class HandValidationStatus(str, Enum):
    VALID_WIN = "valid_win"
    INCOMPLETE_HAND = "incomplete_hand"
    INVALID_COMBINATION = "invalid_combination"
    EXCESS_TILES = "excess_tiles"
    NO_WIN = "no_win"

class BoundingBox(BaseModel):
    x: float = Field(..., description="Top-left X normalized [0.0, 1.0]")
    y: float = Field(..., description="Top-left Y normalized [0.0, 1.0]")
    width: float = Field(..., description="Width normalized [0.0, 1.0]")
    height: float = Field(..., description="Height normalized [0.0, 1.0]")

class TileDetection(BaseModel):
    code: str = Field(..., description="Standard tile taxonomy code, e.g. '3s', 'east', 'red'")
    name_id: str = Field(..., description="Indonesian display name")
    short_label: str = Field(..., description="Short AR label")
    confidence: float = Field(..., description="Detection confidence [0.0, 1.0]")
    bbox: BoundingBox = Field(..., description="Normalized bounding box coordinates")

class MeldGroup(BaseModel):
    type: str = Field(..., description="Meld type: chow, pung, kong, pair, bonus, or single")
    tiles: List[str] = Field(..., description="List of tile codes in this meld")

class FanBreakdownItem(BaseModel):
    name: str = Field(..., description="Fan pattern name, e.g. All Simples (Tanyao)")
    fan: int = Field(..., description="Fan score value")
    beginner_explanation: str = Field(..., description="Beginner-friendly explanation in Indonesian")

class ScoringResult(BaseModel):
    status: HandValidationStatus = Field(..., description="Validation status code")
    is_winning_hand: bool = Field(..., description="True if hand forms a winning combination")
    total_fan: int = Field(..., description="Total fan points")
    melds: List[MeldGroup] = Field(default_factory=list, description="Formed melds and pairs")
    bonus_tiles: List[str] = Field(default_factory=list, description="Extracted flower and season tiles")
    fan_breakdown: List[FanBreakdownItem] = Field(default_factory=list, description="List of fan items scored")
    summary_explanation: str = Field(..., description="Human-readable summary explanation")

class ScoreRequest(BaseModel):
    tiles: List[str] = Field(..., description="List of tile codes detected from camera or input")

class DetectionResponse(BaseModel):
    inference_ms: float = Field(..., description="Inference time in milliseconds")
    detections: List[TileDetection] = Field(..., description="List of detected tiles")

class ScanAndScoreResponse(BaseModel):
    inference_ms: float = Field(..., description="Inference processing duration in ms")
    detections: List[TileDetection] = Field(..., description="List of detected tiles with bounding boxes")
    scoring: ScoringResult = Field(..., description="Deterministic scoring engine result")
