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

class MahjongScoringEngine:
    def score_hand(self, raw_tiles: List[str]) -> ScoringResult:
        cleaned_tiles = [t.strip().lower() for t in raw_tiles if t.strip()]

        # 1. Validate taxonomy codes
        valid_taxonomy_codes = set(TILE_TAXONOMY.keys())
        unknown_tiles = [t for t in cleaned_tiles if t not in valid_taxonomy_codes]
        if unknown_tiles:
            return ScoringResult(
                status=HandValidationStatus.INVALID_COMBINATION,
                is_winning_hand=False,
                total_fan=0,
                melds=[],
                bonus_tiles=[],
                fan_breakdown=[],
                summary_explanation=f"Terdapat kode ubin yang tidak dikenal dalam taksonomi: {', '.join(unknown_tiles)}."
            )

        # 2. Extract bonus flower/season tiles
        bonus_tiles = [t for t in cleaned_tiles if t in FLOWER_SEASON_CODES]
        main_tiles = [t for t in cleaned_tiles if t not in FLOWER_SEASON_CODES]

        all_tile_counts = Counter(cleaned_tiles)
        excessive_tiles = [f"{code} ({count}x)" for code, count in all_tile_counts.items() if count > 4]
        if excessive_tiles:
            return ScoringResult(
                status=HandValidationStatus.INVALID_COMBINATION,
                is_winning_hand=False,
                total_fan=0,
                melds=[],
                bonus_tiles=bonus_tiles,
                fan_breakdown=[],
                summary_explanation=f"Deteksi ubin melebihi batas fisik set Mahjong (maksimal 4 ubin identik): {', '.join(excessive_tiles)}."
            )

        tile_counts = Counter(main_tiles)
        total_main_count = len(main_tiles)

        # 3. Check tile count boundaries
        if total_main_count < 14:
            partial_melds, hints = self._extract_partial_melds_and_hints(tile_counts)
            if bonus_tiles:
                partial_melds.append(MeldGroup(type="bonus", tiles=bonus_tiles))

            fan_items: List[FanBreakdownItem] = []
            if bonus_tiles:
                fan_items.append(
                    FanBreakdownItem(
                        name="Ubin Bunga/Musim",
                        fan=len(bonus_tiles),
                        beginner_explanation=f"Mendapatkan +{len(bonus_tiles)} Fan dari ubin bunga atau musim bonus."
                    )
                )
            if hints:
                fan_items.append(
                    FanBreakdownItem(
                        name="Saran Kombinasi Pemula",
                        fan=0,
                        beginner_explanation=" • ".join(hints)
                    )
                )

            summary = f"Ubin utama belum lengkap ({total_main_count}/14 ubin)."
            if hints:
                summary += f" Saran pemula: {'; '.join(hints[:3])}."
            else:
                summary += f" Tambahkan {14 - total_main_count} ubin lagi untuk membentuk kombinasi menang!"

            return ScoringResult(
                status=HandValidationStatus.INCOMPLETE_HAND,
                is_winning_hand=False,
                total_fan=len(bonus_tiles),
                melds=partial_melds,
                bonus_tiles=bonus_tiles,
                fan_breakdown=fan_items,
                summary_explanation=summary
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

        # 4. Try Seven Pairs check first (strictly 14 main tiles)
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
            partial_melds, hints = self._extract_partial_melds_and_hints(tile_counts)
            if bonus_tiles:
                partial_melds.append(MeldGroup(type="bonus", tiles=bonus_tiles))

            fan_items = []
            if bonus_tiles:
                fan_items.append(
                    FanBreakdownItem(
                        name="Ubin Bunga/Musim",
                        fan=len(bonus_tiles),
                        beginner_explanation=f"Mendapatkan +{len(bonus_tiles)} Fan dari ubin bunga atau musim bonus."
                    )
                )
            if hints:
                fan_items.append(
                    FanBreakdownItem(
                        name="Saran Kombinasi Pemula",
                        fan=0,
                        beginner_explanation=" • ".join(hints)
                    )
                )

            summary = "Susunan ubin belum membentuk kombinasi menang yang sah (4 Melds + 1 Pasang atau 7 Pasang)."
            if hints:
                summary += f" Saran pemula: {'; '.join(hints[:3])}."

            return ScoringResult(
                status=HandValidationStatus.INVALID_COMBINATION,
                is_winning_hand=False,
                total_fan=len(bonus_tiles),
                melds=partial_melds,
                bonus_tiles=bonus_tiles,
                fan_breakdown=fan_items,
                summary_explanation=summary
            )

        # 5. Calculate Fan items
        fan_items: List[FanBreakdownItem] = []

        # A. Bonus Flowers & Seasons
        if bonus_tiles:
            fan_items.append(
                FanBreakdownItem(
                    name="Ubin Bunga/Musim",
                    fan=len(bonus_tiles),
                    beginner_explanation=f"Mendapatkan +{len(bonus_tiles)} Fan dari ubin bunga atau musim bonus."
                )
            )

        # B. Seven Pairs pattern
        if is_seven_pairs:
            fan_items.append(
                FanBreakdownItem(
                    name="Seven Pairs (Chiitoitsu)",
                    fan=4,
                    beginner_explanation="Susunan unik yang terdiri dari 7 pasang ubin kembar."
                )
            )

        # C. All Simples (Tanyao)
        if self._is_all_simples(main_tiles):
            fan_items.append(
                FanBreakdownItem(
                    name="All Simples (Tanyao)",
                    fan=1,
                    beginner_explanation="Seluruh ubin terdiri dari angka 2 hingga 8 tanpa ubin 1, 9, Naga, atau Angin."
                )
            )

        # D. All Pungs (Toitoi)
        if not is_seven_pairs and self._is_all_pungs(melds):
            fan_items.append(
                FanBreakdownItem(
                    name="All Pungs (Toitoi)",
                    fan=2,
                    beginner_explanation="Seluruh 4 kombinasi utamamu terdiri dari ubin kembar (Pung/Kong)."
                )
            )

        # E. Flush patterns (Honitsu & Chinitsu)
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

        # F. Dragon Pung/Kong
        for dragon in DRAGON_CODES:
            if tile_counts[dragon] >= 3:
                info = get_tile_info(dragon)
                fan_items.append(
                    FanBreakdownItem(
                        name=f"Pung/Kong {info['name_id']}",
                        fan=1,
                        beginner_explanation=f"Kombinasi 3 atau 4 ubin {info['name_id']} memberikan +1 Fan."
                    )
                )

        # G. Seat/Prevailing Wind (East wind default)
        if tile_counts["east"] >= 3:
            fan_items.append(
                FanBreakdownItem(
                    name="Pung/Kong Angin Timur",
                    fan=1,
                    beginner_explanation="Kombinasi 3 atau 4 ubin Angin Timur memberikan +1 Fan."
                )
            )

        # H. Basic Win (Chicken Hand) if no pattern applied except flowers
        base_pattern_fan = sum(item.fan for item in fan_items if item.name != "Ubin Bunga/Musim")
        if base_pattern_fan == 0:
            fan_items.append(
                FanBreakdownItem(
                    name="Tangan Menang Dasar (Chicken Hand)",
                    fan=1,
                    beginner_explanation="Tangan memenuhi syarat 4 kombinasi (Chow/Pung/Kong) + 1 pasang ubin yang sah."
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

    def _extract_partial_melds_and_hints(
        self, tile_counts: Counter
    ) -> Tuple[List[MeldGroup], List[str]]:
        """
        Ekstrak kombinasi parsial yang sudah terbentuk (kong, pung, chow, pair)
        dan deteksi peluang pasangan/urutan untuk saran pemula.
        """
        if not tile_counts:
            return [], []

        sorted_keys = sorted(tile_counts.keys())
        best_melds, remaining = self._find_best_partial_melds(Counter(tile_counts), sorted_keys, 0)

        melds: List[MeldGroup] = list(best_melds)
        hints: List[str] = []

        # Ekstrak pasangan identik (pair) dari sisa ubin yang belum masuk meld 3/4 ubin
        for tile in sorted(remaining.keys()):
            while remaining[tile] >= 2:
                melds.append(MeldGroup(type="pair", tiles=[tile, tile]))
                remaining[tile] -= 2
                info = get_tile_info(tile)
                hints.append(
                    f"Sepasang {info['name_id']} ({tile}): butuh 1 lagi untuk jadi Pung"
                )

        # Deteksi peluang urutan (hampir Chow) dari sisa ubin tunggal per suit
        suited_ranks: Dict[str, List[int]] = {"p": [], "s": [], "m": []}
        for tile, count in remaining.items():
            if count > 0 and len(tile) == 2 and tile[0].isdigit() and tile[1] in suited_ranks:
                suited_ranks[tile[1]].append(int(tile[0]))

        for suit, ranks in suited_ranks.items():
            ranks.sort()
            used_indices = set()
            for i, r in enumerate(ranks):
                if i in used_indices:
                    continue
                # Cek 2 ubin berurutan (r, r+1)
                next_idx = next(
                    (j for j in range(i + 1, len(ranks)) if j not in used_indices and ranks[j] == r + 1),
                    None
                )
                if next_idx is not None:
                    used_indices.add(i)
                    used_indices.add(next_idx)
                    t1 = f"{r}{suit}"
                    t2 = f"{r + 1}{suit}"
                    if r == 1:
                        hints.append(f"Pasangkan {t1} + {t2}: butuh 3{suit} untuk jadi Chow")
                    elif r == 8:
                        hints.append(f"Pasangkan {t1} + {t2}: butuh 7{suit} untuk jadi Chow")
                    else:
                        hints.append(
                            f"Pasangkan {t1} + {t2}: butuh {r - 1}{suit} atau {r + 2}{suit} untuk jadi Chow"
                        )
                    continue

                # Cek 2 ubin berjarak 1 angka (r, r+2 -> kanchan)
                gap_idx = next(
                    (j for j in range(i + 1, len(ranks)) if j not in used_indices and ranks[j] == r + 2),
                    None
                )
                if gap_idx is not None:
                    used_indices.add(i)
                    used_indices.add(gap_idx)
                    t1 = f"{r}{suit}"
                    t2 = f"{r + 2}{suit}"
                    hints.append(
                        f"Pasangkan {t1} + {t2}: butuh {r + 1}{suit} untuk jadi Chow"
                    )

        return melds, hints

    def _find_best_partial_melds(
        self, counts: Counter, sorted_keys: List[str], idx: int
    ) -> Tuple[List[MeldGroup], Counter]:
        while idx < len(sorted_keys) and counts[sorted_keys[idx]] <= 0:
            idx += 1

        if idx >= len(sorted_keys):
            return [], Counter(counts)

        tile = sorted_keys[idx]
        best_melds: List[MeldGroup] = []
        best_rem = Counter(counts)
        best_score = (0, 0)  # (total tiles used in melds, number of melds)

        def consider_candidate(cand_melds: List[MeldGroup], cand_rem: Counter) -> None:
            nonlocal best_melds, best_rem, best_score
            tiles_used = sum(len(m.tiles) for m in cand_melds)
            score = (tiles_used, len(cand_melds))
            if score > best_score:
                best_score = score
                best_melds = cand_melds
                best_rem = cand_rem

        # Opsi 1: Kong (4 identik)
        if counts[tile] >= 4:
            counts[tile] -= 4
            sub_melds, sub_rem = self._find_best_partial_melds(counts, sorted_keys, idx)
            consider_candidate([MeldGroup(type="kong", tiles=[tile, tile, tile, tile])] + sub_melds, sub_rem)
            counts[tile] += 4

        # Opsi 2: Pung (3 identik)
        if counts[tile] >= 3:
            counts[tile] -= 3
            sub_melds, sub_rem = self._find_best_partial_melds(counts, sorted_keys, idx)
            consider_candidate([MeldGroup(type="pung", tiles=[tile, tile, tile])] + sub_melds, sub_rem)
            counts[tile] += 3

        # Opsi 3: Chow (3 berurutan)
        if len(tile) == 2 and tile[0].isdigit():
            num = int(tile[0])
            suit_char = tile[1]
            if num <= 7:
                t2 = f"{num + 1}{suit_char}"
                t3 = f"{num + 2}{suit_char}"
                if counts.get(t2, 0) > 0 and counts.get(t3, 0) > 0:
                    counts[tile] -= 1
                    counts[t2] -= 1
                    counts[t3] -= 1
                    sub_melds, sub_rem = self._find_best_partial_melds(counts, sorted_keys, idx)
                    consider_candidate([MeldGroup(type="chow", tiles=[tile, t2, t3])] + sub_melds, sub_rem)
                    counts[tile] += 1
                    counts[t2] += 1
                    counts[t3] += 1

        # Opsi 4: Lewati tile ini sebagai starter meld
        skip_melds, skip_rem = self._find_best_partial_melds(counts, sorted_keys, idx + 1)
        consider_candidate(skip_melds, skip_rem)

        return best_melds, best_rem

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
                    if len(melds) == 4:
                        melds.append(MeldGroup(type="pair", tiles=[pair_tile, pair_tile]))
                        return melds
        return None

    def _backtrack_melds(self, counts: Counter, melds: List[MeldGroup]) -> bool:
        remaining_count = sum(counts.values())
        if remaining_count == 0:
            return True

        sorted_tiles = sorted(counts.keys())
        tile = sorted_tiles[0]

        # 1. Try Kong (4 identical tiles)
        if counts[tile] >= 4:
            counts[tile] -= 4
            if counts[tile] == 0:
                del counts[tile]

            melds.append(MeldGroup(type="kong", tiles=[tile, tile, tile, tile]))
            if self._backtrack_melds(counts, melds):
                return True

            # Backtrack
            melds.pop()
            counts[tile] += 4

        # 2. Try Pung (3 identical tiles)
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

        # 3. Try Chow (sequence of 3 consecutive suited tiles)
        if len(tile) == 2 and tile[0].isdigit():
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
