import 'package:phloreto/app/language/language.dart';

abstract final class SyncFormats {
  static String count(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  static String bytes(En l, int bytes) {
    if (bytes < 1024) return '$bytes ${l.bytesUnit}';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} ${l.kilobytesUnit}';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} ${l.megabytesUnit}';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} ${l.gigabytesUnit}';
  }

  static String clock(DateTime value) {
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
  }

  static String duration(En l, Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60);
    final seconds = value.inSeconds.remainder(60);
    if (hours > 0) return '$hours${l.hoursUnit} $minutes${l.minutesUnit}';
    if (minutes > 0) return '$minutes${l.minutesUnit} $seconds${l.secondsUnit}';
    return '$seconds${l.secondsUnit}';
  }
}
