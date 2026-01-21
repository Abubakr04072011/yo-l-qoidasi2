import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:yul_harakat/screens/services/supabase_service.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final String username;

  const ResultScreen({
    super.key,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.username,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with TickerProviderStateMixin {
  late AnimationController _emojiController;
  late Animation<double> _emojiAnimation;
  int _currentEmojiIndex = 0;
  Timer? _emojiTimer;
  bool _isSavingScore = true;
  bool _scoreSaved = false;
  String _saveMessage = 'Ball saqlanmoqda...';

  final List<String> _happyEmojis = [
    '😊',
    '😃',
    '🎉',
    '🎊',
    '🥳',
    '✨',
    '🌟',
    '⭐',
    '🏆',
    '👏',
  ];

  final List<String> _sadEmojis = [
    '😔',
    '😢',
    '😞',
    '😕',
    '😟',
    '🥺',
    '😥',
    '😪',
    '😓',
    '💪',
  ];

  @override
  void initState() {
    super.initState();

    // Ballni saqlash
    _saveScoreToDatabase();

    _emojiController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _emojiAnimation = CurvedAnimation(
      parent: _emojiController,
      curve: Curves.elasticOut,
    );

    _emojiController.forward();

    _emojiTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      if (mounted) {
        setState(() {
          _currentEmojiIndex =
              (_currentEmojiIndex + 1) %
              (widget.correctAnswers >= 18
                  ? _happyEmojis.length
                  : _sadEmojis.length);
        });
        _emojiController.reset();
        _emojiController.forward();
      }
    });
  }

  // Ballni bazaga saqlash
  Future<void> _saveScoreToDatabase() async {
    try {
      developer.log('=== BALL SAQLASH BOSHLANDI ===');
      developer.log('Username: ${widget.username}');
      developer.log('Test natijasi (qo\'shiladigan ball): ${widget.score}');

      // Ballni saqlash
      await SupabaseService.updateScore(widget.username, widget.score);

      developer.log('Ball muvaffaqiyatli saqlandi! ✅');

      // Offline qilish
      await SupabaseService.setOffline(widget.username);

      if (mounted) {
        setState(() {
          _isSavingScore = false;
          _scoreSaved = true;
          _saveMessage = '✅ Ball saqlandi!';
        });
      }
    } catch (e) {
      developer.log('❌ Ball saqlashda xatolik: $e');

      if (mounted) {
        setState(() {
          _isSavingScore = false;
          _scoreSaved = false;
          _saveMessage = '❌ Xatolik yuz berdi';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ball saqlashda xatolik: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _emojiController.dispose();
    _emojiTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isPassed = widget.correctAnswers >= 18;
    String emoji = isPassed
        ? _happyEmojis[_currentEmojiIndex]
        : _sadEmojis[_currentEmojiIndex];
    String message = isPassed ? 'Yaxshi!' : 'O\'z ustingizda ishlang';

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isPassed
                ? [
                    Colors.green.shade400,
                    Colors.teal.shade600,
                    Colors.blue.shade700,
                  ]
                : [
                    Colors.orange.shade400,
                    Colors.deepOrange.shade600,
                    Colors.red.shade700,
                  ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated emoji
                  ScaleTransition(
                    scale: _emojiAnimation,
                    child: Text(emoji, style: const TextStyle(fontSize: 120)),
                  ),
                  const SizedBox(height: 32),

                  // Message
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  // Results card
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Correct answers
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 32,
                              color: isPassed ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${widget.correctAnswers} / ${widget.totalQuestions}',
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                color: isPassed ? Colors.green : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'To\'g\'ri javoblar',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),

                        const SizedBox(height: 24),
                        Divider(color: Colors.grey.shade300),
                        const SizedBox(height: 24),

                        // Score
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star,
                              size: 32,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${widget.score}',
                              style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Qo\'shilgan ball',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),

                        // Save status
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _scoreSaved
                                ? Colors.green.shade50
                                : _isSavingScore
                                ? Colors.blue.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _scoreSaved
                                  ? Colors.green.shade200
                                  : _isSavingScore
                                  ? Colors.blue.shade200
                                  : Colors.red.shade200,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isSavingScore)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.blue,
                                  ),
                                )
                              else
                                Icon(
                                  _scoreSaved
                                      ? Icons.check_circle
                                      : Icons.error,
                                  size: 16,
                                  color: _scoreSaved
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              const SizedBox(width: 8),
                              Text(
                                _saveMessage,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _scoreSaved
                                      ? Colors.green.shade700
                                      : _isSavingScore
                                      ? Colors.blue.shade700
                                      : Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 48),

                  // Home button
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                HomeScreen(username: widget.username),
                          ),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: isPassed
                            ? Colors.green
                            : Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 12,
                        shadowColor: Colors.black.withOpacity(0.2),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.home_rounded, size: 28),
                          SizedBox(width: 12),
                          Text(
                            'Asosiy Sahifaga Qaytish',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
