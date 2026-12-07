from fastapi import APIRouter, File, UploadFile, HTTPException
from app.models.tile import (
    DetectionResponse,
    ScoreRequest,
    ScoringResult,
    ScanAndScoreResponse
)
from app.services.inference import detector_service
from app.services.scoring import scoring_engine

router = APIRouter()

@router.post("/detect", response_model=DetectionResponse, summary="Detect Mahjong tiles in uploaded image")
async def detect_tiles(file: UploadFile = File(...)):
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="File uploaded must be an image")

    contents = await file.read()
    try:
        detections, inference_ms = detector_service.detect_tiles(contents)
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))

    return DetectionResponse(
        inference_ms=inference_ms,
        detections=detections
    )

@router.post("/score", response_model=ScoringResult, summary="Score a list of Mahjong tile codes")
async def score_hand(request: ScoreRequest):
    result = scoring_engine.score_hand(request.tiles)
    return result

@router.post("/scan-and-score", response_model=ScanAndScoreResponse, summary="Detect and score Mahjong tiles in uploaded image")
async def scan_and_score(file: UploadFile = File(...)):
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="File uploaded must be an image")

    contents = await file.read()
    try:
        detections, inference_ms = detector_service.detect_tiles(contents)
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))

    tile_codes = [d.code for d in detections]
    scoring_res = scoring_engine.score_hand(tile_codes)

    return ScanAndScoreResponse(
        inference_ms=inference_ms,
        detections=detections,
        scoring=scoring_res
    )
