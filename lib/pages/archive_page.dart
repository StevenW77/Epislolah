// 文件：lib/pages/archive_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; 

class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key});

  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  final String currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    // 引入 DefaultTabController 来管理双 Tab 状态
    return DefaultTabController(
      length: 2, 
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF4EAD5), 
            image: DecorationImage(
              image: NetworkImage('https://www.transparenttextures.com/patterns/cream-paper.png'), 
              repeat: ImageRepeat.repeat, 
              opacity: 0.6, 
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 顶部导航 ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF555555), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // --- 护照标题 ---
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32.0),
                  child: Text(
                    "我的印记",
                    style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: 4.0, color: Color(0xFF222222),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // --- 抽屉分类 TabBar ---
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: TabBar(
                    indicatorColor: Color(0xFF3E3C38),
                    indicatorWeight: 2.0,
                    labelColor: Color(0xFF3E3C38),
                    unselectedLabelColor: Colors.grey,
                    labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                    tabs: [
                      Tab(text: "寄出的信"),
                      Tab(text: "私人珍藏"),
                    ],
                  ),
                ),
                
                // 分割线
                Container(height: 1, color: Colors.black.withOpacity(0.05)),

                // --- 核心：双层抽屉视图 ---
                Expanded(
                  child: TabBarView(
                    children: [
                      // 第一个抽屉：我寄出的信
                      _buildLetterStream(
                        query: FirebaseFirestore.instance.collection('letters')
                            .where('senderId', isEqualTo: currentUid)
                            .orderBy('dispatchTime', descending: true),
                        emptyMessage: "尚无飞行记录，去寄出第一封信吧。",
                        isSentTab: true,
                      ),
                      
                      // 第二个抽屉：我珍藏的信
                      _buildLetterStream(
                        query: FirebaseFirestore.instance.collection('letters')
                            .where('archivedBy', isEqualTo: currentUid) // 【核心】：查我的珍藏钢印！
                            .orderBy('dispatchTime', descending: true),
                        emptyMessage: "抽屉里空空如也，等待属于你的那一封。",
                        isSentTab: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- 构建动态流列表 ---
  Widget _buildLetterStream({required Query query, required String emptyMessage, required bool isSentTab}) {
    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.grey));
        }
        if (snapshot.hasError) {
          return Center(child: Text("读取档案失败: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
        }

        final docs = snapshot.data?.docs ?? [];
        
        if (docs.isEmpty) {
          return Center(child: Text(emptyMessage, style: const TextStyle(color: Colors.grey)));
        }

        // 计算当前 Tab 的统计数据
        double totalDistance = 0;
        if (isSentTab) {
          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            totalDistance += (data['distance'] ?? 0);
          }
        }

        return Column(
          children: [
            // 统计栏
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("共 ${docs.length} 封", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  if (isSentTab) 
                    Text("累计飞行 ${NumberFormat('#,###').format(totalDistance)} km", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            // 信件列表
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  return _buildStubCard(index, data, isSentTab);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // --- 存根卡片 UI ---
  Widget _buildStubCard(int index, Map<String, dynamic> data, bool isSentTab) {
    DateTime dispatchDate = (data['dispatchTime'] as Timestamp?)?.toDate() ?? DateTime.now();
    String formattedDate = DateFormat('yyyy.MM.dd').format(dispatchDate);
    bool isFlying = data['isFlying'] ?? true;

    return Container(
      margin: const EdgeInsets.only(bottom: 24.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "STUB NO. 00${index + 1}",
                style: TextStyle(fontSize: 10, color: Colors.grey[500], letterSpacing: 2.0),
              ),
              // 收到的信永远是降落状态，寄出的信才显示是否还在飞
              Icon(
                (!isSentTab || !isFlying) ? Icons.check_circle_outline : Icons.flight_takeoff, 
                size: 14, 
                color: (!isSentTab || !isFlying) ? Colors.green[300] : Colors.blue[300]
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "《${data['bookTitle'] ?? '未知'}》",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
          ),
          const SizedBox(height: 8),
          Text(
            data['note']?.isNotEmpty == true ? "“${data['note']}”" : "（无附言）",
            style: const TextStyle(fontSize: 14, color: Color(0xFF666666), height: 1.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(isSentTab ? "寄出日期: $formattedDate" : "遇见日期: $formattedDate", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              if (isSentTab)
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 12, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text("${data['distance']?.toInt() ?? 0} km", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                )
            ],
          ),
        ],
      ),
    );
  }
}