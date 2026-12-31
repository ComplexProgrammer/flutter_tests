import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tests/core/theme.dart';

/// Tun koʻki peshtaxta, tagida platformaning sariq chizigʻi. Status bar ham shu rangda.
class SignHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double maxWidth;
  const SignHeader({
    super.key,
    required this.child,
    this.maxWidth = kContentWidth,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 18),
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: kNight,
          child: SafeArea(
            bottom: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: padding,
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(color: Colors.white),
                    child: IconTheme.merge(
                      data: const IconThemeData(color: Colors.white),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const TactileEdge(),
      ],
    ),
  );
}

/// Orqaga tugmasi, nom va amallar bilan ichki sahifa peshtaxtasi.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? bottom;
  final bool back;
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.back = true,
  });

  @override
  Widget build(BuildContext context) => SignHeader(
    padding: EdgeInsets.fromLTRB(back ? 6 : 20, back ? 6 : 14, 8, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (back) const BackButton(color: Colors.white),
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        height: 1.15,
                        letterSpacing: -0.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kOnNight,
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
        if (bottom != null)
          Padding(
            padding: EdgeInsets.fromLTRB(back ? 14 : 0, 12, 12, 0),
            child: bottom,
          ),
      ],
    ),
  );
}

class TactileEdge extends StatelessWidget {
  const TactileEdge({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(size: Size.fromHeight(10), painter: _EdgePainter()),
  );
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = kLamp);
    final dot = Paint()..color = const Color(0xFFC99512);
    for (var x = 5.0; x < size.width; x += 10) {
      canvas.drawCircle(Offset(x, size.height / 2), 2.2, dot);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => false;
}

enum Win { off, on, bad, now }

/// Uch vagonli poyezd: har deraza — bitta savol.
class Train extends StatelessWidget {
  final List<Win> windows;
  final Color stripe;
  const Train({super.key, required this.windows, this.stripe = kLine});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (_, c) => CustomPaint(
        size: Size(c.maxWidth, c.maxWidth * 0.185),
        painter: _TrainPainter(windows, stripe),
      ),
    ),
  );
}

class _TrainPainter extends CustomPainter {
  final List<Win> windows;
  final Color stripe;
  _TrainPainter(this.windows, this.stripe);

  @override
  void paint(Canvas canvas, Size size) {
    if (windows.isEmpty) return;
    final u = size.width / 393; // chizma oʻlchami: 393 × 72
    final n = windows.length;
    final cars = n < 3 ? 1 : 3;
    final counts = [
      for (var i = 0; i < cars; i++) n ~/ cars + (i < n % cars ? 1 : 0),
    ];
    const gap = 6.0, side = 11.0, nose = 24.0;
    final space = 393 - gap * (cars - 1) - side * 2 * cars - nose;
    final slot = space / n; // deraza va oraligʻi
    final body = Paint()..color = const Color(0xFFF4F7FC);
    canvas.drawRect(
      Rect.fromLTWH(0, 69 * u, size.width, 2.5 * u),
      Paint()..color = const Color(0xFF7C93BD),
    );
    var x = 0.0, index = 0;
    for (var c = 0; c < cars; c++) {
      final last = c == cars - 1;
      final w = side * 2 + slot * counts[c] + (last ? nose : 0);
      final rect = Rect.fromLTWH(x * u, 2 * u, w * u, 56 * u);
      final r = Radius.circular(8 * u);
      final shape = RRect.fromRectAndCorners(
        rect,
        topLeft: r,
        bottomLeft: r,
        topRight: last ? Radius.elliptical(34 * u, 46 * u) : r,
        bottomRight: r,
      );
      canvas.drawRRect(shape, body);
      canvas.save();
      canvas.clipRRect(shape);
      canvas.drawRect(
        Rect.fromLTWH(x * u, 43 * u, w * u, 6 * u),
        Paint()..color = stripe,
      );
      canvas.restore();
      for (final wx in [x + 30, x + w - (last ? 44 : 30)]) {
        canvas.drawCircle(
          Offset(wx * u, 64 * u),
          5 * u,
          Paint()..color = const Color(0xFF7C93BD),
        );
      }
      final ww = (slot * 0.8).clamp(3.0, 25.0);
      for (var i = 0; i < counts[c]; i++, index++) {
        final wr = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (x + side + slot * i + (slot - ww) / 2) * u,
            11 * u,
            ww * u,
            24 * u,
          ),
          Radius.circular(5 * u),
        );
        paintWindow(canvas, wr, windows[index], u);
      }
      x += w + gap;
    }
  }

  static void paintWindow(Canvas canvas, RRect r, Win state, double u) {
    canvas.drawRRect(
      r,
      Paint()
        ..color = switch (state) {
          Win.on => kLamp,
          Win.bad => const Color(0xFFE0614F),
          Win.off || Win.now => kWindowOff,
        },
    );
    if (state == Win.now) {
      canvas.drawRRect(
        r.deflate(1.2 * u),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * u
          ..color = kLamp,
      );
    }
  }

  @override
  bool shouldRepaint(_TrainPainter old) =>
      old.windows != windows || old.stripe != stripe;
}

/// Savollar qatori peshtaxtada: yoniq — toʻgʻri, qizil — xato, oq — hozirgisi.
class WindowBar extends StatelessWidget {
  final List<Win> windows;
  final int current;
  const WindowBar({super.key, required this.windows, required this.current});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, c) {
        final n = windows.length;
        final gap = n > 14 ? 3.0 : 5.0;
        final w = ((c.maxWidth - gap * (n - 1)) / n).clamp(3.0, 24.0);
        return Row(
          children: [
            for (var i = 0; i < n; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: w,
                height: 22,
                margin: EdgeInsets.only(right: i == n - 1 ? 0 : gap),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(w < 10 ? 2 : 6),
                  color: switch (windows[i]) {
                    Win.on => kLamp,
                    Win.bad => const Color(0xFFE0614F),
                    _ => i == current ? Colors.white : kWindowOff,
                  },
                  border: i == current
                      ? Border.all(color: Colors.white, width: w < 10 ? 1 : 2.5)
                      : null,
                ),
              ),
          ],
        );
      },
    ),
  );
}

class SubjectBadge extends StatelessWidget {
  final Subject subject;
  final double size;
  const SubjectBadge(this.subject, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: subject.color,
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white.withValues(alpha: context.isDark ? 0.25 : 0),
        width: 1.5,
      ),
    ),
    child: Icon(subject.icon, color: Colors.white, size: size * 0.56),
  );
}

/// Fan yoʻlining kichik chizmasi: bekatlar soni va oʻtilgani.
class LineStrip extends StatelessWidget {
  final int total;
  final int done;
  final Color color;
  const LineStrip({
    super.key,
    required this.total,
    required this.done,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, 14),
      painter: _LineStripPainter(
        total,
        done,
        color,
        Theme.of(context).cardTheme.color ?? context.colors.surface,
      ),
    ),
  );
}

class _LineStripPainter extends CustomPainter {
  final int total, done;
  final Color color, ground;
  _LineStripPainter(this.total, this.done, this.color, this.ground);

  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) return;
    final y = size.height / 2;
    final r = total > 24 ? 3.0 : 5.0;
    final step = total == 1 ? 0.0 : (size.width - r * 2) / (total - 1);
    final soft = Color.alphaBlend(color.withValues(alpha: 0.38), ground);
    double at(int i) => r + step * i;
    canvas.drawLine(
      Offset(at(0), y),
      Offset(at(total - 1), y),
      Paint()
        ..color = soft
        ..strokeWidth = 4,
    );
    if (done > 1) {
      canvas.drawLine(
        Offset(at(0), y),
        Offset(at(done - 1), y),
        Paint()
          ..color = color
          ..strokeWidth = 4,
      );
    }
    for (var i = 0; i < total; i++) {
      final c = Offset(at(i), y);
      canvas.drawCircle(c, r, Paint()..color = i < done ? color : soft);
      if (i >= done) canvas.drawCircle(c, r - 2, Paint()..color = ground);
    }
  }

  @override
  bool shouldRepaint(_LineStripPainter old) =>
      old.total != total ||
      old.done != done ||
      old.color != color ||
      old.ground != ground;
}

/// Matn bilan sahifa mazmuni keng ekranda ham bitta ustunda turadi.
class Narrow extends StatelessWidget {
  final Widget child;
  const Narrow({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: kContentWidth),
      child: child,
    ),
  );
}
