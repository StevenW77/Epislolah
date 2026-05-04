import 'package:flutter/material.dart';

class LetterCard extends StatefulWidget {
  final String content; 
  final String bookTitle; 
  final String author;    
  final String? note; 
  final VoidCallback onArchive; // 【修改】：归档动作
  final VoidCallback onRelay;   // 【新增】：继续流浪动作

  const LetterCard({
    super.key,
    required this.content,
    required this.bookTitle,
    required this.author,
    this.note,
    required this.onArchive,
    required this.onRelay,
  });

  @override
  State<LetterCard> createState() => _LetterCardState();
}

class _LetterCardState extends State<LetterCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, -0.2), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        // 去掉了整个卡片的 GestureDetector，把点击事件移到了底部的按钮上
        child: Container(
          width: 300, 
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(4), 
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min, 
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 12, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text("FROM: UNKNOWN", style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.grey[400])),
                ],
              ),
              const SizedBox(height: 24),
              Text(widget.content, style: const TextStyle(fontSize: 16, height: 1.8, color: Color(0xFF333333))),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Text("—— 《${widget.bookTitle}》${widget.author}", style: const TextStyle(fontSize: 13, color: Color(0xFF888888), fontStyle: FontStyle.italic)),
              ),
              if (widget.note != null && widget.note!.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(height: 1, color: Colors.grey[100]), 
                const SizedBox(height: 16),
                Text(widget.note!, style: const TextStyle(fontSize: 14, color: Color(0xFF666666), height: 1.6)),
              ],
              
              const SizedBox(height: 32),
              
              // --- 【本次新增：信件底部的命运分岔路口】 ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: widget.onArchive,
                    icon: const Icon(Icons.archive_outlined, size: 16, color: Color(0xFF888888)),
                    label: const Text("收进抽屉", style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
                  ),
                  TextButton.icon(
                    onPressed: widget.onRelay,
                    icon: const Icon(Icons.flight_takeoff, size: 16, color: Color(0xFF3E3C38)),
                    label: const Text("让它流浪", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF3E3C38))),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}