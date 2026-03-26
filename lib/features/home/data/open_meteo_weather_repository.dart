import 'dart:convert';
import 'dart:io';

import '../../../shared/models/weather_snapshot.dart';

class OpenMeteoWeatherRepository {
  const OpenMeteoWeatherRepository();

  Future<WeatherSnapshot> fetchByCity(String city, {String? ownerLabel}) async {
    final location = await _resolveLocation(city);
    final currentWeather = await _fetchCurrentWeather(
      latitude: location.latitude,
      longitude: location.longitude,
    );

    final temperature = currentWeather['temperature_2m'];
    final weatherCode = currentWeather['weather_code'];
    final code = weatherCode is int ? weatherCode : 0;

    return WeatherSnapshot(
      city: location.displayName,
      ownerLabel: ownerLabel,
      conditionLabel: _weatherCodeLabel(code),
      temperatureLabel: '${(temperature as num?)?.round() ?? '--'}°C',
      vibeLine: _vibeLine(code),
    );
  }

  Future<_ResolvedLocation> _resolveLocation(String city) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': city,
      'count': '1',
      'language': 'zh',
      'format': 'json',
    });

    final response = await _getJson(uri);
    final results = response['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) {
      throw StateError('没有找到“$city”的天气定位信息。');
    }

    final first = results.first as Map<String, dynamic>;
    final name = first['name'] as String? ?? city;
    final normalizedName = _normalizeCityName(name);

    return _ResolvedLocation(
      displayName: normalizedName,
      latitude: (first['latitude'] as num).toDouble(),
      longitude: (first['longitude'] as num).toDouble(),
    );
  }

  Future<Map<String, dynamic>> _fetchCurrentWeather({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,weather_code',
      'timezone': 'auto',
      'forecast_days': '1',
    });

    final response = await _getJson(uri);
    final current = response['current'] as Map<String, dynamic>?;
    if (current == null) {
      throw StateError('天气接口没有返回当前天气数据。');
    }
    return current;
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 8);

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('天气接口请求失败：${response.statusCode}', uri: uri);
      }

      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  String _normalizeCityName(String raw) {
    final city = raw.trim();
    if (city.isEmpty) return raw;
    if (city.endsWith('市')) return city;
    return '$city市';
  }

  String _weatherCodeLabel(int code) {
    return switch (code) {
      0 => '大晴天',
      1 || 2 => '晴间多云',
      3 => '云朵厚厚',
      45 || 48 => '雾蒙蒙',
      51 || 53 || 55 || 56 || 57 => '毛毛雨',
      61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => '下雨啦',
      71 || 73 || 75 || 77 || 85 || 86 => '下雪啦',
      95 || 96 || 99 => '雷阵雨',
      _ => '天气切换中',
    };
  }

  String _vibeLine(int code) {
    return switch (code) {
      0 => '空气亮晶晶，很适合约个散步局。',
      1 || 2 || 3 => '天气软软的，出门约会和宅家贴贴都合适。',
      45 || 48 => '雾有点朦胧，记得慢一点走，也慢一点聊。',
      51 ||
      53 ||
      55 ||
      56 ||
      57 ||
      61 ||
      63 ||
      65 ||
      66 ||
      67 => '带把小伞吧，顺便把浪漫也一起带上。',
      71 || 73 || 75 || 77 || 85 || 86 => '外面有点冷，窝在一起会更舒服。',
      95 || 96 || 99 => '天气有点闹腾，今天更适合室内甜甜活动。',
      _ => '天气有点随机，约会计划记得留一点弹性哦。',
    };
  }
}

class _ResolvedLocation {
  const _ResolvedLocation({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String displayName;
  final double latitude;
  final double longitude;
}
