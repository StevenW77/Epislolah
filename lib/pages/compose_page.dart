import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // 引入云端数据库
import '../services/logistics_engine.dart'; // 引入我们刚才写的物流引擎
import 'package:firebase_auth/firebase_auth.dart';
import '../services/location_engine.dart';

class ComposePage extends StatefulWidget {
  const ComposePage({super.key});

  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  final TextEditingController _quoteController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _bookTitleController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();

  @override
  void dispose() {
    _quoteController.dispose();
    _noteController.dispose();
    _bookTitleController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF4EAD5),
          image: DecorationImage(
            image: NetworkImage(
              'https://www.transparenttextures.com/patterns/cream-paper.png',
            ),
            repeat: ImageRepeat.repeat,
            opacity: 0.6,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 顶部操作区 ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF555555)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    TextButton(
                      // 【本次核心魔法：接入 Firebase】
                      onPressed: () async {
                        String content = _quoteController.text;
                        String book = _bookTitleController.text;
                        String author = _authorController.text;
                        String note = _noteController.text;

                        // 空白拦截
                        if (content.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("总得写点什么才能寄出吧..."),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                          return;
                        }

                        // --- 【新增：等待定位的 UX 反馈】 ---
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("正在寻找夜空中的信箱..."),
                            backgroundColor: Color(0xFF555555),
                            duration: Duration(seconds: 2), // 稍微等一下定位
                          ),
                        );

                        // --- 【核心修改：获取真实距离与目的地】 ---
                        final locationData =
                            await LocationEngine.getDeliveryData();
                        double realDistance = locationData['distance'];
                        String destinationName =
                            locationData['destinationName'];

                        int minutes = LogisticsEngine.calculateFlightMinutes(
                          realDistance,
                        );
                        String timeText = LogisticsEngine.formatDuration(
                          minutes,
                        );

                        DateTime now = DateTime.now();
                        DateTime arriveTime = now.add(
                          Duration(minutes: minutes),
                        );

                        // 邮戳里也用上真实的目的地名字
                        Map<String, dynamic> firstPostmark = {
                          'location': destinationName,
                          'time': Timestamp.fromDate(now),
                          'action': 'DEPARTED',
                        };

                        // 最终的起飞提示词
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "信件将飞往 $destinationName。跨越 ${realDistance.toInt()} km，预计 $timeText 后降落。",
                            ),
                            backgroundColor: const Color(0xFF3E3C38),
                            duration: const Duration(seconds: 5),
                          ),
                        );

                        // 把数据写进云端...
                        try {
                          String currentUid =
                              FirebaseAuth.instance.currentUser?.uid ??
                              'unknown';

                          await FirebaseFirestore.instance
                              .collection('letters')
                              .add({
                                'senderId': currentUid,
                                'originalSenderId': currentUid, // 永远记住老家主人的灵魂ID
                                'relayCount': 0,                // 已经流浪了多少站
                                'replyCount': 0,                // 收到过多少回复
                                'targetRecipient': 'ANY',       // 默认谁都能收；如果是返航，就填老家主人的ID
                                'content': content,
                                'bookTitle': book,
                                'author': author,
                                'note': note,
                                'dispatchTime': FieldValue.serverTimestamp(),
                                'arriveTime': Timestamp.fromDate(arriveTime),
                                'flightDuration': minutes,
                                'distance': realDistance, // 存入真实的公里数！
                                'isFlying': true,
                                'routeHistory': [firstPostmark],
                              });
                          print("✅ 真实测距的信件已升空！");
                        } catch (e) {
                          print("❌ 投递失败: $e");
                        }

                        Navigator.pop(context, {
                          'content': content,
                          'bookTitle': book,
                          'author': author,
                          'note': note,
                        });
                      },

                      child: const Text(
                        "放飞",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                          color: Color(0xFF3E3C38),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // --- 核心区 1：书摘与落款 ---
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _quoteController,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: "在此抄录打动你的字句...",
                            hintStyle: TextStyle(
                              color: Colors.black26,
                              fontSize: 20,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.8,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF222222),
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.only(left: 60.0),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _bookTitleController,
                                textAlign: TextAlign.right,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText: "书名",
                                  hintStyle: TextStyle(color: Colors.black26),
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF555555),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _authorController,
                                textAlign: TextAlign.right,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText: "作者",
                                  hintStyle: TextStyle(color: Colors.black26),
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF555555),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // --- 折痕 ---
                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.black.withOpacity(0.05)),
                      bottom: BorderSide(color: Colors.white.withOpacity(0.3)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // --- 核心区 2：私人感言 ---
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _noteController,
                    maxLength: 150,
                    maxLines: null,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: "写下此时的心境 (选填)",
                      hintStyle: TextStyle(color: Colors.black26, fontSize: 16),
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: Color(0xFF4A4844),
                    ),
                  ),
                ),

                // --- 底部工具栏 ---
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Color(0xFF666666),
                      ),
                      onPressed: () => print("打开相机准备 OCR..."),
                    ),
                    const Text(
                      "扫描书页",
                      style: TextStyle(color: Color(0xFF666666), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
