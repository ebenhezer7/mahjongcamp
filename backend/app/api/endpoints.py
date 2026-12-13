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

def validate_image_content_type(file: UploadFile) -> None:
    if file.content_type:
        ct = file.content_type.split(";")[0].lower().strip()
        if not (ct.startswith("image/") or ct == "application/octet-stream"):
            raise HTTPException(status_code=400, detail="File uploaded must be an image")

@router.post("/detect", response_model=DetectionResponse, summary="Detect Mahjong tiles in uploaded image")
async def detect_tiles(file: UploadFile = File(...)):
    validate_image_content_type(file)

    contents = await file.read()
    try:
        detections, inference_ms = detector_service.detect_tiles(contents)
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))
    except RuntimeError as re:
        raise HTTPException(status_code=503, detail=str(re))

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
    validate_image_content_type(file)

    contents = await file.read()
    try:
        detections, inference_ms = detector_service.detect_tiles(contents)
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))
    except RuntimeError as re:
        raise HTTPException(status_code=503, detail=str(re))

    tile_codes = [d.code for d in detections]
    scoring_res = scoring_engine.score_hand(tile_codes)

    return ScanAndScoreResponse(
        inference_ms=inference_ms,
        detections=detections,
        scoring=scoring_res
    )
