/// A timeline is an alternate path within an environment, never an era.
enum TimelineState {
  primary,
  alternate;

  TimelineState get other => this == primary ? alternate : primary;
  String get label => this == primary ? 'TIMELINE A' : 'TIMELINE B';
}
