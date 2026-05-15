/// Sunum katmanına giden saf veri (Domain).
class DashboardMetric {
  const DashboardMetric({
    required this.label,
    required this.value,
    required this.trend,
  });

  final String label;
  final double value;
  final List<double> trend;
}
