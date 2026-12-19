import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'bottle.dart' show accent, ink, muted;

/// The centered completion dialog used by the HTML game, not an inline panel.
class WinOverlay extends StatelessWidget {
  const WinOverlay({
    super.key,
    required this.title,
    required this.copy,
    required this.nextLabel,
    required this.onNext,
  });

  final String title;
  final String copy;
  final String nextLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Semantics(
    scopesRoute: true,
    namesRoute: true,
    explicitChildNodes: true,
    label: 'Nível concluído',
    child: Stack(
      key: const ValueKey('win-overlay'),
      children: [
        Positioned.fill(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: const ColoredBox(color: Color(0xe007151b)),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) => Transform.translate(
                  offset: Offset(0, 25 * (1 - progress)),
                  child: Transform.scale(
                    scale: .92 + .08 * progress,
                    child: Opacity(opacity: progress, child: child),
                  ),
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(27, 34, 27, 29),
                  decoration: BoxDecoration(
                    color: const Color(0xff1f343a),
                    border: Border.all(color: const Color(0xff7b9c8e)),
                    borderRadius: BorderRadius.circular(29),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x99000000),
                        blurRadius: 90,
                        offset: Offset(0, 30),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '✦     ✧     ✦',
                        style: TextStyle(color: accent, fontSize: 43),
                      ),
                      const SizedBox(height: 17),
                      const Text(
                        'NÍVEL CONCLUÍDO',
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        copy,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 25),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(color: accent, width: 2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: FilledButton(
                          autofocus: true,
                          onPressed: onNext,
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: const Color(0xff17251d),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            nextLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
