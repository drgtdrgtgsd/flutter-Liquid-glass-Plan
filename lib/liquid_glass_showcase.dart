import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'fast_top_edge_blur.dart';
import 'half_screen_ink_background.dart';

/// Complete showcase demonstrating:
/// 1. `GlassBackdropScope` shared backdrop capture
/// 2. `FastTopEdgeBlur` 120Hz progressive top blur
/// 3. `AdaptiveLiquidGlassLayer` merging multiple `GlassQuality.premium` cards into 1 GPU pass
/// 4. Q-弹 / 拖弹 `GlassButton.custom` & `GlassIconButton` with `stretch` + `resistance`
/// 5. `BackdropFilter.grouped` lightweight frosted category pills
/// 6. `GlassBottomBar` with `GlassInteractionBehavior.full`
class LiquidGlassShowcasePage extends StatefulWidget {
  final ImageProvider? wallpaper;

  const LiquidGlassShowcasePage({super.key, this.wallpaper});

  @override
  State<LiquidGlassShowcasePage> createState() => _LiquidGlassShowcasePageState();
}

class _LiquidGlassShowcasePageState extends State<LiquidGlassShowcasePage> {
  static const _cardGlassSettings = LiquidGlassSettings(
    thickness: 20,
    blur: 3,
    chromaticAberration: 0.05,
    lightIntensity: 0.6,
    refractiveIndex: 1.45,
    ambientStrength: 1.0,
    glassColor: Color(0x331C1C1E),
  );

  int _tabIndex = 0;
  int _selectedPill = 0;
  static const _pills = ['全部', '推荐', '热门', '收藏'];

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final headerHeight = topPad + 60.0;

    return GlassBackdropScope(
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        extendBody: true,
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // 1. Half-screen ink background + 120Hz GPU progressive top blur
            Positioned.fill(
              child: FastTopEdgeBlur(
                height: headerHeight + 4.0,
                sigma: 22.0,
                child: HalfScreenInkBackground(
                  backgroundImage: widget.wallpaper,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16, headerHeight + 12, 16, bottomPad + 100),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            // 2. Single merged GPU layer for multiple GlassQuality.premium cards
                            AdaptiveLiquidGlassLayer(
                              quality: GlassQuality.premium,
                              blendAmount: 0.0,
                              settings: _cardGlassSettings,
                              child: Column(
                                children: [
                                  GlassCard(
                                    quality: GlassQuality.premium,
                                    shape: const LiquidRoundedSuperellipse(borderRadius: 24),
                                    padding: const EdgeInsets.all(20),
                                    child: const SizedBox(
                                      height: 120,
                                      width: double.infinity,
                                      child: Center(
                                        child: Text(
                                          'Merged Premium Liquid Glass Card',
                                          style: TextStyle(color: Colors.white, fontSize: 16),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: List.generate(
                                      4,
                                      (i) => Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(right: i == 3 ? 0 : 10),
                                          child: GlassCard(
                                            quality: GlassQuality.premium,
                                            shape: const LiquidRoundedSuperellipse(borderRadius: 20),
                                            padding: const EdgeInsets.symmetric(vertical: 18),
                                            child: Center(
                                              child: Text(
                                                '入口 ${i + 1}',
                                                style: const TextStyle(color: Colors.white, fontSize: 12),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // 3. Lightweight grouped Gaussian frosted pills
                            SizedBox(
                              height: 36,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _pills.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final selected = index == _selectedPill;
                                  return GestureDetector(
                                    onTap: () => setState(() => _selectedPill = index),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: BackdropFilter.grouped(
                                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: selected ? 0.22 : 0.08),
                                            borderRadius: BorderRadius.circular(18),
                                            border: Border.all(
                                              color: Colors.white.withValues(alpha: selected ? 0.45 : 0.10),
                                            ),
                                          ),
                                          child: Text(
                                            _pills[index],
                                            style: const TextStyle(color: Colors.white, fontSize: 13),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Floating header with dead-center title + Q-弹 / 拖弹 buttons
            Positioned(
              top: topPad + 4,
              left: 16,
              right: 16,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const IgnorePointer(
                    child: Text(
                      'Liquid Glass',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GlassIconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
                      onPressed: () => Navigator.maybePop(context),
                      size: 38,
                      useOwnLayer: true,
                      quality: GlassQuality.premium,
                      glowColor: Colors.transparent,
                      glowRadius: 0.0,
                      settings: _cardGlassSettings,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GlassButton.custom(
                      onTap: () {},
                      width: 76,
                      height: 36,
                      useOwnLayer: true,
                      quality: GlassQuality.premium,
                      shape: const LiquidRoundedSuperellipse(borderRadius: 18),
                      settings: _cardGlassSettings,
                      interactionScale: 1.06,
                      stretch: 0.45,
                      resistance: 0.08,
                      child: const Center(
                        child: Text(
                          '拖弹按钮',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // 5. Anti-push floating Q-弹 fluid glass bottom bar
        bottomNavigationBar: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: RepaintBoundary(
            child: GlassBackdropScope(
              child: GlassBottomBar(
                selectedIndex: _tabIndex,
                onTabSelected: (i) => setState(() => _tabIndex = i),
                quality: GlassQuality.premium,
                interactionBehavior: GlassInteractionBehavior.full,
                glassSettings: LiquidGlassSettings(
                  thickness: 30,
                  blur: 3,
                  chromaticAberration: 0.3,
                  lightIntensity: 0.6,
                  refractiveIndex: 1.59,
                  saturation: 0.7,
                  ambientStrength: 1.0,
                  lightAngle: 0.75 * 3.14159265358979,
                  glassColor: const Color(0xFF1C1C1E).withValues(alpha: 0.25),
                ),
                tabs: const [
                  GlassBottomBarTab(label: '首页', icon: Icon(Icons.home_outlined)),
                  GlassBottomBarTab(label: '发现', icon: Icon(Icons.explore_outlined)),
                  GlassBottomBarTab(label: '我的', icon: Icon(Icons.person_outline)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
