from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity
from app.services.image_similarity import image_similarity_score

def calculate_text_score(item_a, item_b) -> float:
    text_a = f"{item_a.name} {item_a.description or ''}"
    text_b = f"{item_b.name} {item_b.description or ''}"
    try:
        vec = TfidfVectorizer().fit_transform([text_a, text_b])
        return round(float(cosine_similarity(vec[0], vec[1])[0][0]), 3)
    except Exception:
        return 0.0

def calculate_score(item_a, item_b) -> dict:
    text = calculate_text_score(item_a, item_b)

    if item_a.image_url and item_b.image_url:
        img = image_similarity_score(item_a.image_url, item_b.image_url)
        total = round(0.5 * text + 0.5 * img, 3)
    else:
        img = 0.0
        total = text

    return {
        "text_score":  text,
        "image_score": img,
        "total":       total
    }