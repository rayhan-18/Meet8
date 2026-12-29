library;

String _two(int n) => n.toString().padLeft(2, '0');

String formatJarak(num meter) {
  final km = (meter / 10).floor() / 100;
  return km.toStringAsFixed(2).replaceAll('.', ',');
}

String formatDurasi(num detik) {
  final s = detik.floor();
  final h = s ~/ 3600, m = (s ~/ 60) % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(s % 60)}' : '${_two(m)}:${_two(s % 60)}';
}

String formatPace(num? detikPerKm) {
  if (detikPerKm == null ||
      detikPerKm <= 0 ||
      detikPerKm.isInfinite ||
      detikPerKm.isNaN) {
    return '–';
  }
  final s = detikPerKm.round();
  return '${s ~/ 60}:${_two(s % 60)}';
}

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatTanggalLari(DateTime t, {DateTime? now}) {
  final local = t.toLocal();
  final year = (now ?? DateTime.now()).year == local.year
      ? ''
      : ' ${local.year}';
  return '${_hari[local.weekday - 1]}, ${local.day} ${_bulan[local.month - 1]}$year';
}

String formatJam(DateTime t) {
  final l = t.toLocal();
  return '${_two(l.hour)}:${_two(l.minute)}';
}

class RunPoint {
  final double lat;
  final double lng;
  final int elapsedS;

  const RunPoint(this.lat, this.lng, [this.elapsedS = 0]);

  factory RunPoint.fromJson(List<dynamic> j) => RunPoint(
    (j[0] as num).toDouble(),
    (j[1] as num).toDouble(),
    j.length > 2 ? (j[2] as num).toInt() : 0,
  );

  List<num> toJson() => [
    double.parse(lat.toStringAsFixed(6)),
    double.parse(lng.toStringAsFixed(6)),
    elapsedS,
  ];
}

class RunSplit {
  final int km;
  final int distanceM;
  final int durationS;

  const RunSplit({
    required this.km,
    required this.distanceM,
    required this.durationS,
  });

  bool get isPartial => distanceM < 1000;

  double get paceS => durationS * 1000 / distanceM;

  factory RunSplit.fromJson(Map<String, dynamic> j) => RunSplit(
    km: j['km'] as int,
    distanceM: j['distance_m'] as int,
    durationS: j['duration_s'] as int,
  );

  Map<String, dynamic> toJson() => {
    'km': km,
    'distance_m': distanceM,
    'duration_s': durationS,
  };
}

class RunSummary {
  final int id;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int distanceM;
  final int durationS;
  final int? avgPaceS;
  final String? startLabel;
  final List<RunSplit> splits;
  final List<RunPoint> preview;

  const RunSummary({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.distanceM,
    required this.durationS,
    this.avgPaceS,
    this.startLabel,
    this.splits = const [],
    this.preview = const [],
  });

  factory RunSummary.fromJson(Map<String, dynamic> j) => RunSummary(
    id: j['id'] as int,

    startedAt: DateTime.parse(j['started_at'] as String).toLocal(),
    finishedAt: DateTime.parse(j['finished_at'] as String).toLocal(),
    distanceM: j['distance_m'] as int,
    durationS: j['duration_s'] as int,
    avgPaceS: j['avg_pace_s'] as int?,
    startLabel: j['start_label'] as String?,
    splits: ((j['splits'] as List?) ?? const [])
        .map((s) => RunSplit.fromJson(s as Map<String, dynamic>))
        .toList(),
    preview: ((j['preview'] as List?) ?? const [])
        .map((p) => RunPoint.fromJson(p as List<dynamic>))
        .toList(),
  );
}

class RunDetail extends RunSummary {
  final List<RunPoint> points;

  const RunDetail({
    required super.id,
    required super.startedAt,
    required super.finishedAt,
    required super.distanceM,
    required super.durationS,
    super.avgPaceS,
    super.startLabel,
    super.splits,
    super.preview,
    this.points = const [],
  });

  factory RunDetail.fromJson(Map<String, dynamic> j) {
    final s = RunSummary.fromJson(j);
    return RunDetail(
      id: s.id,
      startedAt: s.startedAt,
      finishedAt: s.finishedAt,
      distanceM: s.distanceM,
      durationS: s.durationS,
      avgPaceS: s.avgPaceS,
      startLabel: s.startLabel,
      splits: s.splits,
      preview: s.preview,
      points: ((j['points'] as List?) ?? const [])
          .map((p) => RunPoint.fromJson(p as List<dynamic>))
          .toList(),
    );
  }
}

class RunTotals {
  final int totalRuns;
  final int totalDistanceM;
  final int totalDurationS;
  final int longestDistanceM;
  final int weekDistanceM;

  const RunTotals({
    this.totalRuns = 0,
    this.totalDistanceM = 0,
    this.totalDurationS = 0,
    this.longestDistanceM = 0,
    this.weekDistanceM = 0,
  });

  factory RunTotals.fromJson(Map<String, dynamic>? j) => j == null
      ? const RunTotals()
      : RunTotals(
          totalRuns: j['total_runs'] as int? ?? 0,
          totalDistanceM: j['total_distance_m'] as int? ?? 0,
          totalDurationS: j['total_duration_s'] as int? ?? 0,
          longestDistanceM: j['longest_distance_m'] as int? ?? 0,
          weekDistanceM: j['week_distance_m'] as int? ?? 0,
        );
}

class RunHistoryPage {
  final List<RunSummary> items;
  final bool hasMore;
  final RunTotals totals;

  const RunHistoryPage({
    required this.items,
    required this.hasMore,
    required this.totals,
  });
}

class NewRun {
  final String clientId;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int distanceM;
  final int durationS;
  final String? startLabel;
  final List<RunSplit> splits;
  final List<RunPoint> points;

  const NewRun({
    required this.clientId,
    required this.startedAt,
    required this.finishedAt,
    required this.distanceM,
    required this.durationS,
    required this.splits,
    required this.points,
    this.startLabel,
  });

  Map<String, dynamic> toJson() => {
    'client_id': clientId,

    'started_at': startedAt.toUtc().toIso8601String(),
    'finished_at': finishedAt.toUtc().toIso8601String(),
    'distance_m': distanceM,
    'duration_s': durationS,
    'start_label': startLabel,
    'splits': splits.map((s) => s.toJson()).toList(),
    'points': points.map((p) => p.toJson()).toList(),
  };
}
