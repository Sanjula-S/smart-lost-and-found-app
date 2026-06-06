import numpy as np
from PIL import Image
import os

_model = None
_processor = None

def _load_model():
    global _model, _processor
    if _model is None:
        from transformers import CLIPModel, CLIPProcessor
        print("Loading CLIP model...")
        _model = CLIPModel.from_pretrained("openai/clip-vit-base-patch32")
        _processor = CLIPProcessor.from_pretrained("openai/clip-vit-base-patch32")
        print("CLIP ready.")
    return _model, _processor

def get_embedding(image_path: str):
    if not image_path or not os.path.exists(image_path):
        print(f"File not found: {image_path}")
        return None
    try:
        import torch
        model, processor = _load_model()
        image = Image.open(image_path).convert("RGB")
        inputs = processor(images=image, return_tensors="pt")

        with torch.no_grad():
            # ✅ vision_model gives us the pooled output directly as a tensor
            outputs = model.vision_model(**inputs)
            # pooler_output is shape [1, 768] — a plain tensor
            pooled = outputs.pooler_output          
            # project to CLIP embedding space [1, 512]
            features = model.visual_projection(pooled)
            # normalize
            features = features / features.norm(p=2, dim=-1, keepdim=True)

        return features.squeeze().cpu().numpy()

    except Exception as e:
        print(f"Embedding error: {e}")
        return None

def image_similarity_score(path_a: str, path_b: str) -> float:
    emb_a = get_embedding(path_a)
    emb_b = get_embedding(path_b)
    if emb_a is None or emb_b is None:
        return 0.0
    score = float(np.dot(emb_a, emb_b))
    return round(float(np.clip(score, 0.0, 1.0)), 3)