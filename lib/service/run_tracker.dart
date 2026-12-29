import 'dart:math' as math;

import '../models/run.dart';

enum RunStatus { siap, lari, jeda, selesai }

class RunTracker {
  RunTracker({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  static const maxAccuracyM = 25.0;
  static const maxSpeedMs = 12.0;
  static const minStepM = 3.0;
  static const paceWindowS = 30.0;

  RunStatus status = RunStatus.siap;
  DateTime? startedAt;
  DateTime? finishedAt;

  final List<RunPoint> points = [];

  final List<RunSplit> completedSplits = [];

  final List<RunPoint> kmMarkers = [];

  double distanceM = 0;

  Duration _accumulated = Duration.zero;
  DateTime? _runningSince;
  RunPoint? _last;
  DateTime? _lastTime;
  double _prevDistance = 0, _prevElapsed = 0, _lastSplitElapsed = 0;
  final List<(double elapsed, double distance)> _recent = [];

  Duration get elapsed {
    final running = status == RunStatus.lari && _runningSince != null
        ? _clock().difference(_runningSince!)
        : Duration.zero;
    return _accumulated + running;
  }

  double get elapsedS => elapsed.inMilliseconds / 1000;

  double? get avgPaceS => distanceM < 10 ? null : elapsedS / (distanceM / 1000);

  double? get currentPaceS {
    if (status != RunStatus.lari || _recent.isEmpty) return null;
    final now = elapsedS;
    final first = _recent.firstWhere(
      (r) => now - r.$1 <= paceWindowS,
      orElse: () => _recent.last,
    );
    final dd = distanceM - first.$2, dt = now - first.$1;
    if (dd < 20 || dt <= 0) return null;
    return dt / (dd / 1000);
  }

  List<RunSplit> get allSplits {
    final rest = distanceM - completedSplits.length * 1000;
    return [
      ...completedSplits,
      if (rest >= 10)
        RunSplit(
          km: completedSplits.length + 1,
          distanceM: rest.round(),
          durationS: (elapsedS - _lastSplitElapsed).round(),
        ),
    ];
  }

  bool get canSave => distanceM >= 10 && points.length >= 2;

  void start() {
    reset();
    status = RunStatus.lari;
    startedAt = _clock();
    _runningSince = startedAt;
  }

  void pause() {
    if (status != RunStatus.lari) return;
    _accumulated = elapsed;
    _runningSince = null;
    status = RunStatus.jeda;
  }

  void resume() {
    if (status != RunStatus.jeda && status != RunStatus.selesai) return;
    status = RunStatus.lari;
    _runningSince = _clock();
    finishedAt = null;

    _last = null;
  }

  void finish() {
    if (status == RunStatus.lari) _accumulated = elapsed;
    if (status != RunStatus.lari && status != RunStatus.jeda) return;
    _runningSince = null;
    status = RunStatus.selesai;
    finishedAt = _clock();
  }

  void reset() {
    status = RunStatus.siap;
    startedAt = finishedAt = null;
    points.clear();
    completedSplits.clear();
    kmMarkers.clear();
    _recent.clear();
    distanceM = 0;
    _accumulated = Duration.zero;
    _runningSince = null;
    _last = null;
    _lastTime = null;
    _prevDistance = _prevElapsed = _lastSplitElapsed = 0;
  }

  bool addPosition(double lat, double lng, {double accuracy = 0}) {
    if (status != RunStatus.lari) return false;
    if (accuracy > maxAccuracyM) return false;

    final now = _clock();
    final p = RunPoint(lat, lng, elapsedS.round());

    final prev = _last;
    if (prev != null) {
      final step = distanceBetween(prev.lat, prev.lng, lat, lng);
      if (step < minStepM) return false;
      final seconds = now.difference(_lastTime!).inMilliseconds / 1000;
      if (seconds > 0 && step / seconds > maxSpeedMs) return false;
      distanceM += step;
    }
    _last = p;
    _lastTime = now;
    points.add(p);
    _recordSplits(prev, p);
    _recent.add((elapsedS, distanceM));
    _recent.removeWhere((r) => elapsedS - r.$1 > paceWindowS * 2);
    return true;
  }

  void _recordSplits(RunPoint? prev, RunPoint cur) {
    final e = elapsedS;
    while (distanceM >= (completedSplits.length + 1) * 1000) {
      final target = (completedSplits.length + 1) * 1000.0;
      final part = (target - _prevDistance) / (distanceM - _prevDistance);
      final crossAt = _prevElapsed + (e - _prevElapsed) * part;
      completedSplits.add(
        RunSplit(
          km: completedSplits.length + 1,
          distanceM: 1000,
          durationS: (crossAt - _lastSplitElapsed).round(),
        ),
      );
      _lastSplitElapsed = crossAt;
      if (prev != null) {
        kmMarkers.add(
          RunPoint(
            prev.lat + (cur.lat - prev.lat) * part,
            prev.lng + (cur.lng - prev.lng) * part,
          ),
        );
      }
    }
    _prevDistance = distanceM;
    _prevElapsed = e;
  }

  NewRun toNewRun({required String clientId, String? startLabel}) => NewRun(
    clientId: clientId,
    startedAt: startedAt!,
    finishedAt: finishedAt ?? _clock(),
    distanceM: distanceM.round(),
    durationS: math.max(1, elapsedS.round()),
    startLabel: startLabel,
    splits: allSplits,
    points: List.of(points),
  );

  static List<RunPoint> kmMarkersOf(List<RunPoint> points) {
    final result = <RunPoint>[];
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final step = distanceBetween(a.lat, a.lng, b.lat, b.lng);
      while (step > 0 && total + step >= (result.length + 1) * 1000) {
        final part = ((result.length + 1) * 1000 - total) / step;
        result.add(
          RunPoint(
            a.lat + (b.lat - a.lat) * part,
            a.lng + (b.lng - a.lng) * part,
          ),
        );
      }
      total += step;
    }
    return result;
  }

  static double distanceBetween(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}
