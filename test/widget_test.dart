import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/app_info.dart';
import 'package:minevraquran/main.dart';

void main() {
  testWidgets('renders Merhaba bootstrap screen', (WidgetTester tester) async {
    await tester.pumpWidget(const KuranApp());

    expect(find.text('Merhaba'), findsOneWidget);
  });

  test('AppInfo defines valid core constants', () {
    expect(AppInfo.applicationId, 'com.coderming.minevraquran');
    expect(AppInfo.userDbFileName, 'user.db');
    expect(AppInfo.packsDirectoryName, 'packs');
    expect(AppInfo.minAndroidSdk, 24);
  });
}
