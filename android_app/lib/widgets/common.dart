import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Displays the official generated SVR SmartFill AI brand logo emblem.
class SvrLogo extends StatelessWidget {
  final double size;
  final bool showGlow;
  const SvrLogo({super.key, this.size = 42, this.showGlow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.25),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: SvrColors.lime.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.25),
        child: Image.asset(
          'assets/images/svr_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: size,
            height: size,
            color: SvrColors.navy,
            alignment: Alignment.center,
            child: Text(
              'SVR',
              style: TextStyle(
                color: SvrColors.lime,
                fontSize: size * 0.30,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusPill.forStatus(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
      case 'approved':
      case 'owner':
      case 'connected':
      case 'imported':
        return StatusPill(
          label: status.replaceAll('_', ' ').toUpperCase(),
          color: SvrColors.success,
          icon: Icons.check_circle_rounded,
        );
      case 'review':
      case 'needs_review':
      case 'pending_review':
      case 'admin':
        return StatusPill(
          label: status.replaceAll('_', ' ').toUpperCase(),
          color: SvrColors.warning,
          icon: Icons.schedule_rounded,
        );
      case 'draft':
      case 'staff':
      case 'hr_supervisor':
        return StatusPill(
          label: status.replaceAll('_', ' ').toUpperCase(),
          color: SvrColors.cobalt,
          icon: Icons.edit_note_rounded,
        );
      case 'archived':
      case 'individual':
        return StatusPill(
          label: status.replaceAll('_', ' ').toUpperCase(),
          color: const Color(0xFF64748B),
        );
      default:
        return StatusPill(
          label: status.replaceAll('_', ' ').toUpperCase(),
          color: SvrColors.violet,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.35,
            ),
          ),
        ],
      ),
    );
  }
}

class IssueCard extends StatelessWidget {
  final ValidationIssue issue;
  const IssueCard({super.key, required this.issue});

  @override
  Widget build(BuildContext context) {
    final color = issue.severity == 'error'
        ? SvrColors.danger
        : issue.severity == 'warning'
            ? SvrColors.warning
            : SvrColors.cobalt;
    final icon = issue.severity == 'error'
        ? Icons.error_outline_rounded
        : Icons.warning_amber_rounded;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: AppTheme.isDark(context) ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(issue.title,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
                const SizedBox(height: 2),
                Text(issue.detail, style: const TextStyle(fontSize: 11.5, height: 1.35)),
                if (issue.suggestion != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Fix: ${issue.suggestion}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.muted(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedCounter extends StatelessWidget {
  final int value;
  final TextStyle style;
  const AnimatedCounter({super.key, required this.value, required this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => Text('${val.round()}', style: style),
    );
  }
}

class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final Color color;
  final Color trackColor;
  final Widget? center;

  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 74,
    this.color = SvrColors.lime,
    this.trackColor = const Color(0x33FFFFFF),
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _RingPainter(value, color, trackColor),
            child: Center(child: center),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  _RingPainter(this.value, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.5;
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    final progPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, 0, pi * 2, false, trackPaint);
    canvas.drawArc(rect, -pi / 2, pi * 2 * value, false, progPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

class StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;
  const StaggeredEntrance({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index.clamp(0, 6) * 55)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

class SafetyBanner extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color? accent;
  const SafetyBanner({
    super.key,
    required this.text,
    this.icon = Icons.verified_user_outlined,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final c = accent ?? SvrColors.cobalt;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.withValues(alpha: AppTheme.isDark(context) ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.42,
                color: AppTheme.isDark(context) ? SvrColors.darkText : SvrColors.navyMid,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: SvrColors.cobalt.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 32, color: SvrColors.cobalt),
            ),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppTheme.muted(context), height: 1.4),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class VoiceWaveform extends StatefulWidget {
  final bool active;
  final Color color;
  const VoiceWaveform({super.key, required this.active, this.color = SvrColors.lime});

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bars = 24;
    return SizedBox(
      height: 54,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(bars, (i) {
              final phase = (_ctrl.value * pi * 2) + (i * 0.44);
              final factor = widget.active
                  ? (0.28 + 0.72 * ((sin(phase) + 1) / 2) * (1 - (i - bars / 2).abs() / (bars * 0.7)))
                  : 0.16;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                margin: const EdgeInsets.symmetric(horizontal: 2.2),
                width: 4.3,
                height: max(7.0, 50.0 * factor),
                decoration: BoxDecoration(
                  color: widget.active ? widget.color : widget.color.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

String relativeTime(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}
