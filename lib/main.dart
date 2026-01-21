// main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yul_harakat/admob_service.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:yul_harakat/screens/login_screen.dart';
import 'package:yul_harakat/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase initialize
  await Supabase.initialize(
    url: 'https://rrosxsxdpsqdzdcgwazn.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJyb3N4c3hkcHNxZHpkY2d3YXpuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjYzOTk2NTYsImV4cCI6MjA4MTk3NTY1Nn0.ybwu2_yEVetd5l1A7pxK5AY7SLo7w2FTkTyFB52Ydqg',
  );

  // AdMob initialize
  await AdMobService.initialize();

  runApp(const DrivingTestApp());
}

final supabase = Supabase.instance.client;

class DrivingTestApp extends StatelessWidget {
  const DrivingTestApp({super.key});

  Future<String?> _checkSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('username');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Haydovchilik Testi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: FutureBuilder<String?>(
        future: _checkSavedUser(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasData && snapshot.data != null) {
            return HomeScreen(username: snapshot.data!);
          }

          return const LoginScreen();
        },
      ),
    );
  }
}

// SupabaseService - Barcha ma'lumotlar bazasi bilan ishlash
class SupabaseService {
  static final supabase = Supabase.instance.client;

  static Future<List<Map<String, dynamic>>> getQuestions({
    int limit = 20,
  }) async {
    try {
      final response = await supabase
          .from('questions')
          .select(
            'id, question, option_a, option_b, option_c, option_d, answer, ball, category, image_url',
          )
          .limit(100);

      List<Map<String, dynamic>> allQuestions = List<Map<String, dynamic>>.from(
        response,
      );
      allQuestions.shuffle(Random());

      for (var question in allQuestions) {
        String correctAnswer = question['answer'].toString().toLowerCase();
        switch (correctAnswer) {
          case 'a':
            question['correct_key'] = 'option_a';
            break;
          case 'b':
            question['correct_key'] = 'option_b';
            break;
          case 'c':
            question['correct_key'] = 'option_c';
            break;
          case 'd':
            question['correct_key'] = 'option_d';
            break;
          default:
            question['correct_key'] = 'option_a';
        }
      }

      return allQuestions.take(limit).toList();
    } catch (e) {
      developer.log('Savollarni olishda xato: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> loginUser(
    String username,
    String password,
  ) async {
    try {
      final response = await supabase
          .from('users')
          .select()
          .eq('username', username)
          .eq('password', password)
          .maybeSingle();

      if (response != null) {
        await supabase
            .from('users')
            .update({'is_online': true})
            .eq('username', username);
      }

      return response;
    } catch (e) {
      developer.log('Login xatosi: $e');
      return null;
    }
  }

  static Future<bool> registerUser(String username, String password) async {
    try {
      await supabase.from('users').insert({
        'username': username,
        'password': password,
        'score': 0,
        'is_online': false,
      });
      return true;
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('23505')) {
        return false;
      }
      developer.log('Register DB xatosi: $msg');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getLeaderboard() async {
    try {
      final response = await supabase
          .from('users')
          .select('username, score, is_online')
          .order('score', ascending: false)
          .limit(100);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      developer.log('Reyting xatosi: $e');
      return [];
    }
  }

  static Future<int> getUserRank(String username) async {
    try {
      final allUsers = await supabase
          .from('users')
          .select('username, score')
          .order('score', ascending: false);

      for (int i = 0; i < allUsers.length; i++) {
        if (allUsers[i]['username'] == username) {
          return i + 1;
        }
      }
      return allUsers.length + 1;
    } catch (e) {
      developer.log('Rank olishda xato: $e');
      return 0;
    }
  }

  static Future<void> updateScore(String username, int newScore) async {
    try {
      final user = await supabase
          .from('users')
          .select('score')
          .eq('username', username)
          .single();

      int currentScore = user['score'] ?? 0;

      if (newScore > currentScore) {
        await supabase
            .from('users')
            .update({'score': newScore})
            .eq('username', username);
      }
    } catch (e) {
      developer.log('Ball yangilash xatosi: $e');
    }
  }

  static Future<void> setOffline(String username) async {
    try {
      await supabase
          .from('users')
          .update({'is_online': false})
          .eq('username', username);
    } catch (e) {
      developer.log('Offline xatosi: $e');
    }
  }

  static Future<int> getUserScore(String username) async {
    try {
      final user = await supabase
          .from('users')
          .select('score')
          .eq('username', username)
          .single();
      return user['score'] ?? 0;
    } catch (e) {
      developer.log('Ballni olishda xato: $e');
      return 0;
    }
  }

  static Future<List<Map<String, dynamic>>> getBooks() async {
    try {
      final response = await supabase
          .from('books')
          .select('id, title, description, content')
          .order('id', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      developer.log('Kitoblarni olishda xato: $e');
      return [];
    }
  }

  static Future<bool> addQuestion({
    required String question,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    required String answer,
    String? imageUrl,
    String? category,
    int ball = 100,
  }) async {
    try {
      await supabase.from('questions').insert({
        'question': question,
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'answer': answer.toLowerCase(),
        'image_url': imageUrl,
        'category': category,
        'ball': ball,
      });
      return true;
    } catch (e) {
      developer.log('Savol qo\'shishda xato: $e');
      return false;
    }
  }
}
