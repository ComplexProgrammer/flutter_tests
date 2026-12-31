import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/data/models.dart';
import 'package:flutter_tests/features/quiz_screen.dart';
import 'package:flutter_tests/features/topics_screen.dart';
import 'package:flutter_tests/widgets/common.dart';
import 'package:flutter_tests/widgets/loader.dart';
import 'package:flutter_tests/widgets/metro.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with ApiLoader<HomeScreen, List<Group>> {
  final _state = AppState.instance;
  int _refresh = 0;

  @override
  Future<ApiResult<List<Group>>> fetch({bool force = false}) async {
    final r = await Api.groups(force: force);
    r.data.sort((a, b) => a.number.compareTo(b.number));
    return r;
  }

  Group? get _group {
    final groups = result?.data;
    if (groups == null || groups.isEmpty) return null;
    return groups.firstWhere(
      (g) => g.number == _state.grade,
      orElse: () => groups.first,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final group = _group;
        final page = RefreshIndicator(
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () async {
            await reload(force: true);
            if (mounted) setState(() => _refresh++);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _Today(group: group)),
              offlineSliver(),
              contentSliver(
                skeleton: const SliverToBoxAdapter(child: SubjectsSkeleton()),
                builder: (groups) => group == null
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyView(
                          icon: Icons.inbox_rounded,
                          text: context.tr('err_empty'),
                        ),
                      )
                    : SliverToBoxAdapter(
                        child: Narrow(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _GradePicker(groups: groups, current: group),
                              _Subjects(
                                key: ValueKey((group.id, _refresh)),
                                group: group,
                                force: _refresh > 0,
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
              if (_state.favorites.isNotEmpty)
                SliverToBoxAdapter(
                  child: Narrow(child: _Favorites(items: _state.favorites)),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        );
        // Sahifa surilganda matn soat va batareya ostiga kirmasin.
        return Stack(
          children: [
            page,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top,
              child: const ColoredBox(color: kNight),
            ),
          ],
        );
      },
    ),
  );
}

/// Kunlik maqsad: oʻnta deraza va davom ettirish tugmasi.
class _Today extends StatelessWidget {
  final Group? group;
  const _Today({required this.group});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final n = s.answeredToday;
    final ref = s.lastSession;
    final resume = ref != null && !s.progressOf(ref.topic.id).completed;
    final streak = s.currentStreak;
    return SignHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('app_name'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (streak > 0) ...[
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: kLamp,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          context.tr('week_streak', {'n': '$streak'}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: kOnNight, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              resume
                  ? ref.topic.name.study(s.lang)
                  : context.tr(n >= kDailyGoal ? 'today' : 'today_goal'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 29,
                height: 1.1,
                letterSpacing: -0.6,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            n >= kDailyGoal
                ? context.tr('goal_done', {'n': '$n'})
                : n == 0
                ? context.tr('goal_start')
                : context.tr('goal_left', {
                    'n': '$n',
                    'left': '${kDailyGoal - n}',
                  }),
            style: const TextStyle(color: kOnNight, fontSize: 16, height: 1.35),
          ),
          const SizedBox(height: 16),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Train(
                windows: [
                  for (var i = 0; i < kDailyGoal; i++)
                    i < n
                        ? Win.on
                        : i == n
                        ? Win.now
                        : Win.off,
                ],
              ),
            ),
          ),
          if (resume) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: kLamp,
                foregroundColor: kInk,
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizScreen(ref: ref, mode: QuizMode.practice),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                '${context.tr('continue_test')}: ${ref.book.name.of(s.lang)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GradePicker extends StatelessWidget {
  final List<Group> groups;
  final Group current;
  const _GradePicker({required this.groups, required this.current});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Row(
      children: [
        for (final g in groups)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GradeButton(
              label: context.tr('grade_n', {'n': '${g.number}'}),
              selected: g.id == current.id,
              onTap: () => AppState.instance.setGrade(g.number),
            ),
          ),
      ],
    ),
  );
}

class GradeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const GradeButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (context.isDark ? kLamp : kNight)
        : context.colors.surfaceContainer;
    final fg = selected
        ? (context.isDark ? kInk : Colors.white)
        : context.colors.onSurface;
    return Semantics(
      selected: selected,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
                child: Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Subjects extends StatefulWidget {
  final Group group;
  final bool force;
  const _Subjects({super.key, required this.group, required this.force});

  @override
  State<_Subjects> createState() => _SubjectsState();
}

class _SubjectsState extends State<_Subjects>
    with ApiLoader<_Subjects, List<Book>> {
  @override
  Future<ApiResult<List<Book>>> fetch({bool force = false}) =>
      Api.books(widget.group.id, force: force || widget.force);

  @override
  Widget build(BuildContext context) {
    if (loading && result == null) return const SubjectsSkeleton();
    if (result == null) {
      return ErrorView(error: error ?? 'unknown', onRetry: reload);
    }
    final lang = AppState.instance.lang;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in result!.data)
            _SubjectCard(
              key: ValueKey(b.id),
              group: widget.group,
              book: b,
              force: widget.force,
            ),
          if (!lang.isUzbek)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('uz_only'),
                style: TextStyle(color: context.mutedText),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatefulWidget {
  final Group group;
  final Book book;
  final bool force;
  const _SubjectCard({
    super.key,
    required this.group,
    required this.book,
    required this.force,
  });

  @override
  State<_SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends State<_SubjectCard> {
  List<Topic>? _topics;

  @override
  void initState() {
    super.initState();
    Api.topics(widget.book.id, force: widget.force).then((r) {
      if (mounted) setState(() => _topics = r.data);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppState.instance,
    builder: (context, _) => _card(context),
  );

  Widget _card(BuildContext context) {
    final s = AppState.instance;
    final subject = Subject.of(widget.book.name.uz);
    final topics = _topics;
    final done = topics?.where((t) => s.progressOf(t.id).completed).length ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  TopicsScreen(group: widget.group, book: widget.book),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            child: Row(
              children: [
                SubjectBadge(subject, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.book.name.of(s.lang),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (topics != null)
                            Text(
                              done == 0
                                  ? context.tr('stations', {
                                      'n': '${topics.length}',
                                    })
                                  : context.tr('stations_done', {
                                      'done': '$done',
                                      'total': '${topics.length}',
                                    }),
                              style: TextStyle(
                                color: context.mutedText,
                                fontSize: 14,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LineStrip(
                        total: topics?.length ?? 0,
                        done: done,
                        color: context.isDark
                            ? Color.lerp(subject.color, Colors.white, 0.35)!
                            : subject.color,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SubjectsSkeleton extends StatelessWidget {
  const SubjectsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Narrow(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          for (var i = 0; i < 5; i++) ...[
            const Skeleton(height: 78),
            const SizedBox(height: 10),
          ],
        ],
      ),
    ),
  );
}

class _Favorites extends StatelessWidget {
  final List<TopicRef> items;
  const _Favorites({required this.items});

  @override
  Widget build(BuildContext context) {
    final lang = AppState.instance.lang;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(context.tr('favorites')),
        for (final ref in items)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: SubjectBadge(Subject.of(ref.book.name.uz), size: 36),
            title: Text(
              ref.topic.name.study(lang),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${ref.book.name.of(lang)}, ${ref.group.name.of(lang)}',
            ),
            onTap: () => showModeSheet(context, ref),
          ),
      ],
    );
  }
}
