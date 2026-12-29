import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/consumer_theme.dart';

class ConsumerIntro extends StatefulWidget {
  const ConsumerIntro({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  State<ConsumerIntro> createState() => _ConsumerIntroState();
}

class _ConsumerIntroState extends State<ConsumerIntro>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2770),
  );

  double _progress(double start, double end) => Curves.easeInOutCubic.transform(
    ((_animation.value - start) / (end - start)).clamp(0.0, 1.0),
  );

  void _advance() {
    if (_animation.isAnimating) return;
    if (_animation.isCompleted) {
      widget.onContinue();
    } else {
      _animation.forward();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                final opening = _progress(0, .36);
                final comparing = _progress(.40, .70);
                final branding = _progress(.71, 1);
                final completed = _animation.isCompleted;
                final playing = _animation.isAnimating;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: _advance,
                      child: SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Opacity(
                              opacity: 1 - branding,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  _layer('base'),
                                  Opacity(
                                    opacity: opening,
                                    child: Transform.translate(
                                      offset: Offset(0, 14 * (1 - opening)),
                                      child: _layer('sun'),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: opening,
                                    child: Transform.scale(
                                      scale: .90 + .10 * opening,
                                      child: _layer('produce'),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: 1 - opening,
                                    child: Transform.translate(
                                      offset: Offset(0, -16 * opening),
                                      child: _layer('shutter'),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: comparing,
                                    child: Transform.translate(
                                      offset: Offset(14 * (1 - comparing), 0),
                                      child: _layer('compare'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Opacity(
                              opacity: branding,
                              child: ExcludeSemantics(
                                excluding: !completed,
                                child: Transform.scale(
                                  scale: .88 + .12 * branding,
                                  child: _brand(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      completed
                          ? 'Continue to sign in'
                          : !playing
                          ? 'Tap to start'
                          : _animation.value < .40
                          ? 'Opening the market…'
                          : _animation.value < .71
                          ? 'Comparing prices…'
                          : 'Welcome to Palengke IQ',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Tooltip(
                      message: completed
                          ? 'Continue to sign in'
                          : 'Play the market animation',
                      child: SizedBox.square(
                        dimension: 64,
                        child: FilledButton(
                          onPressed: playing ? null : _advance,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          child: playing
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  completed
                                      ? Icons.arrow_forward_rounded
                                      : Icons.touch_app_outlined,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _stepDot(active: !completed),
                        const SizedBox(width: 6),
                        _stepDot(active: completed),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _layer(String name) => SvgPicture.asset(
    'assets/intro/market-$name.svg',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );

  Widget _brand(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 82,
        height: 82,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ConsumerColors.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SvgPicture.asset(
          'assets/icons/market-brand.svg',
          theme: const SvgTheme(currentColor: Colors.white),
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Palengke IQ',
        style: Theme.of(context).textTheme.headlineLarge,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );

  Widget _stepDot({required bool active}) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: active ? 17 : 6,
    height: 6,
    decoration: BoxDecoration(
      color: active ? ConsumerColors.primary : ConsumerColors.orangeBorder,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
