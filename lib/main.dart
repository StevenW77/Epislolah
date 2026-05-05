import 'package:firebase_auth/firebase_auth.dart'; // 引入身份验证
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // 引入谷歌字体库
import 'package:firebase_core/firebase_core.dart'; // 引入云端核心
import 'package:cloud_firestore/cloud_firestore.dart'; // 引入数据库
import 'models/letter_model.dart';
import 'services/letter_flow.dart';
import 'widgets/letter_card.dart'; // 确保你之前创建了 widgets/letter_card.dart 文件
import 'pages/compose_page.dart'; // 引入写信页面
import 'pages/archive_page.dart'; //引入护照页

void main() async {
  // 确保 Flutter 的底层零件先启动
  WidgetsFlutterBinding.ensureInitialized();

  // 插入你的专属云端钥匙
  // ⚠️ 请把下面这些引号里的内容，替换成你在 Firebase 网页上复制的内容！
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDq52hjG7aYtofEhDpvoJJt_ZwD1VtLqjg",
      appId: "1:1012241698289:web:6f2a95805579220f208850",
      messagingSenderId: "1012241698289",
      projectId: "epislolah",
      // 下面两个如果你网页上没有，就空着或者按原来的填
      authDomain: "epislolah.firebaseapp.com",
      storageBucket: "epislolah.firebasestorage.app",
    ),
  );
  // --- 【本次新增：静默颁发隐形护照】 ---
  try {
    UserCredential userCredential = await FirebaseAuth.instance
        .signInAnonymously();
    print("🛂 隐形护照颁发成功！灵魂ID: ${userCredential.user?.uid}");
  } catch (e) {
    print("❌ 护照颁发失败: $e");
  }

  runApp(const SlowLetterApp());
}

class SlowLetterApp extends StatelessWidget {
  const SlowLetterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '从前慢', // App名称
      debugShowCheckedModeBanner: false,

      // --- 装修标准 (Design System) ---
      theme: ThemeData(
        // 1. 背景色：选择了这种温润的米白色 (Off-white)
        scaffoldBackgroundColor: const Color(0xFFFAF9F6),

        // 2. 主色调：像旧墨水一样的深褐灰色
        primaryColor: const Color(0xFF3E3C38),

        // 3. 字体系统：强制使用衬线体 (Serif)
        textTheme: GoogleFonts.notoSerifScTextTheme(Theme.of(context).textTheme)
            .apply(
              bodyColor: const Color(0xFF3E3C38),
              displayColor: const Color(0xFF3E3C38),
            ),

        // 4. 按钮样式：去掉了圆角，做得更像一枚印章
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF3E3C38),
          foregroundColor: Color(0xFFFAF9F6),
          elevation: 4.0,
        ),
      ),

      home: const HomePage(), // 进入首页
    );
  }
}

// --- 首页结构 (The Void) ---
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _hasLetter = false;
  bool _isLoading = true;
  Letter? _currentLetter;

  @override
  void initState() {
    super.initState();
    _checkMailbox();
  }

  // --- 【全能邮差：带时间墙与目标寻址】 ---
  Future<void> _checkMailbox() async {
    setState(() {
      _isLoading = true;
      _hasLetter = false;
      _currentLetter = null;
    });

    try {
      print("📮 邮差出发去云端找信...");
      String myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

      final snapshot = await FirebaseFirestore.instance
          .collection('letters')
          .where('isFlying', isEqualTo: true)
          .where('arriveTime', isLessThanOrEqualTo: Timestamp.now())
          .orderBy('arriveTime', descending: true)
          .limit(25) // 多拿几封，在本地挑出属于我的或者公共流浪的
          .get();

      Letter? foundLetter;
      for (final doc in snapshot.docs) {
        final letter = Letter.fromSnapshot(doc);
        if (LetterFlow.canCollect(letter, myUid)) {
          foundLetter = letter;
          break;
        }
      }

      if (!mounted) return;
      setState(() {
        _currentLetter = foundLetter;
        _isLoading = false;
      });

      if (foundLetter != null) {
        print("✅ 邮差取回了一封信！");
      } else {
        print("📭 天上的信还在飞，或者没有飘向你的信。");
      }
    } catch (e) {
      print("❌ 邮差迷路了，取信失败: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _archiveCurrentLetter() async {
    final letter = _currentLetter;
    if (letter == null) return;
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    setState(() {
      _hasLetter = false;
      _currentLetter = null;
    });

    try {
      final ref = FirebaseFirestore.instance
          .collection('letters')
          .doc(letter.id);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (data == null) {
          throw StateError('Letter no longer exists.');
        }

        final freshLetter = Letter.fromMap(snapshot.id, data);
        if (!LetterFlow.canCollect(freshLetter, myUid)) {
          throw StateError('Letter is no longer collectable.');
        }

        transaction.update(
          ref,
          LetterFlow.archiveUpdate(uid: myUid, now: DateTime.now()),
        );
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("信件已安静地收进你的私人抽屉。")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("这封信已经不在这里了，邮差会重新寻找。")),
      );
      _checkMailbox();
    }
  }

  Future<void> _relayCurrentLetter() async {
    final letter = _currentLetter;
    if (letter == null) return;
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    setState(() {
      _hasLetter = false;
      _currentLetter = null;
    });

    final now = DateTime.now();
    var isGoingHome = false;

    try {
      final ref = FirebaseFirestore.instance
          .collection('letters')
          .doc(letter.id);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (data == null) {
          throw StateError('Letter no longer exists.');
        }

        final freshLetter = Letter.fromMap(snapshot.id, data);
        if (!LetterFlow.canCollect(freshLetter, myUid)) {
          throw StateError('Letter is no longer collectable.');
        }

        final plan = LetterFlow.buildRelayPlan(letter: freshLetter, now: now);
        isGoingHome = plan.isGoingHome;

        transaction.update(
          ref,
          LetterFlow.relayUpdate(letter: freshLetter, now: now),
        );
      });

      final msg = isGoingHome
          ? "它太累了。系统已指引它飞回最初的主人手中。"
          : "已盖上沿途邮戳，它将继续飞往下一个城市。";

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFF3E3C38)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("这封信已经被风带走了，邮差会重新寻找。")),
      );
      _checkMailbox();
    }
  }

  String getTodayDate() {
    DateTime now = DateTime.now();
    String month = now.month.toString().padLeft(2, '0');
    String day = now.day.toString().padLeft(2, '0');
    return "${now.year}.$month.$day";
  }

  @override
  Widget build(BuildContext context) {
    final letter = _currentLetter;

    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: _hasLetter && letter != null
                // --- 【全新的分岔路口 UI】 ---
                ? LetterCard(
                    content: letter.content,
                    bookTitle: letter.bookTitle,
                    author: letter.author,
                    note: letter.note,

                    // 动作一：收进抽屉（归档）
                    onArchive: _archiveCurrentLetter,

                    // 动作二：让它流浪（盖戳继续飞 / 倦鸟知还）
                    onRelay: _relayCurrentLetter,
                  )
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (_isLoading) return;
                      if (_currentLetter == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("今天还没有信降落，晚一点再来。")),
                        );
                        _checkMailbox();
                        return;
                      }
                      setState(() {
                        _hasLetter = true;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "${getTodayDate()} · 待信来",
                          style: TextStyle(
                            fontSize: 14,
                            letterSpacing: 4.0,
                            color: Colors.grey[400],
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _isLoading
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.grey[300],
                                ),
                              )
                            : Text(
                                _currentLetter == null
                                    ? "(暂无来信，点击再听一听风声)"
                                    : "(点击此处收信)",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[300],
                                ),
                              ),
                      ],
                    ),
                  ),
          ),

          // 右上角护照入口
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: IconButton(
                  icon: Icon(
                    Icons.inventory_2_outlined,
                    color: Colors.grey[400],
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ArchivePage(),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),

      // 右下角写信按钮
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // 等待用户从写信页面回来
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ComposePage()),
          );

          // 回来之后，什么假数据都不要贴！
          // 我们只需要静静地让邮差去云端看一眼，有没有真正降落的信即可。
          _checkMailbox();
        },
        child: const Icon(Icons.edit_outlined),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
