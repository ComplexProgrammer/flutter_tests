import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/features/home_screen.dart';
import 'package:flutter_tests/features/shell.dart';
import 'package:flutter_tests/widgets/metro.dart';

/// Birinchi ochilish: til va sinf, boshqa savol yoʻq.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const grades = [5, 6, 7, 8, 9, 10, 11];
  bool _gradeStep = false;

  void _finish(int grade) {
    AppState.instance
      ..setGrade(grade)
      ..setOnboardingSeen();
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_gradeStep,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) setState(() => _gradeStep = false);
    },
    child: Scaffold(
      body: ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) => Column(
          children: [
            SignHeader(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('app_name'),
                    style: const TextStyle(
                      fontSize: 32,
                      height: 1.1,
                      letterSpacing: -0.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('goal_start'),
                    style: const TextStyle(color: kOnNight, fontSize: 17),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Train(
                        windows: [
                          for (var i = 0; i < kDailyGoal; i++)
                            i < (_gradeStep ? 7 : 4) ? Win.on : Win.off,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Narrow(
                  child: _gradeStep ? _grade(context) : _language(context),
                ),
              ),
            ),
            if (!_gradeStep)
              SafeArea(
                top: false,
                child: Narrow(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => setState(() => _gradeStep = true),
                        child: Text(context.tr('next')),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _heading(BuildContext context, String title, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(title),
          style: const TextStyle(
            fontSize: 25,
            height: 1.15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr(text),
          style: TextStyle(color: context.mutedText, fontSize: 16, height: 1.4),
        ),
      ],
    ),
  );

  Widget _language(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(context, 'onb_lang_title', 'onb_lang_text'),
      const LanguagePicker(),
    ],
  );

  Widget _grade(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(context, 'onb_grade_title', 'onb_grade_text'),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final g in grades)
            GradeButton(
              label: context.tr('grade_n', {'n': '$g'}),
              selected: AppState.instance.grade == g,
              onTap: () => _finish(g),
            ),
        ],
      ),
    ],
  );
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return RadioGroup<AppLang>(
      groupValue: state.lang,
      onChanged: (v) => state.setLang(v!),
      child: Column(
        children: [
          for (final l in AppLang.menu)
            RadioListTile<AppLang>(
              value: l,
              contentPadding: EdgeInsets.zero,
              title: Text(
                l.label.replaceAll('ʻ', '‘'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
