import os
import shutil
import argparse
from pathlib import Path

def train_and_export_model(
    data_yaml: str,
    epochs: int,
    imgsz: int,
    base_model: str,
    output_dir: str
) -> None:
    from ultralytics import YOLO

    print(f"Initializing YOLO training with base model: {base_model}")
    model = YOLO(base_model)

    print(f"Starting training on dataset: {data_yaml} ({epochs} epochs, imgsz={imgsz})...")
    # Custom augmentation configuration for mahjong table setups
    train_results = model.train(
        data=data_yaml,
        epochs=epochs,
        imgsz=imgsz,
        degrees=15.0,        # Light rotation for angled tiles on table
        hsv_h=0.015,         # Hue variation
        hsv_s=0.7,           # Saturation variation for lighting
        hsv_v=0.4,           # Brightness variation for table shadows
        scale=0.5,           # Scale jittering
        translate=0.1,       # Shift jittering
        fliplr=0.0,          # Do NOT flip horizontally (tile symbols are directional)
        project="runs/detect",
        name="mahjong_yolo_run",
        exist_ok=True
    )

    print("Exporting trained model to PyTorch (.pt) and TFLite (.tflite)...")
    # Export to PyTorch model weights
    exported_pt_path = Path("runs/detect/mahjong_yolo_run/weights/best.pt")

    # Export to TFLite format
    tflite_result = model.export(format="tflite", imgsz=imgsz)

    target_path = Path(output_dir)
    target_path.mkdir(parents=True, exist_ok=True)

    if exported_pt_path.exists():
        destination_pt = target_path / "mahjong_yolo.pt"
        shutil.copy(exported_pt_path, destination_pt)
        print(f"Successfully copied PyTorch weights to: {destination_pt}")

    if tflite_result and Path(tflite_result).exists():
        destination_tflite = target_path / "mahjong_yolo.tflite"
        shutil.copy(Path(tflite_result), destination_tflite)
        print(f"Successfully copied TFLite model to: {destination_tflite}")

    print("Training and export workflow completed successfully.")

def main() -> None:
    parser = argparse.ArgumentParser(
        description="Train YOLO model for Mahjong tile detection and export to PyTorch & TFLite."
    )
    parser.add_argument(
        "--data",
        type=str,
        default="data.yaml",
        help="Path to YOLO dataset configuration data.yaml file"
    )
    parser.add_argument(
        "--epochs",
        type=int,
        default=50,
        help="Number of training epochs"
    )
    parser.add_argument(
        "--imgsz",
        type=int,
        default=640,
        help="Training image size in pixels"
    )
    parser.add_argument(
        "--model",
        type=str,
        default="yolo11n.pt",
        help="Base YOLO pretrained model (e.g. yolo11n.pt, yolov8n.pt)"
    )
    parser.add_argument(
        "--output-dir",
        type=str,
        default="mobile/assets/models/",
        help="Output target directory for exported model files"
    )

    args = parser.parse_args()
    train_and_export_model(
        data_yaml=args.data,
        epochs=args.epochs,
        imgsz=args.imgsz,
        base_model=args.model,
        output_dir=args.output_dir
    )

if __name__ == "__main__":
    main()
