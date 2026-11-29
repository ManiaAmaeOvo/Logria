String timerClock(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return hours == 0 ? '$minutes:$remainder' : '$hours:$minutes:$remainder';
}
