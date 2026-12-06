import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Hành vi cuộn mô phỏng thao tác chạm (kéo bằng chuột, trackpad, chạm)
/// giúp người dùng lướt/kéo danh sách và kéo để làm mới (pull-to-refresh)
/// trên trình duyệt máy tính giống như điện thoại thật.
class MobileWebScrollBehavior extends MaterialScrollBehavior {
  const MobileWebScrollBehavior({this.simulatedPlatform});

  final TargetPlatform? simulatedPlatform;

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    final platform = simulatedPlatform ?? getPlatform(context);
    if (platform == TargetPlatform.iOS) {
      return const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
    }
    return const ClampingScrollPhysics();
  }

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Ẩn thanh cuộn cố định kiểu desktop để giữ giao diện gọn gàng như app mobile.
    return child;
  }
}

/// Kiểu khuyết màn hình (Dynamic Island, camera đục lỗ, hoặc viền cổ điển).
enum MobileNotchStyle { dynamicIsland, punchHole, none }

/// Cấu hình thiết bị di động mô phỏng trên web.
enum MobileDevicePreset {
  iphone15(
    label: 'iPhone 15',
    shortLabel: 'iPhone',
    width: 393,
    height: 852,
    platform: TargetPlatform.iOS,
    screenRadius: 44,
    bezelWidth: 11,
    safeTop: 50,
    safeBottom: 22,
    notchStyle: MobileNotchStyle.dynamicIsland,
  ),
  androidPixel(
    label: 'Android',
    shortLabel: 'Android',
    width: 412,
    height: 915,
    platform: TargetPlatform.android,
    screenRadius: 34,
    bezelWidth: 10,
    safeTop: 34,
    safeBottom: 18,
    notchStyle: MobileNotchStyle.punchHole,
  ),
  compactPhone(
    label: 'Nhỏ gọn',
    shortLabel: 'SE',
    width: 375,
    height: 667,
    platform: TargetPlatform.iOS,
    screenRadius: 26,
    bezelWidth: 11,
    safeTop: 28,
    safeBottom: 14,
    notchStyle: MobileNotchStyle.none,
  );

  const MobileDevicePreset({
    required this.label,
    required this.shortLabel,
    required this.width,
    required this.height,
    required this.platform,
    required this.screenRadius,
    required this.bezelWidth,
    required this.safeTop,
    required this.safeBottom,
    required this.notchStyle,
  });

  final String label;
  final String shortLabel;
  final double width;
  final double height;
  final TargetPlatform platform;
  final double screenRadius;
  final double bezelWidth;
  final double safeTop;
  final double safeBottom;
  final MobileNotchStyle notchStyle;

  String get resolutionLabel => '${width.toInt()}×${height.toInt()}';
}

/// Khung mô phỏng điện thoại di động khi chạy Methus trên trình duyệt Web.
///
/// - Trên trình duyệt máy tính (`width > 520`): hiển thị khung điện thoại có thanh
///   trạng thái, Dynamic Island / camera đục lỗ, thanh điều hướng Home, hỗ trợ
///   chuyển thiết bị (iPhone / Android / Nhỏ gọn), nút Quay lại, chế độ nền
///   sáng/tối và chuyển đổi toàn màn hình.
/// - Trên trình duyệt điện thoại thật (`width <= 520`): tự động ẩn khung giả lập
///   để hiển thị tràn màn hình tự nhiên.
/// - Khi không chạy trên web (`!kIsWeb`): trả về [child] trực tiếp.
class MobileWebSimulator extends StatefulWidget {
  const MobileWebSimulator({
    super.key,
    required this.child,
    this.navigatorKey,
    this.enabled = kIsWeb,
    this.initialPreset = MobileDevicePreset.iphone15,
    this.enableLiveClock = true,
  });

  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;
  final bool enabled;
  final MobileDevicePreset initialPreset;
  final bool enableLiveClock;

  /// Ngưỡng chiều rộng cửa sổ để tự động tắt khung giả lập trên điện thoại thật.
  static const double autoFullScreenBreakpoint = 520;

  @override
  State<MobileWebSimulator> createState() => _MobileWebSimulatorState();
}

class _MobileWebSimulatorState extends State<MobileWebSimulator> {
  static const _forestGreen = Color(0xFF1B3B2E);
  static const _limeAccent = Color(0xFFD4F077);
  static const _textPrimary = Color(0xFF111827);
  static const _textMuted = Color(0xFF6B7280);

  late MobileDevicePreset _preset;
  bool _showPhoneFrame = true;
  bool _darkBackdrop = false;
  late String _clockText;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
    _clockText = _formatClock(DateTime.now());
    if (widget.enabled && widget.enableLiveClock) {
      _clockTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        final next = _formatClock(DateTime.now());
        if (next != _clockText && mounted) {
          setState(() => _clockText = next);
        }
      });
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  static String _formatClock(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _handleMobileBack() {
    final navigator = widget.navigatorKey?.currentState;
    if (navigator != null && navigator.canPop()) {
      unawaited(navigator.maybePop());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final outerMediaQuery = MediaQuery.of(context);
    final viewport = outerMediaQuery.size;
    final theme = Theme.of(context);

    final mobileTheme = theme.copyWith(
      platform: _preset.platform,
      visualDensity: VisualDensity.standard,
    );

    final mobileScrollBehavior = MobileWebScrollBehavior(
      simulatedPlatform: _preset.platform,
    );

    // Mở trên trình duyệt điện thoại thật -> hiển thị tràn màn hình tự nhiên.
    if (viewport.width <= MobileWebSimulator.autoFullScreenBreakpoint) {
      return Theme(
        data: mobileTheme,
        child: ScrollConfiguration(
          behavior: mobileScrollBehavior,
          child: widget.child,
        ),
      );
    }

    // Chế độ toàn màn hình trên máy tính (có thanh nhỏ phía trên để quay về khung).
    if (!_showPhoneFrame) {
      return Material(
        color: const Color(0xFFF7F8F7),
        child: Column(
          children: [
            _buildFullScreenBanner(),
            Expanded(
              child: Theme(
                data: mobileTheme,
                child: ScrollConfiguration(
                  behavior: mobileScrollBehavior,
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Chế độ mô phỏng khung điện thoại trên trình duyệt máy tính.
    final simulatedMediaQuery = outerMediaQuery.copyWith(
      size: Size(_preset.width, _preset.height),
      padding: EdgeInsets.only(top: _preset.safeTop, bottom: _preset.safeBottom),
      viewPadding: EdgeInsets.only(
        top: _preset.safeTop,
        bottom: _preset.safeBottom,
      ),
      viewInsets: EdgeInsets.zero,
    );

    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _darkBackdrop
                ? const [
                    Color(0xFF0E1714),
                    Color(0xFF162520),
                    Color(0xFF0C1411),
                  ]
                : const [
                    Color(0xFFEEF3EF),
                    Color(0xFFDFEAE2),
                    Color(0xFFF2F6F3),
                  ],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _buildControlBar(),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: _buildPhoneChassis(
                      simulatedMediaQuery: simulatedMediaQuery,
                      mobileTheme: mobileTheme,
                      mobileScrollBehavior: mobileScrollBehavior,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenBanner() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: _forestGreen,
        border: Border(bottom: BorderSide(color: Color(0xFF132A21))),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: _limeAccent,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: const Text(
              'm',
              style: TextStyle(
                color: _forestGreen,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFamily: 'serif',
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Methus · Chế độ toàn màn hình',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _SimulatorPillButton(
            key: const ValueKey('mobileSimEnableFrameButton'),
            icon: Icons.smartphone_rounded,
            label: 'Khung điện thoại',
            darkMode: true,
            highlighted: true,
            onTap: () => setState(() => _showPhoneFrame = true),
          ),
        ],
      ),
    );
  }

  Widget _buildControlBar() {
    final surfaceColor = _darkBackdrop
        ? const Color(0xFF1A2A24).withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.9);
    final borderColor = _darkBackdrop
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFD5DFD8);
    final titleColor = _darkBackdrop ? Colors.white : _textPrimary;
    final mutedColor = _darkBackdrop ? const Color(0xFF9CA3AF) : _textMuted;

    return Container(
      key: const ValueKey('mobileSimulatorControlBar'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _darkBackdrop ? 0.28 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          // Thương hiệu & kích thước màn hình hiện tại
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: _forestGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'm',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'serif',
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Methus Mobile',
                style: TextStyle(
                  color: titleColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _darkBackdrop
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFF1F5F2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _preset.resolutionLabel,
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),

          // Chọn cấu hình thiết bị
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _darkBackdrop
                  ? Colors.black.withValues(alpha: 0.25)
                  : const Color(0xFFF1F5F2),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: MobileDevicePreset.values.map((device) {
                final selected = device == _preset;
                return _DeviceChip(
                  key: ValueKey('mobileSimPreset_${device.name}'),
                  label: device.label,
                  selected: selected,
                  darkMode: _darkBackdrop,
                  onTap: () => setState(() => _preset = device),
                );
              }).toList(),
            ),
          ),

          // Các nút điều khiển nhanh
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SimulatorPillButton(
                key: const ValueKey('mobileSimBackButton'),
                icon: Icons.arrow_back_ios_new_rounded,
                label: 'Quay lại',
                darkMode: _darkBackdrop,
                onTap: _handleMobileBack,
              ),
              const SizedBox(width: 6),
              _SimulatorPillButton(
                key: const ValueKey('mobileSimBackdropToggle'),
                icon: _darkBackdrop
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_outlined,
                label: _darkBackdrop ? 'Nền sáng' : 'Nền tối',
                darkMode: _darkBackdrop,
                onTap: () => setState(() => _darkBackdrop = !_darkBackdrop),
              ),
              const SizedBox(width: 6),
              _SimulatorPillButton(
                key: const ValueKey('mobileSimFullScreenButton'),
                icon: Icons.open_in_full_rounded,
                label: 'Toàn màn hình',
                darkMode: _darkBackdrop,
                onTap: () => setState(() => _showPhoneFrame = false),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneChassis({
    required MediaQueryData simulatedMediaQuery,
    required ThemeData mobileTheme,
    required MobileWebScrollBehavior mobileScrollBehavior,
  }) {
    final outerRadius = _preset.screenRadius + _preset.bezelWidth;
    final chassisWidth = _preset.width + (_preset.bezelWidth * 2);
    final chassisHeight = _preset.height + (_preset.bezelWidth * 2);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Nút gạt im lặng & tăng giảm âm lượng cạnh trái
        SizedBox(
          width: 4,
          height: chassisHeight,
          child: Stack(
            children: [
              Positioned(
                top: 122,
                left: 0,
                child: _buildSideButton(height: 28, isLeft: true),
              ),
              Positioned(
                top: 168,
                left: 0,
                child: _buildSideButton(height: 52, isLeft: true),
              ),
              Positioned(
                top: 232,
                left: 0,
                child: _buildSideButton(height: 52, isLeft: true),
              ),
            ],
          ),
        ),

        // Thân vỏ điện thoại
        AnimatedContainer(
          key: const ValueKey('mobileSimulatorPhoneFrame'),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: chassisWidth,
          height: chassisHeight,
          padding: EdgeInsets.all(_preset.bezelWidth),
          decoration: BoxDecoration(
            color: const Color(0xFF16191D),
            borderRadius: BorderRadius.circular(outerRadius),
            border: Border.all(
              color: _darkBackdrop
                  ? const Color(0xFF3E464C)
                  : const Color(0xFF2D3338),
              width: 2.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: _darkBackdrop ? 0.55 : 0.24,
                ),
                blurRadius: 44,
                spreadRadius: -4,
                offset: const Offset(0, 24),
              ),
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: _darkBackdrop ? 0.35 : 0.12,
                ),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_preset.screenRadius),
            child: ColoredBox(
              color: const Color(0xFFF7F8F7),
              child: SizedBox(
                width: _preset.width,
                height: _preset.height,
                child: Stack(
                  children: [
                    // Ứng dụng Methus chạy bên trong màn hình điện thoại
                    Positioned.fill(
                      child: Theme(
                        data: mobileTheme,
                        child: MediaQuery(
                          data: simulatedMediaQuery,
                          child: ScrollConfiguration(
                            behavior: mobileScrollBehavior,
                            child: widget.child,
                          ),
                        ),
                      ),
                    ),

                    // Thanh trạng thái di động phía trên (không chặn thao tác chạm)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: _MobileStatusBarOverlay(
                          preset: _preset,
                          clockText: _clockText,
                        ),
                      ),
                    ),

                    // Thanh cử chỉ Home phía dưới (không chặn thao tác chạm)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 6,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            width: _preset.platform == TargetPlatform.iOS
                                ? 134
                                : 108,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFF111827).withValues(
                                alpha: 0.28,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Nút nguồn cạnh phải
        SizedBox(
          width: 4,
          height: chassisHeight,
          child: Stack(
            children: [
              Positioned(
                top: 190,
                right: 0,
                child: _buildSideButton(height: 76, isLeft: false),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSideButton({required double height, required bool isLeft}) {
    return Container(
      width: 3.5,
      height: height,
      decoration: BoxDecoration(
        color: _darkBackdrop
            ? const Color(0xFF3E464C)
            : const Color(0xFF2B3136),
        borderRadius: isLeft
            ? const BorderRadius.horizontal(left: Radius.circular(3))
            : const BorderRadius.horizontal(right: Radius.circular(3)),
      ),
    );
  }
}

class _MobileStatusBarOverlay extends StatelessWidget {
  const _MobileStatusBarOverlay({
    required this.preset,
    required this.clockText,
  });

  final MobileDevicePreset preset;
  final String clockText;

  static const _inkColor = Color(0xFF111827);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: preset.safeTop,
      child: Stack(
        children: [
          // Giờ hệ thống bên trái + sóng / Wi-Fi / pin bên phải
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                preset.notchStyle == MobileNotchStyle.dynamicIsland ? 26 : 18,
                preset.notchStyle == MobileNotchStyle.dynamicIsland ? 12 : 6,
                preset.notchStyle == MobileNotchStyle.dynamicIsland ? 22 : 16,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    clockText,
                    style: const TextStyle(
                      color: _inkColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.signal_cellular_alt_rounded,
                    size: 14,
                    color: _inkColor,
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.wifi_rounded, size: 14, color: _inkColor),
                  const SizedBox(width: 5),
                  _BatteryIndicator(),
                ],
              ),
            ),
          ),

          // Dynamic Island (iPhone 15) hoặc camera đục lỗ (Android)
          if (preset.notchStyle == MobileNotchStyle.dynamicIsland)
            Positioned(
              top: 10,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 112,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0D0F),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Align(
                    alignment: const Alignment(0.62, 0),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF182230),
                        border: Border.all(
                          color: const Color(0xFF2B3A4E),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (preset.notchStyle == MobileNotchStyle.punchHole)
            Positioned(
              top: 10,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0E1114),
                    border: Border.all(
                      color: const Color(0xFF283039),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BatteryIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 11,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3.5),
            border: Border.all(color: const Color(0xFF111827), width: 1.2),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ),
        const SizedBox(width: 1),
        Container(
          width: 1.8,
          height: 4.5,
          decoration: const BoxDecoration(
            color: Color(0xFF111827),
            borderRadius: BorderRadius.horizontal(right: Radius.circular(1)),
          ),
        ),
      ],
    );
  }
}

class _DeviceChip extends StatelessWidget {
  const _DeviceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.darkMode,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool darkMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? const Color(0xFF1B3B2E)
        : Colors.transparent;
    final fgColor = selected
        ? Colors.white
        : (darkMode ? const Color(0xFFD1D5DB) : const Color(0xFF374151));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SimulatorPillButton extends StatelessWidget {
  const _SimulatorPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.darkMode,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool darkMode;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final bgColor = highlighted
        ? const Color(0xFFD4F077)
        : (darkMode
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFF3F6F4));
    final borderColor = highlighted
        ? const Color(0xFFD4F077)
        : (darkMode
            ? Colors.white.withValues(alpha: 0.14)
            : const Color(0xFFD8E2DC));
    final fgColor = highlighted
        ? const Color(0xFF111827)
        : (darkMode ? Colors.white : const Color(0xFF1F2937));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fgColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
