import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glassmorphism/glassmorphism.dart' as glass;
import 'package:ligaduck/app/models/competizione/competizione_button_model.dart';
import 'package:ligaduck/app/widgets/platform_glass.dart';

void main() {
  testWidgets('uses an opaque surface instead of GPU blur on Windows', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PlatformGlassContainer(
              key: ValueKey('glass-surface'),
              width: 180,
              height: 48,
              borderRadius: 12,
              blur: 15,
              border: 1,
              alignment: Alignment.center,
              linearGradient: LinearGradient(
                colors: [Color(0x66FFFFFF), Color(0x3380A0FF)],
              ),
              borderGradient: LinearGradient(
                colors: [Color(0x88FFFFFF), Color(0x44FFFFFF)],
              ),
              child: Text('Windows fallback'),
            ),
          ),
        ),
      );

      expect(find.text('Windows fallback'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final fallback = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('glass-surface')),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = fallback.decoration! as BoxDecoration;
      final firstColor = (decoration.gradient! as LinearGradient).colors.first;
      expect(firstColor.a, 1);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('uses an opaque backdrop fallback on Windows', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PlatformBackdropBlur(
              key: ValueKey('glass-background'),
              sigmaX: 12,
              sigmaY: 12,
              borderRadius: 16,
              fallbackColor: Color(0x80FF0000),
              child: Text('Windows backdrop fallback'),
            ),
          ),
        ),
      );

      expect(find.text('Windows backdrop fallback'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final fallback = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('glass-background')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((fallback.decoration! as BoxDecoration).color!.a, 1);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('switches glass widgets to the opaque fallback immediately', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    platformGlassFallbackEnabled.value = false;

    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PlatformGlassContainer(
                  width: 180,
                  height: 48,
                  borderRadius: 12,
                  blur: 15,
                  border: 1,
                  alignment: Alignment.center,
                  linearGradient: LinearGradient(
                    colors: [Color(0x66FFFFFF), Color(0x3380A0FF)],
                  ),
                  borderGradient: LinearGradient(
                    colors: [Color(0x88FFFFFF), Color(0x44FFFFFF)],
                  ),
                  child: Text('Switchable glass'),
                ),
                PlatformBackdropBlur(
                  sigmaX: 12,
                  sigmaY: 12,
                  borderRadius: 16,
                  fallbackColor: Color(0x80FF0000),
                  child: Text('Switchable backdrop'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(glass.GlassmorphicContainer), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNWidgets(2));

      platformGlassFallbackEnabled.value = true;
      await tester.pump();

      expect(find.byType(glass.GlassmorphicContainer), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Switchable glass'), findsOneWidget);
      expect(find.text('Switchable backdrop'), findsOneWidget);
    } finally {
      platformGlassFallbackEnabled.value = false;
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('uses fallback-specific colors only while fallback is active', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    platformGlassFallbackEnabled.value = false;
    const fallbackColor = Color(0xFFFFEE00);

    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PlatformGlassContainer(
              key: ValueKey('conditional-glass'),
              width: 180,
              height: 48,
              borderRadius: 12,
              blur: 15,
              border: 1,
              alignment: Alignment.center,
              linearGradient: LinearGradient(
                colors: [Color(0xFF102030), Color(0xFF203040)],
              ),
              borderGradient: LinearGradient(
                colors: [Color(0xFF405060), Color(0xFF506070)],
              ),
              fallbackLinearGradient: LinearGradient(
                colors: [fallbackColor, Color(0xFF00EEFF)],
              ),
              child: Text('Conditional glass'),
            ),
          ),
        ),
      );

      final normalGlass = tester.widget<glass.GlassmorphicContainer>(
        find.byType(glass.GlassmorphicContainer),
      );
      expect(normalGlass.linearGradient.colors.first, const Color(0xFF102030));

      platformGlassFallbackEnabled.value = true;
      await tester.pump();

      final fallback = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('conditional-glass')),
              matching: find.byType(Container),
            )
            .first,
      );
      final gradient =
          (fallback.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors.first, fallbackColor);
      expect(find.byType(glass.GlassmorphicContainer), findsNothing);
    } finally {
      platformGlassFallbackEnabled.value = false;
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('uses a light background and dark text for fallback buttons', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    platformGlassFallbackEnabled.value = true;
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => buildCompetizioneButton(
                CompetizioneButtonModel(
                  text: 'Competizione test',
                  onPressed: () {},
                ),
                context,
              ),
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Competizione test'));
      final container = tester.widget<PlatformGlassContainer>(
        find.byType(PlatformGlassContainer),
      );
      expect(text.style?.color, const Color(0xFF17324D));
      expect(container.linearGradient.colors.first, const Color(0xFFEAF4FF));
    } finally {
      platformGlassFallbackEnabled.value = false;
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
