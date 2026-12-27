import io
from functools import lru_cache

from PIL import Image, UnidentifiedImageError

from config import MODEL_PATH

IMAGE_SIZE = 224
CLASS_LABELS = ["muscular", "healthy", "fat"]
GENDER_VALUES = {"Female": 0.0, "Male": 1.0}


class VisionUnavailable(Exception):
    """The model file or PyTorch is not installed."""


class InvalidImage(Exception):
    """The uploaded file is not a readable image."""


@lru_cache(maxsize=1)
def _load_model():
    # Loaded on first use, so the backend also starts without PyTorch or the model file
    if not MODEL_PATH.is_file():
        raise VisionUnavailable("Photo analysis is unavailable: the model file is not installed on this server.")
    try:
        import torch
        import torch.nn as nn
        from torchvision import models, transforms
    except ImportError:
        raise VisionUnavailable("Photo analysis is unavailable: PyTorch is not installed on this server.")

    class ResNetWithGender(nn.Module):
        def __init__(self):
            super().__init__()
            self.resnet = models.resnet18()
            self.resnet.fc = nn.Identity()
            self.final = nn.Sequential(
                nn.Linear(513, 128),
                nn.ReLU(),
                nn.Dropout(p=0.2),
                nn.Linear(128, 3),
            )

        def forward(self, x, gender):
            x = self.resnet(x)
            x = torch.cat([x, gender], dim=1)
            return self.final(x)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model = ResNetWithGender()
    model.load_state_dict(torch.load(MODEL_PATH, map_location=device, weights_only=True))
    model.to(device).eval()

    transform = transforms.Compose([
        transforms.Resize((IMAGE_SIZE, IMAGE_SIZE)),
        transforms.ToTensor(),
        transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225]),
    ])
    return torch, device, model, transform


def open_image(contents: bytes) -> Image.Image:
    try:
        image = Image.open(io.BytesIO(contents))
        image.load()
        return image
    except (UnidentifiedImageError, OSError, SyntaxError, Image.DecompressionBombError):
        raise InvalidImage("The uploaded file is not a valid image.")


def predict_image(contents: bytes, gender: str) -> dict[str, str]:
    torch, device, model, transform = _load_model()
    image = open_image(contents).convert("RGB")
    input_tensor = transform(image).unsqueeze(0).to(device)
    gender_tensor = torch.tensor([[GENDER_VALUES[gender]]], dtype=torch.float32).to(device)

    with torch.no_grad():
        output = model(input_tensor, gender_tensor)
        probs = torch.softmax(output[0], dim=0).cpu().tolist()

    return {label: f"{prob * 100:.2f}" for label, prob in zip(CLASS_LABELS, probs)}
