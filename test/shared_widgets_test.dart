import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/shared/widgets/widgets.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.paper(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('AppCard renders child and handles tap', (
    WidgetTester tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppCard(
          onTap: () => tapped = true,
          child: const Text('Card body'),
        ),
      ),
    );

    expect(find.text('Card body'), findsOneWidget);
    await tester.tap(find.text('Card body'));
    expect(tapped, isTrue);
  });

  testWidgets('TagPill prefixes # and FilterCountChip displays count', (
    WidgetTester tester,
  ) async {
    var chipTapped = false;
    await tester.pumpWidget(
      _wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const TagPill(label: 'dua'),
            FilterCountChip(
              label: 'Tümü',
              count: 6236,
              selected: true,
              onTap: () => chipTapped = true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('#dua'), findsOneWidget);
    expect(find.text('Tümü'), findsOneWidget);
    expect(find.text('6236'), findsOneWidget);

    await tester.tap(find.text('Tümü'));
    expect(chipTapped, isTrue);
  });

  testWidgets('FloatingActionPill renders actions and triggers callbacks', (
    WidgetTester tester,
  ) async {
    var noteTapped = false;
    var shareTapped = false;

    await tester.pumpWidget(
      _wrap(
        FloatingActionPill(
          actions: <FloatingPillAction>[
            FloatingPillAction(
              icon: Icons.edit_note_rounded,
              label: 'Not',
              onPressed: () => noteTapped = true,
            ),
            FloatingPillAction(
              icon: Icons.share_outlined,
              label: 'Paylaş',
              onPressed: () => shareTapped = true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Not'), findsOneWidget);
    expect(find.text('Paylaş'), findsOneWidget);

    await tester.tap(find.text('Not'));
    await tester.tap(find.text('Paylaş'));

    expect(noteTapped, isTrue);
    expect(shareTapped, isTrue);
  });
}
