import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakaranai/blocs/reader_preferences/reader_preferences_cubit.dart';
import 'package:wakaranai/repositories/shared_pref/reader_preferences.dart';
import 'package:wakaranai/services/device/eink_device.dart';
import 'package:wakaranai/services/device/reader_page_keys.dart';
import 'package:wakaranai/services/import_export/exported_preferences.dart';
import 'package:wakaranai/ui/services/manga/manga_service_viewer/concrete_viewer/chapter_viewer/chapter_view_mode.dart';
import 'package:wakaranai/ui/services/manga/manga_service_viewer/concrete_viewer/chapter_viewer/reader_horizontal_gestures.dart';

class _TapLog {
  final List<String> taps = <String>[];
}

Widget _zones(ChapterViewMode mode, _TapLog log, {bool enabled = true}) {
  return MaterialApp(
    home: Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => log.taps.add('page'),
          ),
        ),
        ReaderTapZones(
          mode: mode,
          enabled: enabled,
          onForward: () => log.taps.add('forward'),
          onBackward: () => log.taps.add('backward'),
        ),
      ],
    ),
  );
}

void main() {
  group('EinkDevice', () {
    test('recognises e-ink readers by manufacturer and model', () {
      expect(EinkDevice.matches('ONYX Leaf2'), isTrue);
      expect(EinkDevice.matches('Onyx BOOX Page'), isTrue);
      expect(EinkDevice.matches('Bigme B751C'), isTrue);
      expect(EinkDevice.matches('PocketBook Era'), isTrue);
    });

    test('leaves phones and unknown devices alone', () {
      expect(EinkDevice.matches('Google Pixel 8'), isFalse);
      expect(EinkDevice.matches('samsung SM-S918B'), isFalse);
      expect(EinkDevice.matches(''), isFalse);
    });
  });

  group('ReaderPreferencesStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('keeps paging helpers off on regular devices', () async {
      final ReaderPreferences read = await ReaderPreferencesStore().read();

      expect(read.volumeKeys, isFalse);
      expect(read.tapZones, isFalse);
      expect(read.einkMode, isFalse);
    });

    test('turns paging helpers on by default on e-ink devices', () async {
      final ReaderPreferences read =
          await ReaderPreferencesStore().read(einkDevice: true);

      expect(read.volumeKeys, isTrue);
      expect(read.tapZones, isTrue);
      expect(read.einkMode, isTrue);
    });

    test('stored choices win over the e-ink defaults', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ReaderPreferencesStore.volumeKeysKey: false,
        ReaderPreferencesStore.tapZonesKey: false,
        ReaderPreferencesStore.einkModeKey: false,
      });

      final ReaderPreferences read =
          await ReaderPreferencesStore().read(einkDevice: true);

      expect(read.volumeKeys, isFalse);
      expect(read.tapZones, isFalse);
      expect(read.einkMode, isFalse);
    });

    test('tap zones and e-ink mode survive a round trip and are exported',
        () async {
      await ReaderPreferencesStore().write(
        const ReaderPreferences(tapZones: true, einkMode: true),
      );

      final ReaderPreferences read = await ReaderPreferencesStore().read();

      expect(read.tapZones, isTrue);
      expect(read.einkMode, isTrue);
      expect(
        ExportedPreferences.isExportable(ReaderPreferencesStore.tapZonesKey),
        isTrue,
      );
      expect(
        ExportedPreferences.isExportable(ReaderPreferencesStore.einkModeKey),
        isTrue,
      );
    });

    test('the cubit applies the detected device on init', () async {
      final ReaderPreferencesCubit cubit = ReaderPreferencesCubit(
        detectEinkDevice: () async => true,
      );

      await cubit.init();

      expect(cubit.state.tapZones, isTrue);
      expect(cubit.state.einkMode, isTrue);
      await cubit.close();
    });
  });

  group('readerPageKeyFor', () {
    test('maps page and arrow keys', () {
      expect(readerPageKeyFor(LogicalKeyboardKey.pageDown), ReaderPageKey.next);
      expect(readerPageKeyFor(LogicalKeyboardKey.arrowDown), ReaderPageKey.next);
      expect(
        readerPageKeyFor(LogicalKeyboardKey.pageUp),
        ReaderPageKey.previous,
      );
      expect(
        readerPageKeyFor(LogicalKeyboardKey.arrowUp),
        ReaderPageKey.previous,
      );
      expect(
        readerPageKeyFor(LogicalKeyboardKey.arrowRight),
        ReaderPageKey.right,
      );
      expect(readerPageKeyFor(LogicalKeyboardKey.arrowLeft), ReaderPageKey.left);
      expect(readerPageKeyFor(LogicalKeyboardKey.keyA), isNull);
    });
  });

  group('ReaderPageKeys', () {
    testWidgets('reports page keys while active and ignores them otherwise',
        (WidgetTester tester) async {
      final List<ReaderPageKey> received = <ReaderPageKey>[];
      bool active = true;
      final ReaderPageKeys keys = ReaderPageKeys(
        onKey: received.add,
        isActive: () => active,
      );
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      keys.attach();

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      active = false;
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      keys.detach();
      active = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);

      expect(received, <ReaderPageKey>[ReaderPageKey.next, ReaderPageKey.left]);
    });

    testWidgets('leaves keys to a focused text field',
        (WidgetTester tester) async {
      final List<ReaderPageKey> received = <ReaderPageKey>[];
      final ReaderPageKeys keys = ReaderPageKeys(
        onKey: received.add,
        isActive: () => true,
      );
      await tester.pumpWidget(
        const MaterialApp(home: Material(child: TextField(autofocus: true))),
      );
      await tester.pump();
      keys.attach();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      keys.detach();

      expect(received, isEmpty);
    });
  });

  group('readerTapSideAt', () {
    test('splits the width into thirds', () {
      expect(readerTapSideAt(10, 300), ReaderTapSide.start);
      expect(readerTapSideAt(150, 300), ReaderTapSide.middle);
      expect(readerTapSideAt(290, 300), ReaderTapSide.end);
      expect(readerTapSideAt(10, 0), ReaderTapSide.middle);
    });
  });

  group('ReaderTapZones', () {
    testWidgets('left goes back and right goes forward left to right',
        (WidgetTester tester) async {
      final _TapLog log = _TapLog();
      await tester.pumpWidget(_zones(ChapterViewMode.leftToRight, log));
      final Size size = tester.getSize(find.byType(Stack).first);

      await tester.tapAt(Offset(size.width * 0.1, size.height * 0.02));
      await tester.tapAt(Offset(size.width * 0.9, size.height * 0.98));
      await tester.pumpAndSettle();

      expect(log.taps, <String>['backward', 'forward']);
    });

    testWidgets('sides swap right to left', (WidgetTester tester) async {
      final _TapLog log = _TapLog();
      await tester.pumpWidget(_zones(ChapterViewMode.rightToLeft, log));
      final Size size = tester.getSize(find.byType(Stack).first);

      await tester.tapAt(Offset(size.width * 0.1, size.height / 2));
      await tester.tapAt(Offset(size.width * 0.9, size.height / 2));
      await tester.pumpAndSettle();

      expect(log.taps, <String>['forward', 'backward']);
    });

    testWidgets('the middle reaches the page underneath',
        (WidgetTester tester) async {
      final _TapLog log = _TapLog();
      await tester.pumpWidget(_zones(ChapterViewMode.leftToRight, log));
      final Size size = tester.getSize(find.byType(Stack).first);

      await tester.tapAt(Offset(size.width / 2, size.height / 2));
      await tester.pumpAndSettle();

      expect(log.taps, <String>['page']);
    });

    testWidgets('webtoon uses the top and bottom thirds',
        (WidgetTester tester) async {
      final _TapLog log = _TapLog();
      await tester.pumpWidget(_zones(ChapterViewMode.webtoon, log));
      final Size size = tester.getSize(find.byType(Stack).first);

      await tester.tapAt(Offset(size.width / 2, size.height * 0.1));
      await tester.tapAt(Offset(size.width / 2, size.height * 0.9));
      await tester.pumpAndSettle();

      expect(log.taps, <String>['backward', 'forward']);
    });

    testWidgets('disabled zones leave every tap to the page',
        (WidgetTester tester) async {
      final _TapLog log = _TapLog();
      await tester.pumpWidget(
        _zones(ChapterViewMode.leftToRight, log, enabled: false),
      );
      final Size size = tester.getSize(find.byType(Stack).first);

      await tester.tapAt(Offset(size.width * 0.1, size.height / 2));
      await tester.pumpAndSettle();

      expect(log.taps, <String>['page']);
    });
  });
}
