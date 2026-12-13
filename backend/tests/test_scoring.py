import pytest
from app.services.scoring import scoring_engine
from app.models.tile import HandValidationStatus

def test_1_standard_win_basic_chicken_hand():
    # 4 Melds (Chow/Pung) + 1 Pair with mixed suits and 1/9 tiles
    tiles = [
        "1s", "2s", "3s",
        "1p", "2p", "3p",
        "7m", "8m", "9m",
        "9s", "9s", "9s",
        "west", "west"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert result.total_fan == 1
    assert any(item.name == "Tangan Menang Dasar (Chicken Hand)" for item in result.fan_breakdown)

def test_2_standard_win_with_kong():
    # 15 main tiles: 1 Kong (4 x red) + 3 Melds + 1 Pair
    tiles = [
        "red", "red", "red", "red",  # 1 Kong
        "1s", "2s", "3s",           # 1 Chow
        "4p", "5p", "6p",           # 1 Chow
        "7m", "8m", "9m",           # 1 Chow
        "east", "east"              # 1 Pair
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(meld.type == "kong" for meld in result.melds)
    # Fan: Pung/Kong Dragon Red (+1) = 1 Fan
    assert result.total_fan == 1
    assert any("Naga Merah" in item.name for item in result.fan_breakdown)

def test_3_full_flush_chinitsu():
    # All tiles in Bamboo (s) suit, no honors -> 6 Fan
    tiles = [
        "1s", "2s", "3s",
        "4s", "5s", "6s",
        "7s", "8s", "9s",
        "2s", "2s", "2s",
        "5s", "5s"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(item.name == "Full Flush (Chinitsu)" for item in result.fan_breakdown)
    assert result.total_fan >= 6

def test_4_half_flush_honitsu():
    # Tiles from Bamboo suit + Dragon honors -> 3 Fan (Half Flush) + Dragon Pung (+1) = 4 Fan
    tiles = [
        "1s", "2s", "3s",
        "4s", "5s", "6s",
        "7s", "8s", "9s",
        "red", "red", "red",
        "green", "green"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(item.name == "Half Flush (Honitsu)" for item in result.fan_breakdown)
    assert result.total_fan >= 4

def test_5_all_pungs_toitoi():
    # All 4 melds are Pungs + 1 Pair -> 2 Fan (Toitoi)
    tiles = [
        "2s", "2s", "2s",
        "4p", "4p", "4p",
        "6m", "6m", "6m",
        "8s", "8s", "8s",
        "5p", "5p"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(item.name == "All Pungs (Toitoi)" for item in result.fan_breakdown)
    assert result.total_fan >= 2

def test_6_all_simples_tanyao():
    # Tiles from 2-8 only, no 1/9/honors -> 1 Fan (Tanyao)
    tiles = [
        "2s", "3s", "4s",
        "3p", "4p", "5p",
        "5m", "6m", "7m",
        "4s", "5s", "6s",
        "8p", "8p"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(item.name == "All Simples (Tanyao)" for item in result.fan_breakdown)
    assert result.total_fan >= 1

def test_7_dragon_east_wind_and_flowers():
    # Dragon Red Pung (+1) + East Wind Pung (+1) + 2 Flower tiles (+2)
    tiles = [
        "red", "red", "red",
        "east", "east", "east",
        "2s", "3s", "4s",
        "5m", "6m", "7m",
        "8p", "8p",
        "f1", "s1" # 2 Bonus tiles
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert len(result.bonus_tiles) == 2
    assert any(item.name == "Ubin Bunga/Musim" for item in result.fan_breakdown)
    assert any("Naga Merah" in item.name for item in result.fan_breakdown)
    assert any("Angin Timur" in item.name for item in result.fan_breakdown)
    assert result.total_fan >= 4

def test_8_seven_pairs_chiitoitsu():
    # 7 pairs of identical tiles -> 4 Fan (Chiitoitsu)
    tiles = [
        "1s", "1s",
        "3s", "3s",
        "5p", "5p",
        "7p", "7p",
        "2m", "2m",
        "8m", "8m",
        "red", "red"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.VALID_WIN
    assert result.is_winning_hand is True
    assert any(item.name == "Seven Pairs (Chiitoitsu)" for item in result.fan_breakdown)
    assert result.total_fan >= 4

def test_9_invalid_hand_and_unknown_tile():
    # Random 14 tiles that do not form a winning combination
    invalid_tiles = [
        "1s", "2s", "4s",
        "1p", "3p", "5p",
        "2m", "4m", "6m",
        "east", "west", "red",
        "green", "white"
    ]
    result_invalid = scoring_engine.score_hand(invalid_tiles)
    assert result_invalid.status == HandValidationStatus.INVALID_COMBINATION
    assert result_invalid.is_winning_hand is False

    # Test unknown tile code
    unknown_tiles = ["1s", "2s", "3s", "invalid_tile_abc"]
    result_unknown = scoring_engine.score_hand(unknown_tiles)
    assert result_unknown.status == HandValidationStatus.INVALID_COMBINATION
    assert result_unknown.is_winning_hand is False
    assert "tidak dikenal" in result_unknown.summary_explanation

def test_10_incomplete_and_excess_tiles():
    # Incomplete hand without flowers (< 14 main tiles)
    result_inc = scoring_engine.score_hand(["1s", "2s", "3s"])
    assert result_inc.status == HandValidationStatus.INCOMPLETE_HAND
    assert result_inc.is_winning_hand is False

    # Incomplete hand with flower tile
    result_inc_flower = scoring_engine.score_hand(["1s", "2s", "3s", "f1"])
    assert result_inc_flower.status == HandValidationStatus.INCOMPLETE_HAND
    assert result_inc_flower.total_fan == 1

    # Excess tiles (> 18 main tiles)
    excess_tiles = ["1s", "2s", "3s", "4s", "5s", "6s", "7s", "8s", "9s", "1p", "2p", "3p", "4p", "5p", "6p", "7p", "8p", "9p", "east"]
    result_excess = scoring_engine.score_hand(excess_tiles)
    assert result_excess.status == HandValidationStatus.EXCESS_TILES
    assert result_excess.is_winning_hand is False

def test_11_physical_max_copies_exceeded():
    # 5 copies of 1s due to detection noise
    impossible_tiles = ["1s", "1s", "1s", "1s", "1s", "2s", "3s", "4s", "5s", "6s", "east", "east", "east", "red"]
    result = scoring_engine.score_hand(impossible_tiles)
    assert result.status == HandValidationStatus.INVALID_COMBINATION
    assert result.is_winning_hand is False
    assert "melebihi batas fisik" in result.summary_explanation

def test_12_partial_melds_and_beginner_hints():
    # < 14 ubin: 1 Chow (1s,2s,3s) + 1 Pung (east x3) + 1 Pair (red x2) + 2p,3p (peluang Chow) + 5m,7m (kanchan)
    tiles = [
        "1s", "2s", "3s",
        "east", "east", "east",
        "red", "red",
        "2p", "3p",
        "5m", "7m"
    ]
    result = scoring_engine.score_hand(tiles)
    assert result.status == HandValidationStatus.INCOMPLETE_HAND
    assert result.is_winning_hand is False
    assert result.total_fan == 0

    meld_types = {m.type for m in result.melds}
    assert "chow" in meld_types
    assert "pung" in meld_types
    assert "pair" in meld_types

    hint_items = [item for item in result.fan_breakdown if item.name == "Saran Kombinasi Pemula"]
    assert len(hint_items) == 1
    assert hint_items[0].fan == 0
    assert "Naga Merah" in hint_items[0].beginner_explanation
    assert "2p + 3p" in hint_items[0].beginner_explanation
    assert "5m + 7m" in hint_items[0].beginner_explanation
    assert "Saran pemula" in result.summary_explanation
