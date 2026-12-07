from typing import List, Dict, Tuple, Optional
from collections import Counter
from app.models.tile import (
    ScoringResult,
    HandValidationStatus,
    MeldGroup,
    FanBreakdownItem
)
from app.core.tile_taxonomy import TILE_TAXONOMY, get_tile_info

FLOWER_SEASON_CODES = {"f1", "f2", "f3", "f4", "s1", "s2", "s3", "s4"}
DRAGON_CODES = {"red", "green", "white"}
WIND_CODES = {"east", "south", "west", "north"}
HONOR_CODES = DRAGON_CODES | WIND_CODES

SUIT_MAP = {
    'p': 'dots',
    's': 'bamboo',
    'm': 'characters'
}

class MahjongScoringEngine:
    def score_hand(self, raw_tiles: List[str]) -> ScoringResult:
        cleaned_tiles = [t.strip().lower() for t in raw_tiles if t.strip()]

        bonus_tiles = [t for t in cleaned_tiles if t in FLOWER_SEASON_CODES]
        main_tiles = [t for t in cleaned_tiles if t not in FLOWER_SEASON_CODES]

        tile_counts = Counter(main_tiles)
        total_main_count = len(main_tiles)

        # Check tile count validity
        if total_main_count < 14:
            return ScoringResult(
                status=HandValidationStatus.INCOMPLETE_HAND,
                is_winning_hand=False,
                total_fan=len(bonus_tiles),
                melds=[],
                bonus_tiles=bonus_tiles,
                fan_breakdown=[
                    FanBreakdownItem(
                        name="Bunga Bonus",
                        fan=len(bonus_tiles),
                        beginner_explanation=f"Terdapat {len(bonus_tiles)} ubin bunga/musim bonus."
                    )
                ] if bonus_tiles else [],
                summary_explanation=f"Ubin utama belum lengkap ({total_main_count}/14 ubin). Tambahkan {14 - total_main_count} ubin lagi untuk membentuk kombinasi menang!"
            )

        if total_main_count > 18:
            return ScoringResult(
                status=HandValidationStatus.EXCESS_TILES,
                is_winning_hand=False,
                total_fan=0,
                melds=[],
                bonus_tiles=bonus_tiles,
                fan_breakdown=[],
                summary_explanation=f"Jumlah ubin melebihi batas ({total_main_count} ubin). Maksimal 14-18 ubin di meja."
            )

        # Try Seven Pairs check first if exactly 14 tiles
        seven_pairs_melds = self._try_seven_pairs(tile_counts)
        standard_melds = self._try_standard_hand(tile_counts)

        melds: Optional[List[MeldGroup]] = None
        is_seven_pairs = False

        if standard_melds is not None:
            melds = standard_melds
        elif seven_pairs_melds is not None:
            melds = seven_pairs_melds
            is_seven_pairs = True

        if melds is None:
            return ScoringResult(
                status=HandValidationStatus.INVALID_COMBINATION,
                is_winning_hand=False,
                total_fan=0,
                melds=[],
                bonus_tiles=bonus_tiles,
                fan_breakdown=[],
                summary_explanation="Susunan ubin tidak membentuk kombinasi menang yang sah (4 Melds + 1 Pasang atau 7 Pasang)."
            )

        # Calculate Fan items
        fan_items: List[FanBreakdownItem] = []

        # 1. Bonus Flowers & Seasons
        if bonus_tiles:
            fan_items.append(
                FanBreakdownItem(
                    name="Ubin Bunga/Musim",
                    fan=len(bonus_tiles),
                    beginner_explanation=f"Mendapatkan +{len(bonus_tiles)} Fan dari ubin bunga atau musim bonus."
                )
            )

        # 2. Seven Pairs pattern
        if is_seven_pairs:
            fan_items.append(
                FanBreakdownItem(
                    name="Seven Pairs (Chiitoitsu)",
                    fan=4,
                    beginner_explanation="Susunan unik yang terdiri dari 7 pasang ubin kembar."
                )
            )

        # 3. All Simples (Tanyao)
        if self._is_all_simples(main_tiles):
            fan_items.append(
                FanBreakdownItem(
                    name="All Simples (Tanyao)",
                    fan=1,
                    beginner_explanation="Seluruh ubin terdiri dari angka 2 hingga 8 tanpa ubin 1, 9, Naga, atau Angin."
                )
            )

        # 4. All Pungs (Toitoi)
        if not is_seven_pairs and self._is_all_pungs(melds):
            fan_items.append(
                FanBreakdownItem(
                    name="All Pungs (Toitoi)",
                    fan=2,
                    beginner_explanation="Seluruh 4 kombinasi utamamu terdiri dari ubin kembar (Pung/Kong)."
                )
            )

        # 5. Flush patterns (Honitsu & Chinitsu)
        suits_present = self._get_suits_present(main_tiles)
        has_honors = any(t in HONOR_CODES for t in main_tiles)
        num_number_suits = len([s for s in suits_present if s in ('dots', 'bamboo', 'characters')])

        if num_number_suits == 1 and not has_honors:
            fan_items.append(
                FanBreakdownItem(
                    name="Full Flush (Chinitsu)",
                    fan=6,
                    beginner_explanation="Seluruh ubin di tangan berasal dari satu jenis suit yang sama tanpa ubin kehormatan."
                )
            )
        elif num_number_suits == 1 and has_honors:
            fan_items.append(
                FanBreakdownItem(
                    name="Half Flush (Honitsu)",
                    fan=3,
                    beginner_explanation="Ubin terdiri dari satu jenis suit ditambah ubin Naga atau Angin."
                )
            )

        # 6. Dragon Pungs
        for dragon in DRAGON_CODES:
            if tile_counts[dragon] >= 3:
                info = get_tile_info(dragon)
                fan_items.append(
                    FanBreakdownItem(
                        name=f"Pung {info['name_id']}",
                        fan=1,
                        beginner_explanation=f"Kombinasi 3 ubin {info['name_id']} memberikan +1 Fan."
                    )
                )

        # 7. Seat/Prevailing Wind (East wind default)
        if tile_counts["east"] >= 3:
            fan_items.append(
                FanBreakdownItem(
                    name="Pung Angin Timur",
                    fan=1,
                    beginner_explanation="Kombinasi 3 ubin Angin Timur memberikan +1 Fan."
                )
            )

        # 8. Basic Win (Chicken Hand) if no pattern applied except flowers
        base_pattern_fan = sum(item.fan for item in fan_items if item.name != "Ubin Bunga/Musim")
        if base_pattern_fan == 0:
            fan_items.append(
                FanBreakdownItem(
                    name="Tangan Menang Dasar (Chicken Hand)",
                    fan=1,
                    beginner_explanation="Tangan memenuhi syarat 4 kombinasi + 1 pasang ubin yang sah."
                )
            )

        total_fan = sum(item.fan for item in fan_items)

        # Include bonus melds for UI rendering
        all_melds = list(melds)
        if bonus_tiles:
            all_melds.append(MeldGroup(type="bonus", tiles=bonus_tiles))

        return ScoringResult(
            status=HandValidationStatus.VALID_WIN,
            is_winning_hand=True,
            total_fan=total_fan,
            melds=all_melds,
            bonus_tiles=bonus_tiles,
            fan_breakdown=fan_items,
            summary_explanation=f"Selamat! Tangan menang yang valid! Total nilai: {total_fan} Fan."
        )

    def _try_seven_pairs(self, counts: Counter) -> Optional[List[MeldGroup]]:
        total_tiles = sum(counts.values())
        if total_tiles != 14:
            return None

        pairs: List[str] = []
        for tile, count in counts.items():
            if count == 2:
                pairs.append(tile)
            elif count == 4:
                pairs.append(tile)
                pairs.append(tile)
            else:
                return None

        if len(pairs) == 7:
            return [MeldGroup(type="pair", tiles=[t, t]) for t in pairs]
        return None

    def _try_standard_hand(self, counts: Counter) -> Optional[List[MeldGroup]]:
        unique_tiles = list(counts.keys())

        # Try every possible candidate pair
        for pair_tile in unique_tiles:
            if counts[pair_tile] >= 2:
                work_counts = Counter(counts)
                work_counts[pair_tile] -= 2
                if work_counts[pair_tile] == 0:
                    del work_counts[pair_tile]

                melds: List[MeldGroup] = []
                if self._backtrack_melds(work_counts, melds):
                    melds.append(MeldGroup(type="pair", tiles=[pair_tile, pair_tile]))
                    return melds
        return None

    def _backtrack_melds(self, counts: Counter, melds: List[MeldGroup]) -> bool:
        remaining_count = sum(counts.values())
        if remaining_count == 0:
            return True

        # Pick the first tile code
        sorted_tiles = sorted(counts.keys())
        tile = sorted_tiles[0]

        # 1. Try Pung / Kong triplet
        if counts[tile] >= 3:
            counts[tile] -= 3
            if counts[tile] == 0:
                del counts[tile]

            melds.append(MeldGroup(type="pung", tiles=[tile, tile, tile]))
            if self._backtrack_melds(counts, melds):
                return True

            # Backtrack
            melds.pop()
            counts[tile] += 3

        # 2. Try Chow (sequence of 3 consecutive suited tiles)
        if tile[0].isdigit() and len(tile) == 2:
            num = int(tile[0])
            suit_char = tile[1]
            if num <= 7:
                t2 = f"{num + 1}{suit_char}"
                t3 = f"{num + 2}{suit_char}"
                if counts.get(t2, 0) > 0 and counts.get(t3, 0) > 0:
                    for t in (tile, t2, t3):
                        counts[t] -= 1
                        if counts[t] == 0:
                            del counts[t]

                    melds.append(MeldGroup(type="chow", tiles=[tile, t2, t3]))
                    if self._backtrack_melds(counts, melds):
                        return True

                    # Backtrack
                    melds.pop()
                    for t in (tile, t2, t3):
                        counts[t] += 1

        return False

    def _is_all_simples(self, tiles: List[str]) -> bool:
        for t in tiles:
            if t in HONOR_CODES:
                return False
            if t[0] in ('1', '9'):
                return False
        return True

    def _is_all_pungs(self, melds: List[MeldGroup]) -> bool:
        for meld in melds:
            if meld.type not in ("pung", "kong", "pair"):
                return False
        return True

    def _get_suits_present(self, tiles: List[str]) -> List[str]:
        suits = set()
        for t in tiles:
            info = get_tile_info(t)
            suits.add(info["suit"])
        return list(suits)

scoring_engine = MahjongScoringEngine()
