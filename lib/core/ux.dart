// Vifaa vidogo vya UX vinavyotumika kote kwenye app.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'theme.dart';

// ---------------------------------------------------------------------------
// Namba za upana sawa (tabular): bei, saa na hesabu hazitikisiki zikibadilika.
// ---------------------------------------------------------------------------
// Namba ndogo kwa sans, kila tarakimu ikiwa na upana sawa.
const tabular = TextStyle(fontFamily: sans, fontFeatures: [FontFeature.tabularFigures()]);

// Namba kubwa (hesabu ya leo, kiasi cha order): nzito, tarakimu za upana sawa.
const display = TextStyle(
  fontFamily: serif,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.8,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Namba za upana sawa ndani ya maandishi ya kawaida (sans), kwa sentensi ndefu.
const tabularSans = TextStyle(fontFamily: sans, fontFeatures: [FontFeature.tabularFigures()]);

// ---------------------------------------------------------------------------
// Kona laini za mfululizo (superellipse, kama iOS) badala ya robo-duara.
// ---------------------------------------------------------------------------
OutlinedBorder smooth(double radius) => RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius));

ShapeDecoration smoothBox({required Color color, required BorderRadiusGeometry radius, List<BoxShadow>? shadows}) =>
    ShapeDecoration(
      color: color,
      shape: RoundedSuperellipseBorder(borderRadius: radius),
      shadows: shadows,
    );

// ---------------------------------------------------------------------------
// Idempotency: kitambulisho cha mteja (UUID v4) kwa kila kitu kinachoundwa.
// Database inakataa nakala ya pili yenye client_id ileile, kwa hiyo kubonyeza
// mara mbili hakuundi order au ujumbe mara mbili.
// ---------------------------------------------------------------------------
final _rng = Random.secure();

String newClientId() {
  final b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

// ---------------------------------------------------------------------------
// Picha ndogo sana (upana 24px) ya kuonyesha kwa blur wakati picha kubwa inapakia.
// Inahifadhiwa kama base64 kwenye database (~1 KB).
// ---------------------------------------------------------------------------
String? tinyThumb(Uint8List bytes) {
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final small = img.copyResize(decoded, width: 24);
    return base64Encode(img.encodeJpg(small, quality: 60));
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Skeleton loaders: umbo la maudhui halisi badala ya spinner.
// ---------------------------------------------------------------------------
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});
  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return widget.child;
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

class Bone extends StatelessWidget {
  const Bone({super.key, this.width, this.height = 12, this.radius = 6, this.circle = false});
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.09);
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: circle
          ? BoxDecoration(color: c, shape: BoxShape.circle)
          : smoothBox(color: c, radius: BorderRadius.circular(radius)),
    );
  }
}

/// Orodha ya mistari ya skeleton (kwa channels, timu, n.k.).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.rows = 6, this.leading = 44, this.square = false});
  final int rows;
  final double leading;
  final bool square;

  static const _widths = [0.62, 0.45, 0.7, 0.52, 0.66, 0.4, 0.58];

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rows,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              square ? Bone(width: leading, height: leading, radius: 14) : Bone(height: leading, circle: true),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: c.maxWidth * 0.35, height: 14),
                      const SizedBox(height: 8),
                      Bone(width: c.maxWidth * _widths[i % _widths.length], height: 11),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton ya kadi za orders.
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    return Skeleton(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        itemBuilder: (_, i) => Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: line)),
          ),
          child: LayoutBuilder(
            builder: (_, c) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Bone(width: c.maxWidth * (i.isEven ? 0.45 : 0.38), height: 16),
                    const Spacer(),
                    const Bone(width: 56, height: 20, radius: 10),
                  ],
                ),
                const SizedBox(height: 8),
                Bone(width: c.maxWidth * 0.6, height: 12),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Bone(width: c.maxWidth * 0.5, height: 12),
                    const Spacer(),
                    const Bone(width: 72, height: 14),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton ya jumbe za chat (viputo kushoto na kulia).
class SkeletonBubbles extends StatelessWidget {
  const SkeletonBubbles({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final other = scheme.surfaceContainerLow;
    final mine = scheme.primaryContainer;
    const sizes = [
      (false, 220.0, 48.0),
      (false, 160.0, 40.0),
      (true, 200.0, 40.0),
      (false, 260.0, 64.0),
      (true, 140.0, 40.0),
    ];
    return Skeleton(
      child: ListView(
        reverse: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final (isMine, w, h) in sizes)
            Align(
              alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: w,
                height: h,
                margin: EdgeInsets.fromLTRB(isMine ? 48 : 44, 4, isMine ? 10 : 48, 4),
                decoration: smoothBox(color: isMine ? mine : other, radius: BorderRadius.circular(18)),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Vichwa vilivyosawazishwa: mistari ya urefu unaokaribiana, bila neno moja
// likibaki peke yake kwenye mstari wa mwisho (kama CSS text-wrap: balance).
// ---------------------------------------------------------------------------
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, this.style, this.textAlign = TextAlign.start, this.maxLines});
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final max = c.maxWidth;
        if (!max.isFinite) return Text(text, style: style, textAlign: textAlign, maxLines: maxLines);
        int lines(double w) {
          final tp = TextPainter(
            text: TextSpan(text: text, style: effective),
            textDirection: dir,
            textScaler: scaler,
          )..layout(maxWidth: w);
          final n = tp.computeLineMetrics().length;
          tp.dispose();
          return n;
        }

        final target = lines(max);
        var width = max;
        if (target > 1) {
          // Upana mdogo kabisa unaoweka idadi ileile ya mistari.
          var lo = max / target, hi = max;
          for (var i = 0; i < 12; i++) {
            final mid = (lo + hi) / 2;
            if (lines(mid) > target) {
              lo = mid;
            } else {
              hi = mid;
            }
          }
          width = hi.ceilToDouble();
        }
        final align = switch (textAlign) {
          TextAlign.center => Alignment.topCenter,
          TextAlign.end || TextAlign.right => Alignment.topRight,
          _ => Alignment.topLeft,
        };
        return Align(
          alignment: align,
          widthFactor: 1,
          child: SizedBox(
            width: width,
            child: Text(text, style: style, textAlign: textAlign, maxLines: maxLines),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Undo toast badala ya "Una uhakika?": kitendo kinasubiri sekunde 5, na
// kinaweza kurudishwa. Kisipotenduliwa, [commit] inaitwa.
// ---------------------------------------------------------------------------
Future<void> undoable(
  BuildContext context, {
  required String message,
  required Future<void> Function() commit,
  VoidCallback? onUndo,
  Duration wait = const Duration(seconds: 5),
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  var undone = false;
  final controller = messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: wait,
      behavior: SnackBarBehavior.floating,
      persist: false,
      action: SnackBarAction(
        label: 'Tendua',
        onPressed: () {
          undone = true;
          onUndo?.call();
        },
      ),
    ),
  );
  await controller.closed;
  if (!undone) await commit();
}

// ---------------------------------------------------------------------------
// Warm editorial: ukurasa wa daftari, na kalamu ya wino kwa maelezo binafsi.
// ---------------------------------------------------------------------------

/// Kadi ya daftari: weupe, mstari hafifu, bila kivuli.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.color,
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    return Container(
      margin: margin,
      padding: padding,
      // Kadi nyeupe yenye kivuli laini (giza: mstari hafifu badala ya kivuli).
      decoration: BoxDecoration(
        color: color ?? t.card,
        borderRadius: BorderRadius.circular(radius),
        border: t.cardShadow.isEmpty ? Border.all(color: t.line) : null,
        boxShadow: t.cardShadow,
      ),
      child: child,
    );
  }
}

/// Kitufe tulivu cha daftari: wino juu ya weupe (au kinyume). Kikibonyezwa
/// kinashuka kidogo (scale) na kurudi; kinafanya kazi kwa kibodi pia.
class NoteButton extends StatefulWidget {
  const NoteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = true,
    this.expand = false,
    this.height = 46,
    this.flyingPlane = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;
  final bool expand;
  final double height;

  /// Badala ya [icon]: ndege ya karatasi inayoruka na kurudi kwa mzunguko.
  final bool flyingPlane;

  @override
  State<NoteButton> createState() => _NoteButtonState();
}

class _NoteButtonState extends State<NoteButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    final enabled = widget.onPressed != null;
    final bg = !enabled ? t.hover : (widget.filled ? Tone.navy : t.card);
    final fg = !enabled ? t.faint : (widget.filled ? Colors.white : t.ink);
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.flyingPlane) ...[
          FlyingPlane(color: fg, animate: enabled),
          const SizedBox(width: 8),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: sans, color: fg, fontWeight: FontWeight.w500, fontSize: 14.5),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: AnimatedScale(
        scale: _down && enabled ? 0.97 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: widget.filled && enabled ? null : Border.all(color: t.line),
            boxShadow: widget.filled && enabled
                ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 6, offset: Offset(0, 2))]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onPressed,
              onHighlightChanged: (v) => setState(() => _down = v),
              borderRadius: BorderRadius.circular(12),
              hoverColor: (widget.filled ? t.bg : t.ink).withValues(alpha: 0.06),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mstari hafifu wa daftari.
class NoteRule extends StatelessWidget {
  const NoteRule({super.key, this.indent = 0, this.color});
  final double indent;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: indent),
    child: Container(height: 1, color: color ?? Tone.of(context).line),
  );
}

/// Mstari mdogo wa maelezo (tarehe, kidokezo, tahadhari): kijivu tulivu,
/// au nyekundu kwa tahadhari.
class Callout extends StatelessWidget {
  const Callout(this.text, {super.key, this.size = 20, this.color, this.red = false, this.textAlign, this.maxLines});
  final String text;
  final double size;
  final Color? color;
  final bool red;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final t = Tone.of(context);
    return Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: sans,
        fontSize: size * 0.68,
        height: 1.4,
        fontWeight: red ? FontWeight.w500 : FontWeight.w400,
        color: color ?? (red ? t.redPen : t.muted),
      ),
    );
  }
}

/// Ndege ya karatasi inayoruka: inatulia, inapaa juu-kulia na kupotea nje ya
/// kisanduku chake, kisha inarudi kutoka chini-kushoto. Inarudia bila kikomo.
/// Mfumo ukiomba mwendo mdogo (reduce motion), inabaki imetulia.
class FlyingPlane extends StatefulWidget {
  const FlyingPlane({super.key, required this.color, this.size = 18, this.animate = true});
  final Color color;
  final double size;
  final bool animate;

  @override
  State<FlyingPlane> createState() => _FlyingPlaneState();
}

class _FlyingPlaneState extends State<FlyingPlane> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  // Mwelekeo wa kuruka: sawa na pua ya ndege (imeinama ~25° juu).
  static const _dir = Offset(1, -0.47);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FlyingPlane old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !reduce) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.size + 6;
    final travel = box * 1.1;
    return SizedBox.square(
      dimension: box,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = _c.value;
            Offset pos;
            double opacity;
            double scale;
            if (t < 0.28) {
              // Imetulia, ikielea kidogo juu-chini.
              pos = Offset(0, -1.2 * sin(t / 0.28 * pi));
              opacity = 1;
              scale = 1;
            } else if (t < 0.6) {
              // Inapaa: inaongeza kasi ikiondoka.
              final k = Curves.easeInCubic.transform((t - 0.28) / 0.32);
              pos = _dir * travel * k;
              opacity = 1 - Curves.easeIn.transform(k);
              scale = 1 - 0.25 * k;
            } else if (t < 0.66) {
              // Imefichwa nje ya kisanduku.
              pos = -_dir * travel;
              opacity = 0;
              scale = 0.75;
            } else if (t < 0.92) {
              // Inarudi kutoka chini-kushoto na kutua katikati.
              final k = Curves.easeOutCubic.transform((t - 0.66) / 0.26);
              pos = -_dir * travel * (1 - k);
              opacity = Curves.easeOut.transform(k);
              scale = 0.75 + 0.25 * k;
            } else {
              pos = Offset.zero;
              opacity = 1;
              scale = 1;
            }
            return Transform.translate(
              offset: pos,
              child: Opacity(
                opacity: opacity.clamp(0, 1),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
          child: Center(
            child: Transform.rotate(
              angle: -0.44, // pua ya ndege ielekee juu-kulia
              child: Icon(Icons.send_rounded, size: widget.size, color: widget.color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mtetemo mdogo wa kifaa (Taptic Engine kwenye iPhone), kama app za Apple:
/// kitendo kimefanikiwa, kimeshindwa, au mguso mwepesi. Hauna athari kwenye web.
abstract final class Haptics {
  static void tap() => HapticFeedback.selectionClick();
  static void sent() => HapticFeedback.lightImpact();
  static void success() => HapticFeedback.mediumImpact();
  static void error() => HapticFeedback.heavyImpact();
}
