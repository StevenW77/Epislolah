// 文件：lib/models/letter_model.dart

/// 【新增】：邮戳印记 (The Postmark)
/// 记录信件在现实世界中流转的每一个物理节点
class Postmark {
  final String location;  // 物理坐标：比如 "LOS ANGELES, CA" 或 "BROOKLYN, NY"
  final DateTime time;    // 盖戳的现实时间
  final String action;    // 动作类型："DEPARTED" (寄出) 或 "ARRIVED" (抵达)

  Postmark({
    required this.location,
    required this.time,
    required this.action,
  });

  // （预留给未来的自己：为了能存进 Firebase，我们需要把它转成字典 Map）
  Map<String, dynamic> toMap() {
    return {
      'location': location,
      'time': time,
      'action': action,
    };
  }
}

/// 【升级】：流浪的信 (The Traveling Letter)
class Letter {
  final String id;           
  final String content;      
  final String bookTitle;    
  final String author;       
  final String? note;        
  
  // 【核心升级 1】：飞行日志（护照签证页）
  // 这是一列不断变长的清单，记录了这封信去过哪里
  final List<Postmark> routeHistory; 
  
  // 【核心升级 2】：当前这一站的飞行时长 (分钟)
  // 因为每次接力传递的距离都不同，所以飞行时间是动态的
  final int currentFlightDuration; 

  Letter({
    required this.id,
    required this.content,
    required this.bookTitle,
    required this.author,
    this.note,
    required this.routeHistory,
    required this.currentFlightDuration,
  });

  // --- 邮局的两个核心判别法则 ---

  /// 法则一：它现在是在天上飞，还是在某人的桌子上？
  bool get isFlying {
    if (routeHistory.isEmpty) return false;
    // 如果日志里的最后一个邮戳是 "DEPARTED" (寄出)，说明它正在大洋上空漫游
    return routeHistory.last.action == 'DEPARTED';
  }

  /// 法则二：如果它在天上飞，那它现在到了吗？(时间墙逻辑)
  bool get hasArrived {
    if (!isFlying) return true; // 如果最后一个邮戳已经是“抵达”，那它就在桌面上

    // 找到最后一个“寄出”邮戳的时间
    final lastDepartureTime = routeHistory.last.time;
    
    // 抵达时间 = 寄出时间 + 这一站的飞行时长
    final expectedArrivalTime = lastDepartureTime.add(Duration(minutes: currentFlightDuration));
    
    // 如果现实世界的当前时间，越过了预计抵达时间，这封信就“降落”了！
    return DateTime.now().isAfter(expectedArrivalTime);
  }
}