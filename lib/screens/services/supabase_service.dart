import 'dart:io';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final _supabase = Supabase.instance.client;

  // Rasmni Supabase Storage ga yuklash
  static Future<String?> uploadImage(File imageFile) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = 'question_images/$fileName';

      await _supabase.storage.from('questions').upload(path, imageFile);

      final imageUrl = _supabase.storage.from('questions').getPublicUrl(path);

      return imageUrl;
    } catch (e) {
      print('Rasm yuklashda xatolik: $e');
      return null;
    }
  }

  // Savol qo'shish
  static Future<bool> addQuestion({
    required String question,
    required String answer,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    String? imageUrl,
    String? category,
    int ball = 100,
  }) async {
    try {
      await _supabase.from('questions').insert({
        'question': question,
        'answer': answer.toLowerCase(),
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'image_url': imageUrl,
        'category': category,
        'ball': ball,
      });
      return true;
    } catch (e) {
      print('Savol qo\'shishda xatolik: $e');
      return false;
    }
  }

  // Savollarni olish
  static Future<List<Map<String, dynamic>>> getQuestions({
    int limit = 20,
  }) async {
    try {
      final response = await _supabase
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
      print('Savollarni olishda xato: $e');
      return [];
    }
  }

  // Login
  static Future<Map<String, dynamic>?> loginUser(
    String username,
    String password,
  ) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('username', username)
          .eq('password', password)
          .maybeSingle();

      if (response != null) {
        await _supabase
            .from('users')
            .update({'is_online': true})
            .eq('username', username);
      }

      return response;
    } catch (e) {
      print('Login xatosi: $e');
      return null;
    }
  }

  // Register
  static Future<bool> registerUser(String username, String password) async {
    try {
      await _supabase.from('users').insert({
        'username': username,
        'password': password,
        'score': 0,
        'is_online': false,
      });
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '23505') return false;
      print('Register xatosi: ${e.message}');
      return false;
    } catch (e) {
      print('Register xatosi: $e');
      return false;
    }
  }

  // Reyting
  static Future<List<Map<String, dynamic>>> getLeaderboard() async {
    try {
      final response = await _supabase
          .from('users')
          .select('username, score, is_online')
          .order('score', ascending: false)
          .limit(100);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Reyting xatosi: $e');
      return [];
    }
  }

  static Future<int> getUserRank(String username) async {
    try {
      final allUsers = await _supabase
          .from('users')
          .select('username, score')
          .order('score', ascending: false);

      for (int i = 0; i < allUsers.length; i++) {
        if (allUsers[i]['username'] == username) return i + 1;
      }
      return allUsers.length + 1;
    } catch (e) {
      print('Rank xatosi: $e');
      return 0;
    }
  }

  static Future<void> updateScore(String username, int newScore) async {
    try {
      final user = await _supabase
          .from('users')
          .select('score')
          .eq('username', username)
          .single();

      int currentScore = user['score'] ?? 0;

      if (newScore > currentScore) {
        await _supabase
            .from('users')
            .update({'score': newScore})
            .eq('username', username);
      }
    } catch (e) {
      print('Ball yangilash xatosi: $e');
    }
  }

  static Future<void> setOffline(String username) async {
    try {
      await _supabase
          .from('users')
          .update({'is_online': false})
          .eq('username', username);
    } catch (e) {
      print('Offline xatosi: $e');
    }
  }

  static Future<int> getUserScore(String username) async {
    try {
      final user = await _supabase
          .from('users')
          .select('score')
          .eq('username', username)
          .single();
      return user['score'] ?? 0;
    } catch (e) {
      print('Score xatosi: $e');
      return 0;
    }
  }

  static Future<List<Map<String, dynamic>>> getBooks() async {
    try {
      final response = await _supabase
          .from('books')
          .select('id, title, description, content')
          .order('id', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Kitoblar xatosi: $e');
      return [];
    }
  }
}
