import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_tests/data/models.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const baseUrl = 'https://complexprogrammer.uz';

enum ApiError { network, timeout, server, empty }

class ApiException implements Exception {
  final ApiError error;
  const ApiException(this.error);

  /// l10n key describing the error.
  String get messageKey => switch (error) {
    ApiError.network => 'err_network',
    ApiError.timeout => 'err_timeout',
    ApiError.server => 'err_server',
    ApiError.empty => 'err_empty',
  };

  @override
  String toString() => 'ApiException($error)';
}

class ApiResult<T> {
  final T data;

  /// True when the network failed and the data came from the offline cache.
  final bool fromCache;

  const ApiResult(this.data, {this.fromCache = false});
}

/// Thin client for the test server with an offline cache in SharedPreferences.
class Api {
  @visibleForTesting
  static http.Client client = http.Client();
  static const _timeout = Duration(seconds: 12);
  static const _quizCacheTtl = Duration(days: 3);
  static const _listCacheTtl = Duration(hours: 12);
  static late SharedPreferences _prefs;

  static void init(SharedPreferences prefs) => _prefs = prefs;

  static Future<ApiResult<List<Group>>> groups({bool force = false}) =>
      _list('tests/GetGroups/?type_id=2', Group.fromJson, force);

  static Future<ApiResult<List<Book>>> books(
    int groupId, {
    bool force = false,
  }) => _list('tests/GetBooks/?group_id=$groupId', Book.fromJson, force);

  static Future<ApiResult<List<Topic>>> topics(
    int bookId, {
    bool force = false,
  }) async {
    final res = await _list(
      'tests/GetTopics/?book_id=$bookId',
      Topic.fromJson,
      force,
    );
    res.data.sort((a, b) => a.number.compareTo(b.number));
    return res;
  }

  /// Loads all questions of a topic together with all their answers in one
  /// request, so the quiz works without further requests (and offline next time).
  static Future<ApiResult<QuizData>> quiz(
    int topicId, {
    bool forceRefresh = false,
  }) async {
    final key = 'cache:quiz:$topicId';
    final cached = _readCache(key);
    QuizData? cachedQuiz;
    if (cached != null) {
      try {
        cachedQuiz = QuizData.fromJson(
          Map<String, dynamic>.from(cached['data']),
        );
      } catch (_) {
        cachedQuiz = null;
      }
    }
    if (!forceRefresh &&
        cachedQuiz != null &&
        cachedQuiz.questions.isNotEmpty &&
        _fresh(cached!, _quizCacheTtl)) {
      return ApiResult(cachedQuiz);
    }

    try {
      final raw = await _getJson(
        'tests/GetQuestions/?topic_id=$topicId&with_answers=1',
      ) as List;
      final questions = <Question>[];
      final answers = <int, List<Answer>>{};
      for (final e in raw) {
        final json = Map<String, dynamic>.from(e);
        final q = Question.fromJson(json);
        final options =
            ((json['answers'] as List?) ?? const [])
                .map((a) => Answer.fromJson(Map<String, dynamic>.from(a)))
                .toList()
              ..sort(
                (a, b) =>
                    a.number != b.number ? a.number - b.number : a.id - b.id,
              );
        if (options.length < 2) continue; // variantsiz savolni yechib boʻlmaydi
        questions.add(q);
        answers[q.id] = options;
      }
      questions.sort((a, b) => a.number.compareTo(b.number));
      if (questions.isEmpty) throw const ApiException(ApiError.empty);
      final quiz = QuizData(questions: questions, answers: answers);
      _writeCache(key, quiz.toJson());
      return ApiResult(quiz);
    } on ApiException {
      if (cachedQuiz != null) return ApiResult(cachedQuiz, fromCache: true);
      rethrow;
    }
  }

  static Future<ApiResult<List<T>>> _list<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
    bool force,
  ) async {
    final key = 'cache:$path';
    final saved = force ? null : _readCache(key);
    if (saved != null && _fresh(saved, _listCacheTtl)) {
      return ApiResult(_parseList(saved['data'], parse));
    }
    try {
      final raw = await _getJson(path);
      _writeCache(key, raw);
      return ApiResult(_parseList(raw, parse));
    } on ApiException {
      final cached = _readCache(key);
      if (cached != null) {
        return ApiResult(_parseList(cached['data'], parse), fromCache: true);
      }
      rethrow;
    }
  }

  static List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) parse,
  ) => (raw as List).map((e) => parse(Map<String, dynamic>.from(e))).toList();

  static Future<dynamic> _getJson(String path) async {
    try {
      final res = await client
          .get(Uri.parse('$baseUrl/$path'))
          .timeout(_timeout);
      if (res.statusCode != 200) throw const ApiException(ApiError.server);
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(ApiError.timeout);
    } on http.ClientException {
      throw const ApiException(ApiError.network);
    } on FormatException {
      throw const ApiException(ApiError.server);
    } catch (e) {
      debugPrint('Api error on $path: $e');
      throw const ApiException(ApiError.network);
    }
  }

  static bool _fresh(Map<String, dynamic> cached, Duration ttl) =>
      DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch((cached['savedAt'] as int?) ?? 0),
      ) <
      ttl;

  static Map<String, dynamic>? _readCache(String key) {
    final s = _prefs.getString(key);
    if (s == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  static void _writeCache(String key, dynamic data) {
    _prefs.setString(
      key,
      jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'data': data,
      }),
    );
  }

  static Future<void> clearCache() async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith('cache:'))) {
      await _prefs.remove(k);
    }
  }
}
