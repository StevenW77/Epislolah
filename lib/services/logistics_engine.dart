// 文件：lib/services/logistics_engine.dart

class LogisticsEngine {
  /// 核心算法：根据距离（公里）计算飞行时间（分钟）
  static int calculateFlightMinutes(double distanceKm) {
    double speed; // 速度 (km/h)
    int sortingTime; // 邮局分拣耗时 (分钟)

    if (distanceKm < 50) {
      // 50公里内：同城漫步 / 骑行
      speed = 15.0; 
      sortingTime = 120; // 基础等待 2 小时
    } else if (distanceKm < 1000) {
      // 1000公里内：绿皮火车 / 长途大巴
      speed = 80.0;
      sortingTime = 240; // 基础等待 4 小时
    } else {
      // 跨国 / 远途：飞机航班
      speed = 800.0;
      sortingTime = 360; // 安检海关等待 6 小时
    }

    // 总时间 = (距离 / 速度)转化成分钟 + 分拣时间
    double hoursOnRoad = distanceKm / speed;
    int totalMinutes = (hoursOnRoad * 60).round() + sortingTime;

    return totalMinutes;
  }

  /// 体验测试：将分钟转换成人类易读的文字（如："15小时30分钟"）
  static String formatDuration(int totalMinutes) {
    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    
    if (hours > 0) {
      return "$hours 小时 $minutes 分钟";
    } else {
      return "$minutes 分钟";
    }
  }
}