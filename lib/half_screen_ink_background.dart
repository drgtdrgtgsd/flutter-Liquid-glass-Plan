import 'package:flutter/material.dart';

/// Zero-`saveLayer` "Half-Screen Ink Melt" background.
///
/// Renders a wallpaper over the upper `heightRatio` of the screen and smoothly
/// melts it into pure `#000000` black using a direct foreground black gradient
/// (visually identical to `ShaderMask(BlendMode.dstIn)` over black, with zero
/// offscreen buffer cost) and caches the entire background in one `RepaintBoundary`.
class HalfScreenInkBackground extends StatelessWidget {
  final ImageProvider? backgroundImage;
  final Widget child;
  final double heightRatio;
  final double darkMaskOpacity;

  const HalfScreenInkBackground({
    super.key,
    required this.backgroundImage,
    required this.child,
    this.heightRatio = 0.56,
    this.darkMaskOpacity = 0.08,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Colors.black),
                  if (backgroundImage != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: screenHeight * heightRatio,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image(
                            image: backgroundImage!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x00000000),
                                  Color(0x00000000),
                                  Color(0x19000000),
                                  Color(0x66000000),
                                  Color(0xBF000000),
                                  Color(0xEF000000),
                                  Color(0xFF000000),
                                ],
                                stops: [0.0, 0.50, 0.68, 0.82, 0.92, 0.97, 1.0],
                              ),
                            ),
                          ),
                          if (darkMaskOpacity > 0)
                            ColoredBox(
                              color: Colors.black.withValues(alpha: darkMaskOpacity),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
