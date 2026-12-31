import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/reminders.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/data/models.dart';
import 'package:flutter_tests/main.dart';
import 'package:flutter_tests/widgets/question_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _named(int id, String uz, [Map<String, dynamic>? extra]) =>
    {
      'id': id,
      'name_uz_uz': uz,
      'name_uz_crl': '',
      'name_ru_ru': 'ru $uz',
      'name_en_us': 'en $uz',
      ...?extra,
    };

TopicRef _ref(int topicId) => TopicRef(
  group: Group.fromJson(_named(1, '5-sinf', {'number': 5})),
  book: Book.fromJson(_named(2, 'Adabiyot', {'group_id': 1})),
  topic: Topic.fromJson(_named(topicId, 'Mavzu $topicId', {'number': 1})),
);

Object _server(Uri url) => switch (url.pathSegments[1]) {
  'GetGroups' => [
    for (final n in [5, 7]) _named(n, '$n-sinf', {'number': n}),
  ],
  'GetBooks' => [
    _named(20, 'Algebra', {'group_id': 7}),
  ],
  'GetTopics' => [
    _named(136, 'Köpaytuvçilarga ajratiş', {'number': 1, 'book_id': 20}),
    _named(137, 'Uzun nomli mavzu: ' * 6, {'number': 2, 'book_id': 20}),
  ],
  _ => [
    for (final q in [1, 2])
      _named(q, 'Savol $q', {
        'number': q,
        'answers': [
          for (final a in [1, 2, 3])
            _named(q * 10 + a, 'Javob $a', {'right': a == 2}),
        ],
      }),
  ],
};

void main() {
  group('models', () {
    test('LocalizedText falls back to Uzbek when a language is empty', () {
      final t = Topic.fromJson(_named(3, 'Hikmat'));
      expect(t.name.of(AppLang.uz), 'Hikmat');
      expect(t.name.of(AppLang.uzCrl), 'Hikmat');
      expect(t.name.of(AppLang.ru), 'ru Hikmat');
    });

    test('English topics keep their original spelling in Cyrillic', () {
      final json = {..._named(3, 'At home'), 'name_uz_crl': 'Ат ҳоме'};
      final ref = TopicRef(
        group: _ref(1).group,
        book: Book.fromJson(_named(2, 'Ingliz tili')),
        topic: Topic.fromJson(json),
      );
      expect(ref.topic.name.study(AppLang.uzCrl), 'At home');
    });

    test('messy spaces and look-alike characters are cleaned', () {
      final t = Topic.fromJson(_named(3, ' Ma`lumotlar  tah\u00adlili 5ᵒ '));
      expect(t.name.of(AppLang.uz), 'Ma’lumotlar tahlili 5°');
    });

    test('TopicRef and QuizData survive a JSON round trip', () {
      final ref = _ref(7);
      final back = TopicRef.fromJson(jsonDecode(jsonEncode(ref.toJson())));
      expect(back.topic.id, 7);
      expect(back.book.name.of(AppLang.en), 'en Adabiyot');

      final quiz = QuizData(
        questions: [
          Question.fromJson(_named(10, 'Savol', {'number': 1, 'image': null})),
        ],
        answers: {
          10: [
            Answer.fromJson(_named(100, 'Javob', {'right': true})),
          ],
        },
      );
      final q2 = QuizData.fromJson(jsonDecode(jsonEncode(quiz.toJson())));
      expect(q2.questions.single.image, '');
      expect(q2.answers[10]!.single.right, isTrue);
    });
  });

  group('AppState', () {
    test('migrates legacy answers without duplicating them', () async {
      SharedPreferences.setMockInitialValues({
        'selected_answers': jsonEncode([
          {
            'topicId': 1,
            'questionId': 11,
            'answerId': 5,
            'right': true,
            'time': 15,
          },
          {
            'topicId': 1,
            'questionId': 11,
            'answerId': 5,
            'right': true,
            'time': 15,
          },
          {
            'topicId': 1,
            'questionId': 12,
            'answerId': 6,
            'right': false,
            'time': 15,
          },
        ]),
      });
      final s = await AppState.load();
      s.setTopicQuestions(1, {11, 12, 13, 14});
      final p = s.progressOf(1);
      expect(p.answered, 2);
      expect(p.correct, 1);
      expect(p.completed, isFalse);

      // Reloading must not double the answers (old app bug).
      final again = await AppState.load();
      expect(again.progressOf(1).answered, 2);
    });

    test('records answers once, tracks streak and completion', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      s.setTopicQuestions(9, {1, 2});
      s.recordAnswer(9, 1, 10, true);
      s.recordAnswer(9, 1, 11, false); // second tap is ignored
      s.recordAnswer(9, 2, 20, false);
      expect(s.progressOf(9).completed, isTrue);
      expect(s.answersFor(9)[1]!.right, isTrue);
      expect(s.answeredToday, 2);
      expect(s.currentStreak, 1);
      expect(s.accuracy, 50);
      expect(s.completedTopics, 1);

      s.resetTopic(9);
      expect(s.progressOf(9).started, isFalse);
    });

    test('answers to hidden questions leave the count', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      for (final id in [1, 2, 3]) {
        s.recordAnswer(9, id, id * 10, true);
      }
      s.setTopicQuestions(9, {1, 7, 8});
      expect(s.progressOf(9).answered, 1);
      expect(s.progressOf(9).completed, isFalse);
      expect((await AppState.load()).progressOf(9).answered, 1);
    });

    test('grade comes from the last session of an older version', () async {
      SharedPreferences.setMockInitialValues({
        'p.last': jsonEncode(_ref(7).toJson()),
        's.lang': 0,
      });
      expect((await AppState.load()).grade, 5);
    });

    test('favorites toggle and persist', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await AppState.load();
      s.toggleFavorite(_ref(5));
      expect((await AppState.load()).isFavorite(5), isTrue);
      AppState.instance.toggleFavorite(_ref(5));
      expect(AppState.instance.favorites, isEmpty);
    });
  });

  test('server text follows the chosen spelling', () {
    expect(
      toOldLatin('Köpaytuvçilarga ajratiş, ŞAHAR, Şahar, oğil'),
      'Ko‘paytuvchilarga ajratish, SHAHAR, Shahar, og‘il',
    );
    expect(
      toNewLatin('Toʻgʻri javob, Choʻl, Shahar'),
      'Töğri javob, Çöl, Şahar',
    );
    final t = Topic.fromJson({
      ..._named(3, 'Söz birikmasi'),
      'name_uz_crl': 'Сўз бирикмаси',
    });
    expect(t.name.study(AppLang.ru), 'So‘z birikmasi');
    expect(t.name.study(AppLang.uzNew), 'Söz birikmasi');
    expect(t.name.study(AppLang.uzCrl), 'Сўз бирикмаси');
  });

  test('reminders: three days, skipping a finished or past day', () {
    final now = DateTime(2026, 12, 31, 12);
    expect(Reminders.times(now, 19 * 60).map((d) => '${d.day}.${d.hour}'), [
      '31.19',
      '1.19',
      '2.19',
    ]);
    expect(Reminders.times(now, 8 * 60).first, DateTime(2027, 1, 1, 8));
    expect(
      Reminders.times(now, 19 * 60, doneToday: true).first,
      DateTime(2027, 1, 1, 19),
    );
  });

  group('screens fit', () {
    for (final (name, size, scale, lang) in [
      ('small phone', const Size(320, 568), 1.0, AppLang.uz),
      ('large text', const Size(360, 740), 1.4, AppLang.ru),
      ('landscape', const Size(740, 360), 1.0, AppLang.uzNew),
      ('tablet', const Size(1280, 800), 1.0, AppLang.uzCrl),
    ]) {
      testWidgets(name, (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({
          's.textScale': scale,
          's.lang': lang.index,
          's.sound': false,
        });
        final s = await AppState.load();
        Api.init(s.prefs);
        Api.client = MockClient(
          (r) async =>
              http.Response.bytes(utf8.encode(jsonEncode(_server(r.url))), 200),
        );
        await tester.pumpWidget(const SchoolTestsApp());
        await tester.pumpAndSettle();
        await tester.tap(find.text(translate(lang, 'next')));
        await tester.pumpAndSettle();
        final grade = find.text(translate(lang, 'grade_n', {'n': '7'}));
        await tester.ensureVisible(grade);
        await tester.tap(grade);
        await tester.pumpAndSettle();
        expect(s.grade, 7);

        final subject = Topic.fromJson(_named(1, 'Algebra')).name.of(lang);
        await tester.scrollUntilVisible(
          find.text(subject),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(subject).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(subject).first);
        await tester.pumpAndSettle();
        final topic = find.text(
          Topic.fromJson(_named(1, 'Köpaytuvçilarga ajratiş')).name.study(lang),
        );
        await tester.ensureVisible(topic);
        await tester.tap(topic);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(translate(lang, 'mode_practice')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(translate(lang, 'mode_practice')));
        await tester.pumpAndSettle();

        for (var i = 0; i < 2; i++) {
          final option = find.text('Javob ${i == 0 ? 2 : 1}').hitTestable();
          await tester.ensureVisible(
            find.text('Javob ${i == 0 ? 2 : 1}').first,
          );
          await tester.pumpAndSettle();
          await tester.tap(option.first);
          await tester.pumpAndSettle(const Duration(seconds: 2));
        }
        await tester.tap(find.text(translate(lang, 'finish')).last);
        await tester.pumpAndSettle();
        expect(find.text(translate(lang, 'grade_ok')), findsOneWidget);
        expect(s.history.single.correct, 1);

        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        for (final key in ['stats', 'settings']) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(translate(lang, key)),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.pump(const Duration(seconds: 5));
      });
    }
  });

  test('every translation has all four languages', () {
    for (final key in translationKeys) {
      for (final lang in AppLang.values) {
        expect(translate(lang, key), isNotEmpty, reason: '$key/$lang');
      }
    }
    expect(
      translate(AppLang.en, 'question_of', {'n': '2', 'total': '9'}),
      'Question 2 of 9',
    );
  });

  testWidgets('practice question reveals the correct answer after a pick', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.load();
    final q = Question.fromJson(_named(1, 'Poytaxt qaysi?'));
    final options = [
      Answer.fromJson(_named(1, 'Samarqand')),
      Answer.fromJson(_named(2, 'Toshkent', {'right': true})),
    ];
    int? picked;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => QuestionView(
              question: q,
              options: options,
              pickedId: picked,
              reveal: true,
              onPick: (a) => setState(() => picked = a.id),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Poytaxt qaysi?'), findsOneWidget);
    await tester.tap(find.text('Samarqand'));
    await tester.pumpAndSettle();

    expect(picked, 1);
    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(
      find.text(translate(AppLang.uz, 'feedback_wrong', {'letter': 'B'})),
      findsOneWidget,
    );
  });
}
