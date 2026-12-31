import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/data/models.dart';
import 'package:flutter_tests/features/quiz_screen.dart';
import 'package:flutter_tests/widgets/common.dart';
import 'package:flutter_tests/widgets/loader.dart';
import 'package:flutter_tests/widgets/metro.dart';

/// Fan yoʻli: har mavzu — bitta bekat.
class TopicsScreen extends StatefulWidget {
  final Group group;
  final Book book;
  const TopicsScreen({super.key, required this.group, required this.book});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen>
    with ApiLoader<TopicsScreen, List<Topic>> {
  final _search = TextEditingController();
  String _query = '';

  @override
  Future<ApiResult<List<Topic>>> fetch({bool force = false}) async {
    final res = await Api.topics(widget.book.id, force: force);
    if (!widget.book.isEnglish) return res;
    return ApiResult([
      for (final t in res.data) t.latin,
    ], fromCache: res.fromCache);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final lang = state.lang;
    final subject = Subject.of(widget.book.name.uz);
    return Scaffold(
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final topics = result?.data ?? const <Topic>[];
          final done = topics
              .where((t) => state.progressOf(t.id).completed)
              .length;
          return Column(
            children: [
              PageHeader(
                leading: SubjectBadge(subject),
                title: widget.book.name.of(lang),
                subtitle: topics.isEmpty
                    ? widget.group.name.of(lang)
                    : '${widget.group.name.of(lang)}, '
                          '${context.tr('topics_done', {'done': '$done', 'total': '${topics.length}'})}',
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => reload(force: true),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      offlineSliver(),
                      if (topics.length > 12)
                        SliverToBoxAdapter(
                          child: Narrow(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: SearchField(
                                controller: _search,
                                hint: context.tr('search_topic'),
                                onChanged: (v) => setState(
                                  () => _query = v.trim().toLowerCase(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      contentSliver(
                        skeleton: SliverList.builder(
                          itemCount: 8,
                          itemBuilder: (_, _) => const Narrow(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: Skeleton(height: 56),
                            ),
                          ),
                        ),
                        builder: (topics) => _line(context, topics, subject),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _line(BuildContext context, List<Topic> topics, Subject subject) {
    final state = AppState.instance;
    final list = topics
        .where(
          (t) =>
              _query.isEmpty ||
              t.name.study(state.lang).toLowerCase().contains(_query),
        )
        .toList();
    if (list.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyView(
          icon: Icons.search_off_rounded,
          text: context.tr(topics.isEmpty ? 'err_empty' : 'nothing_found'),
        ),
      );
    }
    // «Hozirgi bekat» — hali yakunlanmagan birinchi mavzu.
    final current = topics.indexWhere((t) => !state.progressOf(t.id).completed);
    return SliverPadding(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      sliver: SliverList.builder(
        itemCount: list.length,
        itemBuilder: (_, i) {
          final index = topics.indexOf(list[i]);
          return Narrow(
            child: _Station(
              ref: TopicRef(
                group: widget.group,
                book: widget.book,
                topic: list[i],
              ),
              color: context.isDark
                  ? Color.lerp(subject.color, Colors.white, 0.35)!
                  : subject.color,
              current: index == current,
              first: i == 0,
              last: i == list.length - 1,
              lineDone: i > 0 && state.progressOf(list[i - 1].id).completed,
            ),
          );
        },
      ),
    );
  }
}

class _Station extends StatelessWidget {
  final TopicRef ref;
  final Color color;
  final bool current, first, last;

  /// Oldingi bekatdan kelgan yoʻl oʻtilganmi.
  final bool lineDone;
  const _Station({
    required this.ref,
    required this.color,
    required this.current,
    required this.first,
    required this.last,
    required this.lineDone,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final p = s.progressOf(ref.topic.id);
    final fav = s.isFavorite(ref.topic.id);
    final status = p.completed
        ? context.tr('status_done', {'percent': '${p.percent}'})
        : p.started
        ? (p.total > 0
              ? context.tr('status_progress', {
                  'answered': '${p.answered}',
                  'total': '${p.total}',
                })
              : context.tr('status_started', {'answered': '${p.answered}'}))
        : null;
    return InkWell(
      onTap: () => showModeSheet(context, ref),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 64,
              child: CustomPaint(
                painter: _StationPainter(
                  color: color,
                  ground: context.colors.surface,
                  ring: context.isDark ? Colors.white : kInk,
                  done: p.completed,
                  fraction: p.completed ? 1 : p.fraction,
                  current: current,
                  first: first,
                  last: last,
                  lineDone: lineDone,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ref.topic.name.study(s.lang),
                      style: TextStyle(
                        fontSize: current ? 18 : 17,
                        height: 1.25,
                        fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                    if (status != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 14,
                            color: context.mutedText,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: context.tr(fav ? 'fav_remove' : 'fav_add'),
              onPressed: () => s.toggleFavorite(ref),
              icon: Icon(
                fav ? Icons.star_rounded : Icons.star_border_rounded,
                color: fav ? context.warn : context.colors.outline,
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class _StationPainter extends CustomPainter {
  final Color color, ground, ring;
  final bool done, current, first, last, lineDone;
  final double fraction;
  _StationPainter({
    required this.color,
    required this.ground,
    required this.ring,
    required this.done,
    required this.fraction,
    required this.current,
    required this.first,
    required this.last,
    required this.lineDone,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final soft = Color.alphaBlend(color.withValues(alpha: 0.38), ground);
    Paint line(bool passed) => Paint()
      ..color = passed ? color : soft
      ..strokeWidth = 9;
    if (!first) canvas.drawLine(Offset(c.dx, -1), c, line(lineDone));
    if (!last) canvas.drawLine(c, Offset(c.dx, size.height + 1), line(done));
    if (current) {
      canvas.drawCircle(c, 16, Paint()..color = ring);
      canvas.drawCircle(c, 11.5, Paint()..color = ground);
      canvas.drawCircle(c, 7.5, Paint()..color = kLamp);
      return;
    }
    canvas.drawCircle(c, 12, Paint()..color = done ? color : soft);
    canvas.drawCircle(c, 7.5, Paint()..color = ground);
    if (done) {
      final tick = Path()
        ..moveTo(c.dx - 4, c.dy + 0.2)
        ..lineTo(c.dx - 1, c.dy + 3.2)
        ..lineTo(c.dx + 4.2, c.dy - 3);
      canvas.drawPath(
        tick,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.6,
      );
    } else if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 9.75),
        -1.5708,
        6.2832 * fraction,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5,
      );
    }
  }

  @override
  bool shouldRepaint(_StationPainter old) => true;
}
