// 文件：lib/services/location_engine.dart
import 'package:geolocator/geolocator.dart';
import 'dart:math';

class LocationEngine {
  // 我们预设的几个世界尽头的信箱（经纬度）
  static final List<Map<String, dynamic>> _destinations = [
    {'name': '阿那亚雁栖小镇, 怀柔', 'lat': 40.3150, 'lng': 116.6319}, 
    {'name': 'Brooklyn, NY', 'lat': 40.6782, 'lng': -73.9442},
    {'name': '休斯顿航天中心, TX', 'lat': 29.5502, 'lng': -95.0970},
    {'name': 'Prague, CZ', 'lat': 50.0755, 'lng': 14.4378},
    {'name': 'Reykjavik, IS', 'lat': 64.1466, 'lng': -21.9426},
  ];

  static Future<Map<String, dynamic>> getDeliveryData() async {
    // 1. 检查并请求浏览器的定位权限
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return _fallbackData(); 

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return _fallbackData();
    }
    if (permission == LocationPermission.deniedForever) return _fallbackData();

    // 2. 获取你此刻的真实经纬度
    Position position = await Geolocator.getCurrentPosition();

    // 3. 随机抽取一个远方的信箱
    final random = Random();
    final destination = _destinations[random.nextInt(_destinations.length)];

    // 4. 计算真实物理球面距离 (米 -> 公里)
    double distanceInMeters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      destination['lat'],
      destination['lng'],
    );
    double distanceKm = distanceInMeters / 1000;

    return {
      'distance': distanceKm,
      'destinationName': destination['name'],
    };
  }

  // 如果用户拒绝给定位权限，就给一个默认的兜底距离
  static Map<String, dynamic> _fallbackData() {
    return {
      'distance': 8500.0,
      'destinationName': 'Unknown Region',
    };
  }
}