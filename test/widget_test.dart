import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/app_info.dart';
import 'package:minevraquran/core/theme/app_colors.dart';
import 'package:minevraquran/main.dart';

void main() {
  testWidgets('renders 5-tab shell and switches theme & Arabic RTL', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: KuranApp()));
    await tester.pumpAndSettle();

    expect(find.text('Bugün'), findsWidgets);
    expect(find.text('Ben'), findsOneWidget);

    await tester.tap(find.text('Ben'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AMOLED'));
    await tester.pumpAndSettle();

    final BuildContext settingsContext = tester.element(find.text('AMOLED'));
    expect(settingsContext.colors.bg, AppColors.amoled.bg);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    final BuildContext arContext = tester.element(find.text('الإعدادات'));
    expect(Directionality.of(arContext), TextDirection.rtl);
  });

  test('AppInfo defines valid core constants', () {
    expect(AppInfo.applicationId, 'com.coderming.minevraquran');
    expect(AppInfo.userDbFileName, 'user.db');
    expect(AppInfo.packsDirectoryName, 'packs');
    expect(AppInfo.minAndroidSdk, 24);
  });
}
