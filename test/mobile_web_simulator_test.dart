import 'package:demo_app/screen/landing_screen.dart';
import 'package:demo_app/widgets/mobile_web_simulator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'renders desktop phone frame, overrides MediaQuery/platform, and switches device presets',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Size? innerSize;
      EdgeInsets? innerPadding;
      TargetPlatform? innerPlatform;
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          builder: (context, child) => MobileWebSimulator(
            navigatorKey: navKey,
            enabled: true,
            enableLiveClock: false,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Builder(
            builder: (context) {
              innerSize = MediaQuery.sizeOf(context);
              innerPadding = MediaQuery.paddingOf(context);
              innerPlatform = Theme.of(context).platform;
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const Scaffold(
                            body: Center(child: Text('Trang chi tiết')),
                          ),
                        ),
                      );
                    },
                    child: const Text('Mở trang con'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định là iPhone 15 (393x852, iOS)
      expect(
        find.byKey(const ValueKey('mobileSimulatorControlBar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('mobileSimulatorPhoneFrame')),
        findsOneWidget,
      );
      expect(find.text('393×852'), findsOneWidget);
      expect(innerSize, const Size(393, 852));
      expect(innerPadding, const EdgeInsets.only(top: 50, bottom: 22));
      expect(innerPlatform, TargetPlatform.iOS);

      // Chuyển sang Android
      await tester.tap(
        find.byKey(const ValueKey('mobileSimPreset_androidPixel')),
      );
      await tester.pumpAndSettle();
      expect(find.text('412×915'), findsOneWidget);
      expect(innerSize, const Size(412, 915));
      expect(innerPadding, const EdgeInsets.only(top: 34, bottom: 18));
      expect(innerPlatform, TargetPlatform.android);

      // Chuyển sang Nhỏ gọn
      await tester.tap(
        find.byKey(const ValueKey('mobileSimPreset_compactPhone')),
      );
      await tester.pumpAndSettle();
      expect(find.text('375×667'), findsOneWidget);
      expect(innerSize, const Size(375, 667));
      expect(innerPlatform, TargetPlatform.iOS);

      // Mở trang con và bấm nút Quay lại của trình mô phỏng
      await tester.tap(find.text('Mở trang con'));
      await tester.pumpAndSettle();
      expect(find.text('Trang chi tiết'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mobileSimBackButton')));
      await tester.pumpAndSettle();
      expect(find.text('Mở trang con'), findsOneWidget);

      // Chuyển sang chế độ toàn màn hình rồi quay lại khung điện thoại
      await tester.tap(find.byKey(const ValueKey('mobileSimFullScreenButton')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('mobileSimulatorPhoneFrame')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('mobileSimEnableFrameButton')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('mobileSimEnableFrameButton')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('mobileSimulatorPhoneFrame')),
        findsOneWidget,
      );
    },
  );

  testWidgets('automatically bypasses phone bezel on narrow mobile viewports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MobileWebSimulator(
          enabled: true,
          enableLiveClock: false,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const LandingScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('mobileSimulatorControlBar')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('mobileSimulatorPhoneFrame')),
      findsNothing,
    );
    expect(find.text('Ôn đúng chỗ hổng.'), findsOneWidget);
  });

  testWidgets(
    'renders LandingScreen and modal bottom sheet inside phone frame on laptop viewport without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MobileWebSimulator(
            enabled: true,
            enableLiveClock: false,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const LandingScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ôn đúng chỗ hổng.'), findsOneWidget);
      await tester.tap(find.text('Thi thử'));
      await tester.pumpAndSettle();
      expect(find.text('Thi thử nhanh'), findsOneWidget);
    },
  );
}
