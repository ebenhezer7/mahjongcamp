from typing import Dict, Any

TILE_TAXONOMY: Dict[str, Dict[str, str]] = {
    # Dots (Tong)
    "1p": {"code": "1p", "suit": "dots", "name_id": "1 Tong (Dots)", "short_label": "1P", "unicode_symbol": "🀙"},
    "2p": {"code": "2p", "suit": "dots", "name_id": "2 Tong (Dots)", "short_label": "2P", "unicode_symbol": "🀚"},
    "3p": {"code": "3p", "suit": "dots", "name_id": "3 Tong (Dots)", "short_label": "3P", "unicode_symbol": "🀛"},
    "4p": {"code": "4p", "suit": "dots", "name_id": "4 Tong (Dots)", "short_label": "4P", "unicode_symbol": "🀜"},
    "5p": {"code": "5p", "suit": "dots", "name_id": "5 Tong (Dots)", "short_label": "5P", "unicode_symbol": "🀝"},
    "6p": {"code": "6p", "suit": "dots", "name_id": "6 Tong (Dots)", "short_label": "6P", "unicode_symbol": "🀞"},
    "7p": {"code": "7p", "suit": "dots", "name_id": "7 Tong (Dots)", "short_label": "7P", "unicode_symbol": "🀟"},
    "8p": {"code": "8p", "suit": "dots", "name_id": "8 Tong (Dots)", "short_label": "8P", "unicode_symbol": "🀠"},
    "9p": {"code": "9p", "suit": "dots", "name_id": "9 Tong (Dots)", "short_label": "9P", "unicode_symbol": "🀡"},

    # Bamboo (Suo)
    "1s": {"code": "1s", "suit": "bamboo", "name_id": "1 Bambu (Bamboo)", "short_label": "1S", "unicode_symbol": "🀐"},
    "2s": {"code": "2s", "suit": "bamboo", "name_id": "2 Bambu (Bamboo)", "short_label": "2S", "unicode_symbol": "🀑"},
    "3s": {"code": "3s", "suit": "bamboo", "name_id": "3 Bambu (Bamboo)", "short_label": "3S", "unicode_symbol": "🀒"},
    "4s": {"code": "4s", "suit": "bamboo", "name_id": "4 Bambu (Bamboo)", "short_label": "4S", "unicode_symbol": "🀓"},
    "5s": {"code": "5s", "suit": "bamboo", "name_id": "5 Bambu (Bamboo)", "short_label": "5S", "unicode_symbol": "🀔"},
    "6s": {"code": "6s", "suit": "bamboo", "name_id": "6 Bambu (Bamboo)", "short_label": "6S", "unicode_symbol": "🀕"},
    "7s": {"code": "7s", "suit": "bamboo", "name_id": "7 Bambu (Bamboo)", "short_label": "7S", "unicode_symbol": "🀖"},
    "8s": {"code": "8s", "suit": "bamboo", "name_id": "8 Bambu (Bamboo)", "short_label": "8S", "unicode_symbol": "🀗"},
    "9s": {"code": "9s", "suit": "bamboo", "name_id": "9 Bambu (Bamboo)", "short_label": "9S", "unicode_symbol": "🀘"},

    # Characters (Wan)
    "1m": {"code": "1m", "suit": "characters", "name_id": "1 Karakter (Wan)", "short_label": "1M", "unicode_symbol": "🀇"},
    "2m": {"code": "2m", "suit": "characters", "name_id": "2 Karakter (Wan)", "short_label": "2M", "unicode_symbol": "🀈"},
    "3m": {"code": "3m", "suit": "characters", "name_id": "3 Karakter (Wan)", "short_label": "3M", "unicode_symbol": "🀉"},
    "4m": {"code": "4m", "suit": "characters", "name_id": "4 Karakter (Wan)", "short_label": "4M", "unicode_symbol": "🀊"},
    "5m": {"code": "5m", "suit": "characters", "name_id": "5 Karakter (Wan)", "short_label": "5M", "unicode_symbol": "🀋"},
    "6m": {"code": "6m", "suit": "characters", "name_id": "6 Karakter (Wan)", "short_label": "6M", "unicode_symbol": "🀌"},
    "7m": {"code": "7m", "suit": "characters", "name_id": "7 Karakter (Wan)", "short_label": "7M", "unicode_symbol": "🀍"},
    "8m": {"code": "8m", "suit": "characters", "name_id": "8 Karakter (Wan)", "short_label": "8M", "unicode_symbol": "🀎"},
    "9m": {"code": "9m", "suit": "characters", "name_id": "9 Karakter (Wan)", "short_label": "9M", "unicode_symbol": "🀏"},

    # Winds
    "east": {"code": "east", "suit": "winds", "name_id": "Angin Timur", "short_label": "E", "unicode_symbol": "🀀"},
    "south": {"code": "south", "suit": "winds", "name_id": "Angin Selatan", "short_label": "S", "unicode_symbol": "🀁"},
    "west": {"code": "west", "suit": "winds", "name_id": "Angin Barat", "short_label": "W", "unicode_symbol": "🀂"},
    "north": {"code": "north", "suit": "winds", "name_id": "Angin Utara", "short_label": "N", "unicode_symbol": "🀃"},

    # Dragons
    "red": {"code": "red", "suit": "dragons", "name_id": "Naga Merah", "short_label": "RD", "unicode_symbol": "🀄"},
    "green": {"code": "green", "suit": "dragons", "name_id": "Naga Hijau", "short_label": "GD", "unicode_symbol": "🀅"},
    "white": {"code": "white", "suit": "dragons", "name_id": "Naga Putih", "short_label": "WD", "unicode_symbol": "🀆"},

    # Flowers & Seasons
    "f1": {"code": "f1", "suit": "flowers", "name_id": "Bunga 1 (Plum)", "short_label": "F1", "unicode_symbol": "🀢"},
    "f2": {"code": "f2", "suit": "flowers", "name_id": "Bunga 2 (Orchid)", "short_label": "F2", "unicode_symbol": "🀣"},
    "f3": {"code": "f3", "suit": "flowers", "name_id": "Bunga 3 (Chrysanthemum)", "short_label": "F3", "unicode_symbol": "🀤"},
    "f4": {"code": "f4", "suit": "flowers", "name_id": "Bunga 4 (Bamboo Flower)", "short_label": "F4", "unicode_symbol": "🀥"},
    "s1": {"code": "s1", "suit": "seasons", "name_id": "Musim 1 (Spring)", "short_label": "S1", "unicode_symbol": "🀦"},
    "s2": {"code": "s2", "suit": "seasons", "name_id": "Musim 2 (Summer)", "short_label": "S2", "unicode_symbol": "🀧"},
    "s3": {"code": "s3", "suit": "seasons", "name_id": "Musim 3 (Autumn)", "short_label": "S3", "unicode_symbol": "🀨"},
    "s4": {"code": "s4", "suit": "seasons", "name_id": "Musim 4 (Winter)", "short_label": "S4", "unicode_symbol": "🀩"},
}

def get_tile_info(code: str) -> Dict[str, str]:
    cleaned = code.strip().lower()
    if cleaned in TILE_TAXONOMY:
        return TILE_TAXONOMY[cleaned]
    return {
        "code": cleaned,
        "suit": "unknown",
        "name_id": f"Ubin {cleaned.upper()}",
        "short_label": cleaned.upper(),
        "unicode_symbol": "🀫",
    }
