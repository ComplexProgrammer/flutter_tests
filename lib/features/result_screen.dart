import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/services.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/data/models.dart';
import 'package:flutter_tests/features/quiz_screen.dart';
import 'package:flutter_tests/features/review_screen.dart';
import 'package:flutter_tests/widgets/common.dart';
import 'package:flutter_tests/widgets/metro.dart';

class ResultScreen extends StatefulWidget {
  final ResultRecord record;
  final List<Question> questions;
  final Map<int, List<Answer>> options;
  final Map<int, int> picks;

  const ResultScreen({
    super.key,
    required this.record,
    required this.questions,
    required this.options,
    required this.picks,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  TopicRef? _next;

  ResultRecord get r => widget.record;

  @override
  void initState() {
    super.initState();
    _findNextTopic();
    if (r.percent >= 70) Sfx.right();
  }

  Future<void> _findNextTopic() async {
    try {
      final topics = (await Api.topics(r.ref.book.id)).data;
      final i = topics.indexWhere((t) => t.id == r.ref.topic.id);
      if (i >= 0 && i + 1 < topics.length && mounted) {
        setState(
          () => _next = TopicRef(
            group: r.ref.group,
            book: r.ref.book,
            topic: topics[i + 1],
          ),
        );
      }
    } catch (_) {}
  }

  void _restart() {
    if (r.mode == QuizMode.practice) {
      AppState.instance.resetTopic(r.ref.topic.id);
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(ref: r.ref, mode: r.mode),
      ),
    );
  }

  void _openNext() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(ref: _next!, mode: r.mode),
      ),
    );
  }

  void _review(ReviewFilter filter) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ReviewScreen(
        questions: widget.questions,
        options: widget.options,
        picks: widget.picks,
        initialFilter: filter,
      ),
    ),
  );

  void _share() {
    final lang = AppState.instance.lang;
    shareText(
      context.tr('share_result', {
        'percent': '${r.percent}',
        'topic': r.ref.topic.name.study(lang),
        'subject': r.ref.book.name.of(lang),
        'correct': '${r.correct}',
        'total': '${r.total}',
        'url': kStoreUrl,
      }),
    );
  }

  Win _window(Question q) {
    final id = widget.picks[q.id];
    if (id == null) return Win.off;
    return widget.options[q.id]!.any((a) => a.id == id && a.right)
        ? Win.on
        : Win.bad;
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppState.instance.lang;
    final mistakes = r.wrong + r.skipped;
    return Scaffold(
      body: Column(
        children: [
          SignHeader(
            padding: EdgeInsets.zero,
            maxWidth: double.infinity,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                      tooltip: context.tr('close'),
                      onPressed: () => Navigator.pop(context),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.share_rounded,
                        color: Colors.white,
                      ),
                      tooltip: context.tr('share'),
                      onPressed: _share,
                    ),
                  ],
                ),
                _NightRide(windows: widget.questions.map(_window).toList()),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                22,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [Narrow(child: _body(context, lang, mistakes))],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppLang lang, int mistakes) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        context.tr(gradeFor(r.percent)),
        style: const TextStyle(
          fontSize: 30,
          height: 1.1,
          letterSpacing: -0.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        '${r.ref.topic.name.study(lang)}, '
        '${context.tr(r.mode == QuizMode.exam ? 'mode_exam' : 'mode_practice').toLowerCase()}',
        style: TextStyle(color: context.mutedText, fontSize: 16, height: 1.35),
      ),
      const SizedBox(height: 18),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            _fact(context, '${r.correct}', 'legend_right', context.right),
            _fact(context, '${r.wrong}', 'legend_wrong', context.wrong),
            if (r.skipped > 0) _fact(context, '${r.skipped}', 'skipped', null),
            _fact(context, '${r.percent}%', 'accuracy', null),
            _fact(context, formatDuration(r.seconds), 'time', null),
          ],
        ),
      ),
      const Divider(height: 1),
      const SizedBox(height: 20),
      if (mistakes > 0) ...[
        FilledButton.icon(
          onPressed: () =>
              _review(r.wrong > 0 ? ReviewFilter.wrong : ReviewFilter.skipped),
          icon: const Icon(Icons.fact_check_rounded),
          label: Text(context.tr('review_mistakes', {'n': '$mistakes'})),
        ),
        const SizedBox(height: 10),
      ],
      if (_next != null) ...[
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: kLamp,
            foregroundColor: kInk,
          ),
          onPressed: _openNext,
          icon: const Icon(Icons.skip_next_rounded),
          label: Text(
            '${context.tr('next_topic')}: ${_next!.topic.name.study(lang)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 10),
      ],
      OutlinedButton.icon(
        onPressed: _restart,
        icon: const Icon(Icons.restart_alt_rounded),
        label: Text(context.tr('restart')),
      ),
      const SizedBox(height: 4),
      TextButton(
        onPressed: () => _review(ReviewFilter.all),
        child: Text(context.tr('review_all')),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('back_to_topics')),
      ),
    ],
  );

  Widget _fact(BuildContext context, String value, String key, Color? color) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Text(
              context.tr(key),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: context.mutedText),
            ),
          ],
        ),
      );
}

/// Tungi manzara: poyezd kirib keladi, yoniq derazalar — toʻgʻri javoblar.
class _NightRide extends StatelessWidget {
  final List<Win> windows;
  const _NightRide({required this.windows});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, c) {
          final width = min(c.maxWidth - 32, 460.0);
          return SizedBox(
            height: width * 0.185 + 88,
            width: c.maxWidth,
            child: CustomPaint(
              painter: const _MountainPainter(),
              child: Align(
                alignment: const Alignment(0, 0.92),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: still ? 0 : -1, end: 0),
                  duration: const Duration(milliseconds: 1100),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, child) => Transform.translate(
                    offset: Offset(v * c.maxWidth, 0),
                    child: child,
                  ),
                  child: SizedBox(
                    width: width,
                    child: Train(windows: windows),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MountainPainter extends CustomPainter {
  const _MountainPainter();

  static const _stars = [
    (0.08, 0.2),
    (0.22, 0.06),
    (0.36, 0.26),
    (0.55, 0.1),
    (0.68, 0.24),
    (0.81, 0.05),
    (0.93, 0.18),
    (0.14, 0.38),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final star = Paint()..color = const Color(0xB3FFFFFF);
    for (final (x, y) in _stars) {
      canvas.drawCircle(Offset(w * x, h * y), 1.6, star);
    }
    final hills = Path()
      ..moveTo(0, h * 0.62)
      ..lineTo(w * 0.14, h * 0.4)
      ..lineTo(w * 0.25, h * 0.54)
      ..lineTo(w * 0.4, h * 0.22)
      ..lineTo(w * 0.56, h * 0.56)
      ..lineTo(w * 0.72, h * 0.38)
      ..lineTo(w * 0.86, h * 0.55)
      ..lineTo(w, h * 0.42)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hills, Paint()..color = kNight2);
    final snow = Path()
      ..moveTo(w * 0.4, h * 0.22)
      ..lineTo(w * 0.352, h * 0.322)
      ..lineTo(w * 0.378, h * 0.3)
      ..lineTo(w * 0.4, h * 0.335)
      ..lineTo(w * 0.424, h * 0.3)
      ..lineTo(w * 0.448, h * 0.322)
      ..close();
    canvas.drawPath(snow, Paint()..color = kOnNight);
  }

  @override
  bool shouldRepaint(_MountainPainter old) => false;
}
