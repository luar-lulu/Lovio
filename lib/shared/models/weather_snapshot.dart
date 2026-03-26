class WeatherSnapshot {
  const WeatherSnapshot({
    required this.city,
    this.ownerLabel,
    required this.conditionLabel,
    required this.temperatureLabel,
    required this.vibeLine,
  });

  final String city;
  final String? ownerLabel;
  final String conditionLabel;
  final String temperatureLabel;
  final String vibeLine;
}
