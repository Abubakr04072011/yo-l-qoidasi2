import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:yul_harakat/admob_service.dart';

import 'package:yul_harakat/screens/result_screen.dart';
import 'package:yul_harakat/screens/services/supabase_service.dart';

class TestScreen extends StatefulWidget {
  final String username;
  const TestScreen({super.key, required this.username});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  // Asosiy o'zgaruvchilar
  List<Map<String, dynamic>> questions = [];
  bool isLoading = true;

  // O'yin jarayoni uchun o'zgaruvchilar
  int currentQuestionIndex = 0;
  int totalScore = 0;
  int correctAnswers = 0;
  int consecutiveCorrect = 0;

  // Timer va UI holatlari
  Timer? timer;
  int timeLeft = 60;
  String? selectedAnswerKey;
  bool isAnswered = false;

  // Reklama
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  InterstitialAd? _interstitialAd;
  bool _isInterstitialAdLoaded = false;
  int _questionsAnswered = 0;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
    _loadBannerAd();
    _loadInterstitialAd();
  }

  // Banner reklamani yuklash
  void _loadBannerAd() {
    _bannerAd = AdMobService.createBannerAd(
      onAdLoaded: (ad) {
        if (mounted) {
          setState(() => _isBannerAdLoaded = true);
        }
      },
      onAdFailedToLoad: (ad, error) {
        developer.log('Banner ad failed to load: $error');
        ad.dispose();
      },
    );
    _bannerAd?.load();
  }

  // Interstitial reklamni yuklash
  Future<void> _loadInterstitialAd() async {
    final ad = await AdMobService.loadInterstitialAd();
    if (mounted) {
      setState(() {
        _interstitialAd = ad;
        _isInterstitialAdLoaded = ad != null;
      });
    }
  }

  // Savollarni yuklash
  Future<void> _loadQuestions() async {
    try {
      final rawQuestions = await SupabaseService.getQuestions(limit: 20);

      if (rawQuestions.isEmpty) {
        setState(() => isLoading = false);
        return;
      }

      if (mounted) {
        setState(() {
          questions = rawQuestions;
          isLoading = false;
        });
        startTimer();
      }
    } catch (e) {
      developer.log("Xatolik: $e");
      setState(() => isLoading = false);
    }
  }

  // Timerni ishga tushirish
  void startTimer() {
    timer?.cancel();
    setState(() => timeLeft = 60);

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          if (!isAnswered) {
            handleTimeUp();
          }
        }
      });
    });
  }

  void handleTimeUp() {
    timer?.cancel();
    totalScore = (totalScore - 20).clamp(0, 10000);
    consecutiveCorrect = 0;
    moveToNextQuestion();
  }

  // Javobni tekshirish
  void checkAnswer(String selectedKey) {
    if (isAnswered) return;

    timer?.cancel();
    setState(() {
      isAnswered = true;
      selectedAnswerKey = selectedKey;
    });

    String correctKey = questions[currentQuestionIndex]['correct_key'];
    int questionScore = questions[currentQuestionIndex]['ball'] ?? 100;

    if (selectedKey == correctKey) {
      // To'g'ri javob
      correctAnswers++;
      consecutiveCorrect++;
      totalScore += questionScore;

      // Bonus
      if (consecutiveCorrect > 0 && consecutiveCorrect % 3 == 0) {
        totalScore += 50;
        _showBonusMessage();
      }

      Future.delayed(const Duration(milliseconds: 1000), moveToNextQuestion);
    } else {
      // Noto'g'ri javob
      consecutiveCorrect = 0;
      totalScore = (totalScore - 20).clamp(0, 10000);
      Future.delayed(const Duration(milliseconds: 2000), moveToNextQuestion);
    }
  }

  void _showBonusMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('🎉 Bonus +50 ball!'),
        backgroundColor: Colors.amber,
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Keyingi savolga o'tish
  void moveToNextQuestion() {
    _questionsAnswered++;

    // Har 5 savolda bir interstitial reklama ko'rsatish
    if (_questionsAnswered % 5 == 0) {
      _showInterstitialAdIfLoaded();
    }

    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        isAnswered = false;
        selectedAnswerKey = null;
      });
      startTimer();
    } else {
      _finishTest();
    }
  }

  // Interstitial reklamani ko'rsatish
  void _showInterstitialAdIfLoaded() {
    if (_isInterstitialAdLoaded && _interstitialAd != null) {
      AdMobService.showInterstitialAd(
        _interstitialAd,
        onAdDismissed: () {
          setState(() => _isInterstitialAdLoaded = false);
          _loadInterstitialAd(); // Keyingi uchun qayta yuklash
        },
      );
    }
  }

  // Testni yakunlash - Interstitial reklama ko'rsatish
  Future<void> _finishTest() async {
    timer?.cancel();

    developer.log(
      'Test tugadi. Ball: $totalScore, Username: ${widget.username}',
    );

    // Test tugaganda reklama ko'rsatish
    if (_isInterstitialAdLoaded && _interstitialAd != null) {
      AdMobService.showInterstitialAd(
        _interstitialAd,
        onAdDismissed: () => _navigateToResults(),
      );
    } else {
      _navigateToResults();
    }
  }

  void _navigateToResults() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          score: totalScore,
          correctAnswers: correctAnswers,
          totalQuestions: questions.length,
          username: widget.username,
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Test")),
        body: const Center(child: Text("Savollar topilmadi")),
      );
    }

    final question = questions[currentQuestionIndex];
    final correctKey = question['correct_key'];

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF667eea),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Savol ${currentQuestionIndex + 1}/${questions.length}",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(
                  "$totalScore",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: timeLeft < 10 ? Colors.red : Colors.white24,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    "$timeLeft",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Banner reklama
          if (_isBannerAdLoaded && _bannerAd != null)
            Container(
              width: double.infinity,
              height: 60,
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(child: AdWidget(ad: _bannerAd!)),
            ),

          // Test mazmuni
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Savol Matni
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          if (question['category'] != null)
                            Text(
                              question['category'].toString().toUpperCase(),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text(
                            question['question'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Variantlar (A, B, C, D)
                  _buildOptionButton(
                    "A",
                    question['option_a'],
                    'option_a',
                    correctKey,
                  ),
                  _buildOptionButton(
                    "B",
                    question['option_b'],
                    'option_b',
                    correctKey,
                  ),
                  _buildOptionButton(
                    "C",
                    question['option_c'],
                    'option_c',
                    correctKey,
                  ),
                  _buildOptionButton(
                    "D",
                    question['option_d'],
                    'option_d',
                    correctKey,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(
    String label,
    String text,
    String key,
    String correctKey,
  ) {
    Color bgColor = Colors.white;
    Color borderColor = Colors.grey.shade300;
    Color textColor = Colors.black87;
    IconData? icon;

    if (isAnswered) {
      if (key == correctKey) {
        bgColor = Colors.green.shade100;
        borderColor = Colors.green;
        textColor = Colors.green.shade900;
        icon = Icons.check_circle;
      } else if (key == selectedAnswerKey) {
        bgColor = Colors.red.shade100;
        borderColor = Colors.red;
        textColor = Colors.red.shade900;
        icon = Icons.cancel;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        onTap: isAnswered ? null : () => checkAnswer(key),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              if (!isAnswered)
                BoxShadow(
                  color: Colors.grey.shade200,
                  offset: const Offset(0, 2),
                  blurRadius: 4,
                ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFF667eea),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 16,
                    color: textColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (icon != null) Icon(icon, color: textColor),
            ],
          ),
        ),
      ),
    );
  }
}
