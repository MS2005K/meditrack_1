import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/utils/dose_state.dart';
import 'package:meditrack/data/models/dose_log.dart';

void main() {
  final at = DateTime(2026, 11, 28, 14, 0, 0);
  DoseState state(String? time, {DoseStatus? logged, required DateTime now}) =>
      doseState(time: time, logged: logged, now: now);

  test('before the time it is upcoming', () {
    expect(state('20:00', now: at), DoseState.upcoming);
  });

  test('from the time until the grace period ends it is due', () {
    expect(state('14:00', now: at), DoseState.due);
    expect(state('13:45', now: at), DoseState.due);
  });

  test('later than the grace period without a mark it is missed', () {
    expect(state('13:30', now: at), DoseState.missed);
    expect(state('08:00', now: at), DoseState.missed);
  });

  test('a mark always wins over time', () {
    expect(state('08:00', logged: DoseStatus.taken, now: at), DoseState.taken);
    expect(state('20:00', logged: DoseStatus.skipped, now: at), DoseState.skipped);
  });

  test('a medicine without times is "anytime" until marked', () {
    expect(state(null, now: at), DoseState.anytime);
    expect(state(null, logged: DoseStatus.taken, now: at), DoseState.taken);
  });
}
