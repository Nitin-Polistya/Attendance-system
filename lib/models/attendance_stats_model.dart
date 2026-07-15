class AttendanceStats {
  final int totalLectures;
  final int attendedLectures;
  final double percentage;

  AttendanceStats({
    required this.totalLectures,
    required this.attendedLectures,
    required this.percentage,
  });
}

class ChartData {
  final String label;
  final double value;

  ChartData({required this.label, required this.value});
}
