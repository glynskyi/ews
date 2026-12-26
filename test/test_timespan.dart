import 'package:ews/Core/EwsUtilities.dart';
import 'package:test/test.dart';

void main() {
  test('parces seconds', () {
    final xsTimeDuration = "T21M42S";

    final timeDuration = EwsUtilities.XSDurationToTimeSpan(xsTimeDuration);

    expect(timeDuration.Minutes, 21);
    expect(timeDuration.Seconds, 42);
  });

  test('parses the date and time parts of a duration', () {
    int millis(String duration) =>
        EwsUtilities.XSDurationToTimeSpan(duration).time;

    expect(millis('P1Y2M3D'), const Duration(days: 428).inMilliseconds);
    // "M" is a month before the "T" and a minute after it.
    expect(
      millis('P1MT1M'),
      const Duration(days: 30, minutes: 1).inMilliseconds,
    );
    expect(
      millis('-PT8H30M15S'),
      -const Duration(hours: 8, minutes: 30, seconds: 15).inMilliseconds,
    );
    expect(millis('P0D'), 0);
  });
}
