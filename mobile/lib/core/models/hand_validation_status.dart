enum HandValidationStatus {
  validWin('valid_win'),
  incompleteHand('incomplete_hand'),
  invalidCombination('invalid_combination'),
  excessTiles('excess_tiles'),
  noWin('no_win');

  final String value;
  const HandValidationStatus(this.value);

  static HandValidationStatus fromString(String val) {
    return HandValidationStatus.values.firstWhere(
      (e) => e.value == val,
      orElse: () => HandValidationStatus.noWin,
    );
  }

  String toJson() => value;
}
