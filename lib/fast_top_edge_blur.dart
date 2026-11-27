import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Zero-`toImageSync` Impeller GPU progressive top-edge blur.
///
/// Renders ONLY the top `height` strip with a 2-pass separable hardware-bilinear
/// Gaussian shader (`shaders/top_edge_blur.frag`) via `ImageFilter.compose`,
/// keeping 120Hz scrolling smooth and fully compatible with `GlassQuality.premium`
/// cards scrolling underneath.
class FastTopEdgeBlur extends StatefulWidget {
  /// Logical height of the top progressive blur strip (typically `topPad + 64`).
  final double height;

  /// Maximum Gaussian blur sigma at the top edge in logical pixels.
  final double sigma;

  /// Scrollable content underneath the progressive blur.
  final Widget child;

  const FastTopEdgeBlur({
    super.key,
    required this.height,
    this.sigma = 22.0,
    required this.child,
  });

  static ui.FragmentProgram? _program;
  static bool _loading = false;

  /// Call once in `main()` before `runApp` to avoid first-frame shader hitching.
  static Future<void> precache() async {
    if (_program != null || _loading) return;
    _loading = true;
    try {
      _program = await ui.FragmentProgram.fromAsset('shaders/top_edge_blur.frag');
    } catch (e) {
      debugPrint('[FastTopEdgeBlur] shader load skipped: $e');
    } finally {
      _loading = false;
    }
  }

  @override
  State<FastTopEdgeBlur> createState() => _FastTopEdgeBlurState();
}

class _FastTopEdgeBlurState extends State<FastTopEdgeBlur> {
  ui.FragmentShader? _shaderX;
  ui.FragmentShader? _shaderY;
  ui.ImageFilter? _composedFilter;
  double? _lastBandHeightPx;
  double? _lastSigmaPx;

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported && FastTopEdgeBlur._program == null) {
      FastTopEdgeBlur.precache().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _disposeShaders() {
    _shaderX?.dispose();
    _shaderY?.dispose();
    _shaderX = null;
    _shaderY = null;
    _composedFilter = null;
  }

  @override
  void dispose() {
    _disposeShaders();
    super.dispose();
  }

  void _ensureFilter(double bandHeightPx, double sigmaPx) {
    if (_composedFilter != null &&
        _lastBandHeightPx == bandHeightPx &&
        _lastSigmaPx == sigmaPx) {
      return;
    }
    final program = FastTopEdgeBlur._program;
    if (program == null) return;

    _disposeShaders();

    final xShader = program.fragmentShader();
    final yShader = program.fragmentShader();

    // Slots 0, 1: u_size (populated automatically by Impeller)
    // Slot 2: u_band_height_px
    // Slot 3: u_sigma_px
    // Slots 4, 5: u_direction
    xShader
      ..setFloat(0, 1.0)
      ..setFloat(1, 1.0)
      ..setFloat(2, bandHeightPx)
      ..setFloat(3, sigmaPx)
      ..setFloat(4, 1.0)
      ..setFloat(5, 0.0);

    yShader
      ..setFloat(0, 1.0)
      ..setFloat(1, 1.0)
      ..setFloat(2, bandHeightPx)
      ..setFloat(3, sigmaPx)
      ..setFloat(4, 0.0)
      ..setFloat(5, 1.0);

    _shaderX = xShader;
    _shaderY = yShader;
    _lastBandHeightPx = bandHeightPx;
    _lastSigmaPx = sigmaPx;

    _composedFilter = ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(yShader),
      inner: ui.ImageFilter.shader(xShader),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ui.ImageFilter.isShaderFilterSupported || FastTopEdgeBlur._program == null) {
      return widget.child;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final effectiveHeight = widget.height + 6.0;
    final bandHeightPx = (effectiveHeight * dpr).clamp(1.0, 4096.0);
    final sigmaPx = (widget.sigma * dpr).clamp(0.0, 56.0);

    _ensureFilter(bandHeightPx, sigmaPx);
    final filter = _composedFilter;
    if (filter == null) return widget.child;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: effectiveHeight,
          child: IgnorePointer(
            child: ClipRect(
              // IMPORTANT: Use standalone BackdropFilter (NOT BackdropFilter.grouped)
              // so sibling LiquidGlassLayers scrolling underneath are included in the blur!
              child: BackdropFilter(
                filter: filter,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
