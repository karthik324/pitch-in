/// Playing positions a player can pick on the join page.
enum Position {
  gk('GK'),
  def('DEF'),
  mid('MID'),
  fwd('FWD');

  const Position(this.code);

  /// Short code shown in the UI and stored in the database.
  final String code;

  static Position fromCode(String code) => values.firstWhere(
    (p) => p.code == code.toUpperCase(),
    orElse: () => throw ArgumentError.value(code, 'code', 'Unknown position'),
  );
}
