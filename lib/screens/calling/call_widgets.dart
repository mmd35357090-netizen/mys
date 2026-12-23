import 'package:foap/helper/imports/common_import.dart';

/// Avatar with soft rings that grow and fade (used while a call is ringing).
class PulseAvatar extends StatefulWidget {
  final Widget child;
  final double size;
  final Color color;
  final bool animate;
  final double boxFactor;

  const PulseAvatar(
      {super.key,
      required this.child,
      required this.size,
      required this.color,
      this.animate = true,
      this.boxFactor = 1.75});

  @override
  State<PulseAvatar> createState() => _PulseAvatarState();
}

class _PulseAvatarState extends State<PulseAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant PulseAvatar old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.animate && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _ring(double phase) {
    final double t = (_c.value + phase) % 1.0;
    return Opacity(
      opacity: (1.0 - t) * 0.35,
      child: Container(
        width: widget.size * (1.0 + t * 0.7),
        height: widget.size * (1.0 + t * 0.7),
        decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double box = widget.size * widget.boxFactor;
    return SizedBox(
      width: box,
      height: box,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (widget.animate) ...[_ring(0.0), _ring(0.5)],
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// "Slide to answer" control: drag the green button to the end to accept.
class SlideToAnswer extends StatefulWidget {
  final VoidCallback onAnswer;
  final String label;

  const SlideToAnswer(
      {super.key, required this.onAnswer, this.label = 'Slide to answer'});

  @override
  State<SlideToAnswer> createState() => _SlideToAnswerState();
}

class _SlideToAnswerState extends State<SlideToAnswer> {
  static const double _thumb = 64;
  double _dx = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final double maxDx = (box.maxWidth - _thumb - 8).clamp(1.0, 2000.0);
      return Container(
        height: 72,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(left: 56),
                child: Opacity(
                  opacity: (1.0 - (_dx / maxDx)).clamp(0.0, 1.0),
                  child: Text(
                    '${widget.label}  \u00BB',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration:
                  _dragging ? Duration.zero : const Duration(milliseconds: 200),
              left: 4 + _dx,
              top: 4,
              child: GestureDetector(
                onHorizontalDragStart: (_) => setState(() => _dragging = true),
                onHorizontalDragUpdate: (d) => setState(() {
                  _dx = (_dx + d.delta.dx).clamp(0.0, maxDx).toDouble();
                }),
                onHorizontalDragEnd: (_) {
                  final bool done = _dx > maxDx * 0.8;
                  setState(() {
                    _dragging = false;
                    _dx = 0;
                  });
                  if (done) widget.onAnswer();
                },
                child: Container(
                  width: _thumb,
                  height: _thumb,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Color(0xFF22C55E)),
                  child: const Icon(Icons.call, color: Colors.white, size: 30),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Shown only for calls that really are end-to-end encrypted (own WebRTC calls).
void showCallSecurityInfo() {
  Get.dialog(
    AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.lock_rounded, size: 22, color: Color(0xFF22C55E)),
          SizedBox(width: 8),
          Expanded(child: Text('End-to-End Encrypted')),
        ],
      ),
      content: const Text(
          'Audio and video for this call are end-to-end encrypted. Only you and the other participant can see or hear it.'),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('OK')),
      ],
    ),
  );
}

class EncryptionBadge extends StatelessWidget {
  final Color color;

  const EncryptionBadge({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: showCallSecurityInfo,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_rounded, size: 14, color: color),
          const SizedBox(width: 5),
          Text('End-to-End Encrypted',
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(width: 4),
          Icon(Icons.info_outline_rounded, size: 14, color: color),
        ],
      ),
    );
  }
}

/// Top row of the connected call: minimize button and, when true, the encryption badge.
class CallTopBar extends StatelessWidget {
  final bool encrypted;
  final Color color;
  final VoidCallback onMinimize;
  final VoidCallback? onPip;

  const CallTopBar(
      {super.key,
      required this.encrypted,
      required this.color,
      required this.onMinimize,
      this.onPip});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
        child: Row(
          children: [
            IconButton(
              onPressed: onMinimize,
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 32, color: color),
            ),
            Expanded(
              child: Center(
                child: encrypted ? EncryptionBadge(color: color) : const SizedBox(),
              ),
            ),
            onPip == null
                ? const SizedBox(width: 48)
                : IconButton(
                    onPressed: onPip,
                    icon: Icon(Icons.picture_in_picture_alt_rounded,
                        size: 24, color: color),
                  ),
          ],
        ),
      ),
    );
  }
}
