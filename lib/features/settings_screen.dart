import 'package:material_ui/material_ui.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/reminders.dart';
import 'package:flutter_tests/core/services.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/features/onboarding_screen.dart';
import 'package:flutter_tests/widgets/metro.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsScreen extends StatelessWidget {
  /// Test ichidan ochilganda orqaga tugmasi kerak.
  final bool back;
  const SettingsScreen({super.key, this.back = false});

  static const _defaultReminder = 19 * 60;

  Future<void> _toggleReminder(BuildContext context, bool on) async {
    final s = AppState.instance;
    if (on && !await Reminders.requestPermission()) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('reminder_denied'))));
      }
      return;
    }
    s.setReminderAt(on ? _defaultReminder : null);
    await Reminders.refresh();
  }

  Future<void> _pickTime(BuildContext context) async {
    final s = AppState.instance;
    final now = s.reminderAt ?? _defaultReminder;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    s.setReminderAt(t.hour * 60 + t.minute);
    await Reminders.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => Column(
          children: [
            PageHeader(title: context.tr('settings'), back: back),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [Narrow(child: _items(context, s))],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _items(BuildContext context, AppState s) {
    final at = s.reminderAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (Reminders.supported) ...[
          const SizedBox(height: 12),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_rounded),
            title: Text(context.tr('reminders')),
            subtitle: Text(context.tr('reminders_desc')),
            value: at != null,
            onChanged: (v) => _toggleReminder(context, v),
          ),
          if (at != null)
            ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: Text(
                context.tr('reminder_time', {
                  'time':
                      '${(at ~/ 60).toString().padLeft(2, '0')}:'
                      '${(at % 60).toString().padLeft(2, '0')}',
                }),
              ),
              trailing: const Icon(Icons.edit_rounded, size: 20),
              onTap: () => _pickTime(context),
            ),
        ],
        _header(context, 'settings_language'),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: LanguagePicker(),
        ),
        _header(context, 'settings_appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              for (final (mode, icon, key) in const [
                (
                  ThemeMode.system,
                  Icons.brightness_auto_rounded,
                  'theme_system',
                ),
                (ThemeMode.light, Icons.light_mode_rounded, 'theme_light'),
                (ThemeMode.dark, Icons.dark_mode_rounded, 'theme_dark'),
              ])
                ButtonSegment(
                  value: mode,
                  icon: Icon(icon),
                  label: Text(
                    context.tr(key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setThemeMode(v.first),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.format_size_rounded),
          title: Text(context.tr('text_size')),
          subtitle: Slider(
            value: s.textScale,
            min: 0.85,
            max: 1.4,
            divisions: 11,
            label: '${(s.textScale * 100).round()}%',
            onChanged: s.setTextScale,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.tr('text_preview'),
            style: const TextStyle(fontSize: 18, height: 1.4),
          ),
        ),
        _header(context, 'settings_quiz'),
        for (final (icon, title, sub, value, set) in [
          (Icons.volume_up_rounded, 'sound', null, s.sound, s.setSound),
          (Icons.vibration_rounded, 'haptics', null, s.haptics, s.setHaptics),
          (
            Icons.fast_forward_rounded,
            'auto_next',
            'auto_next_desc',
            s.autoNext,
            s.setAutoNext,
          ),
          (
            Icons.shuffle_rounded,
            'shuffle',
            'shuffle_desc',
            s.shuffleAnswers,
            s.setShuffle,
          ),
        ])
          SwitchListTile(
            secondary: Icon(icon),
            title: Text(context.tr(title)),
            subtitle: sub == null ? null : Text(context.tr(sub)),
            value: value,
            onChanged: set,
          ),
        _header(context, 'about'),
        for (final (icon, key, action) in <(IconData, String, VoidCallback)>[
          (
            Icons.share_rounded,
            'share_app',
            () => shareText('${context.tr('share_app_text')}\n$kStoreUrl'),
          ),
          (Icons.star_rounded, 'rate_app', () => openLink(context, kStoreUrl)),
          (Icons.telegram, 'telegram', () => openLink(context, kTelegramUrl)),
          (
            Icons.mail_outline_rounded,
            'feedback',
            () => sendEmail(context, context.tr('feedback_subject'), ''),
          ),
          (
            Icons.privacy_tip_outlined,
            'privacy',
            () => openLink(context, kPrivacyUrl),
          ),
        ])
          ListTile(
            leading: Icon(icon),
            title: Text(context.tr(key)),
            onTap: action,
          ),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snap) => ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: Text(context.tr('version')),
            subtitle: Text(snap.data?.version ?? ''),
            onTap: () => showLicensePage(
              context: context,
              applicationName: context.tr('app_name'),
              applicationVersion: snap.data?.version,
              applicationLegalese:
                  '© ${DateTime.now().year} Complex Programmer',
            ),
          ),
        ),
        _header(context, 'settings_data'),
        ListTile(
          leading: const Icon(Icons.cleaning_services_rounded),
          title: Text(context.tr('clear_cache')),
          subtitle: Text(context.tr('clear_cache_desc')),
          onTap: () async {
            await Api.clearCache();
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(context.tr('done'))));
            }
          },
        ),
        ListTile(
          leading: Icon(
            Icons.delete_forever_rounded,
            color: context.colors.error,
          ),
          title: Text(
            context.tr('reset_progress'),
            style: TextStyle(color: context.colors.error),
          ),
          subtitle: Text(context.tr('reset_progress_desc')),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(ctx.tr('reset_progress')),
                content: Text(ctx.tr('reset_progress_confirm')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(ctx.tr('cancel')),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: kErrorColor,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(ctx.tr('delete')),
                  ),
                ],
              ),
            );
            if (ok == true) await s.resetAllProgress();
          },
        ),
      ],
    );
  }

  Widget _header(BuildContext context, String key) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
    child: Semantics(
      header: true,
      child: Text(
        context.tr(key),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
      ),
    ),
  );
}
