class EraTitleState {
  const EraTitleState(this.title, this.subtitle, this.opacity);
  final String title, subtitle;
  final double opacity;
  @override
  bool operator ==(Object other) =>
      other is EraTitleState &&
      title == other.title &&
      subtitle == other.subtitle &&
      opacity == other.opacity;
  @override
  int get hashCode => Object.hash(title, subtitle, opacity);
}
