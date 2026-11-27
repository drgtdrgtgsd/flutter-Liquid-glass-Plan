# Flutter Liquid Glass Plan（iOS 26 级流体玻璃 · Q 弹拖弹 · 120Hz 满帧方案）

一套在 **Flutter + Impeller（Android / iOS）** 上落地 **iOS 26 风格 Liquid Glass 流体玻璃** 的完整实战方案：在不牺牲任何 `GlassQuality.premium` 折射、色散、边缘高光质感的前提下，跑满 **120Hz 丝滑滚动**，并完整解决**果冻 Q 弹/拖弹交互**、**顶部平滑渐变模糊（零 `toImageSync`）**、**融墨渐变背景**以及**子页面切换防推挤抖动**等全部工程难题。

---

## 目录结构

```text
flutter-Liquid-glass-Plan/
├── README.md                              # 完整架构、参数与踩坑指南
├── shaders/
│   └── top_edge_blur.frag                 # Impeller 两遍可分离 113×113 硬件双线性渐变高斯着色器（OpenGLES/Vulkan 适配）
└── lib/
    ├── fast_top_edge_blur.dart            # 零 toImageSync 的 GPU 顶部渐变模糊组件（替代 SoftEdgeBlur）
    ├── half_screen_ink_background.dart    # 零 saveLayer 半屏融墨渐变背景组件
    ├── stationary_home_route.dart         # 防止切页时流体玻璃/底栏被“推一下”的静止首页路由
    └── liquid_glass_showcase.dart         # 完整可复用示例（全局 Q 弹引擎 + 合并玻璃层 + 拖弹按钮 + 流体底栏）
```

---

## 一、核心依赖与全局初始化（解锁满血 Q 弹物理引擎）

### 1. `pubspec.yaml`

```yaml
dependencies:
  flutter:
    sdk: flutter
  liquid_glass_widgets: ^0.10.6

flutter:
  shaders:
    - shaders/top_edge_blur.frag
```

### 2. `main.dart` 启动预热 & 强制开启物理弹性

很多安卓/iOS 设备如果开启了系统「减弱动态效果 / 移除动画」，默认会关闭流体玻璃的果冻弹性。务必在 `LiquidGlassWidgets.wrap` 中设置 `respectSystemAccessibility: false`，并在 `runApp` 前预热着色器避免首帧闪现：

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. 预热流体玻璃渲染引擎与顶部渐变模糊着色器
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);
  await FastTopEdgeBlur.precache();

  // 2. 沉浸式边到边状态栏（顶部渐变模糊必须配合 edgeToEdge）
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(
    LiquidGlassWidgets.wrap(
      respectSystemAccessibility: false, // 关键：无视系统动画精简，满血开启 Q 弹果冻引擎
      child: const MyApp(),
    ),
  );
}
```

---

## 二、流体玻璃核心材质参数调校（`GlassQuality.premium`）

经过真机反复对比，深色融墨背景上的流体玻璃推荐使用下面两组经过验证的光学参数：

### 1. 通用卡片 / 顶栏按钮材质（通透、轻色散、不过曝）

```dart
const kCardGlassSettings = LiquidGlassSettings(
  thickness: 20,              // 折射厚度（边缘曲面感）
  blur: 3,                    // 玻璃本体轻微内部模糊
  chromaticAberration: 0.05,  // 柔和边缘色散（避免廉价彩虹边）
  lightIntensity: 0.6,        // 菲涅尔边缘高光强度
  refractiveIndex: 1.45,      // 真实玻璃折射率
  ambientStrength: 1.0,       // 环境光填充
  glassColor: Color(0x331C1C1E),
);
```

### 2. 底部悬浮流体导航栏材质（厚重液态折射 + 拖弹指示器）

```dart
GlassBottomBar(
  selectedIndex: _currentIndex,
  onTabSelected: (index) => setState(() => _currentIndex = index),
  quality: GlassQuality.premium,
  interactionBehavior: GlassInteractionBehavior.full, // 关键：开启手指拖动指示器时的果冻拉伸回弹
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
  tabs: const [ /* ... */ ],
)
```

---

## 三、Q 弹 / 拖弹交互（按钮与导航栏的果冻手感）

使用普通 `GestureDetector + GlassContainer` **不会**有按压拖拽时的果冻形变！要让所有返回键、文字胶囊按钮、底部主操作按钮都具备跟手拉扯 + 回弹效果，必须使用 `GlassButton.custom` 与 `GlassIconButton`，并配置三个核心物理参数：

| 参数 | 推荐值 | 作用 |
| --- | --- | --- |
| `interactionScale` | `1.04` ~ `1.06` | 手指按下时的微膨胀倍率（大按钮用 `1.04`，小胶囊用 `1.06`） |
| `stretch` | `0.40` ~ `0.45` | 手指按住并拖动时的**果冻拉伸系数**（拖弹手感的核心） |
| `resistance` | `0.08` | 拖拽阻尼（越小越跟手，松手后按弹簧物理迅速 Q 弹回位） |
| `shape` | `LiquidRoundedSuperellipse` | iOS 连续曲率超椭圆（比普通圆角更有液态边缘高光） |

```dart
GlassButton.custom(
  onTap: onTap,
  width: 76,
  height: 36,
  useOwnLayer: true,
  quality: GlassQuality.premium,
  shape: const LiquidRoundedSuperellipse(borderRadius: 18),
  settings: kCardGlassSettings,
  interactionScale: 1.06,
  stretch: 0.45,
  resistance: 0.08,
  child: const Center(
    child: Text('恢复默认', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
  ),
)
```

---

## 四、不改任何外观实现 120Hz 满帧：四大性能优化

开启多个 `GlassQuality.premium` + 顶部渐变模糊时，如果写法不当，安卓 120Hz 手机会暴跌到 30~40fps。以下是**零外观妥协**的四项核心优化：

### 优化 1：拆掉 `SoftEdgeBlur` 的整屏 `toImageSync`，改为 GPU 局部渐变着色器 `FastTopEdgeBlur`（收益最大）

- **掉帧元凶**：常见的 `soft_edge_blur` 插件使用 `AnimatedSampler`，**每一帧都会调用 `scene.toImageSync(1260, 2800)` 把整个屏幕同步截成大图**再模糊，不仅吃爆 GPU 带宽，还会阻断 `BackdropGroup` 共享抓屏。
- **GPU 方案**（见 [shaders/top_edge_blur.frag](shaders/top_edge_blur.frag) 与 [lib/fast_top_edge_blur.dart](lib/fast_top_edge_blur.dart)）：
  - 仅在顶部 `headerHeight` 窄条放置独立 `ClipRect + BackdropFilter`（注意**不要**用 `BackdropFilter.grouped`，否则会跳过下方同级 `LiquidGlassLayer` 导致玻璃卡片滑入顶栏时消失）。
  - 使用 `ui.ImageFilter.compose(outer: shaderY, inner: shaderX)` 串联两遍可分离硬件双线性高斯核（28 对对称采样 = **113×113 连续像素核**，零颗粒、零网格重影、零分层断层线）。
  - **关键踩坑（Impeller OpenGLES 纵轴坐标对齐）**：
    - `ImageFilter.compose` 在 Android OpenGLES 后端上，第一遍横向通道的 `fragCoord.y == 0` 在屏幕顶端，而第二遍纵向通道受中间 FBO 翻转影响，`uv.y == 0`（即 `fragCoord.y == u_size.y`）才对应屏幕顶端；
    - 并且第一遍的 `u_size.y` 是全屏高度，第二遍的 `u_size.y` 是裁剪带高度。
    - 因此着色器里统一按物理像素顶距归一化：
      ```glsl
      float yPx = fragCoord.y;
      #ifdef IMPELLER_TARGET_OPENGLES
        if (u_direction.y > 0.5) {
          yPx = uv.y * u_size.y;
        }
      #endif
      float t = clamp(yPx / max(u_band_height_px, 1.0), 0.0, 1.0);
      float ramp = 1.0 - smoothstep(0.38, 0.98, t);
      float sigma = u_sigma_px * (ramp * ramp);
      ```
    - 在 OpenGLES 与 Vulkan 上均实现**从屏幕最顶端 `y = 0` 满血奶油模糊，到顶栏下沿二次曲线平滑归零**，且单帧仅处理屏幕顶部 <10% 像素，稳锁 120Hz。

### 优化 2：多张流体玻璃卡片合并为同一个 `AdaptiveLiquidGlassLayer`

- **问题**：主页 1 张大卡片 + 4 张快捷卡片如果各自设置 `useOwnLayer: true`，每帧会触发 **5 次独立背景捕获 + 5 次 SDF 几何光栅化 + 5 次着色器 Pass**。
- **解法**：外层包一个 `AdaptiveLiquidGlassLayer(quality: GlassQuality.premium, blendAmount: 0.0, settings: ...)`，内部 5 张卡片共享该层。**视觉效果 100% 一致**，但 GPU Pass 从 5 次压缩为 **1 次**。

### 优化 3：`GlassBackdropScope` 共享背景捕获 + 轻量控件用 `BackdropFilter.grouped`

- 整个页面根部包一层 `GlassBackdropScope`，顶栏返回/操作按钮与底栏悬浮按钮自动复用同一份背景捕获。
- 横向分类胶囊列表这类高频小控件，直接用 `BackdropFilter.grouped(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14))`，避免为十几个小胶囊开独立的折射管线。

### 优化 4：零 `saveLayer` 融墨背景 + `cacheWidth` + `RepaintBoundary`

- **融墨背景**（见 [lib/half_screen_ink_background.dart](lib/half_screen_ink_background.dart)）：不要用 `ShaderMask(BlendMode.dstIn)`（会触发额外全屏 `saveLayer`），在纯黑底色上直接绘制原图再叠一层从透明过渡到 `#FF000000` 的 `LinearGradient`，视觉完全等价但零离屏缓冲，且外层套 `RepaintBoundary` 永久缓存到显存。
- **图片解码尺寸**：画廊/背景图全部显式指定 `cacheWidth`（如 `256` / `360` / `1080`），避免原图爆显存。
- **独立重绘边界**：复杂卡片与网格项套 `RepaintBoundary`，滚动时只做 GPU 矩阵平移。

---

## 五、解决切页时流体玻璃/底栏被“推一下”的抖动（`StationaryHomeRoute`）

在 Flutter 中，使用 `CupertinoPageRoute` 从主页跳转子页面时，默认会触发上一页向左平移 `1/3` 屏幕的视差动画，同时键盘弹出或 `allowSnapshotting: true` 会把流体玻璃和底栏强行截屏/推挤变形。

完整防推挤三件套（见 [lib/stationary_home_route.dart](lib/stationary_home_route.dart)）：
1. 首页路由使用自定义 `StationaryHomeRoute`：
   - `super(allowSnapshotting: false)`：禁止路由转场对流体玻璃做静态截屏；
   - `bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;`：彻底阻止子页面把首页往左推。
2. 首页 `Scaffold` 设置 `resizeToAvoidBottomInset: false`，且底栏包一层 `MediaQuery.removeViewInsets(context: context, removeBottom: true, child: ...)`，防止任何子页或键盘顶起流体底栏。

---

## License

MIT
