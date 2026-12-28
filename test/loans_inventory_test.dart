import 'package:book_library_interface/core/theme/app_theme.dart';
import 'package:book_library_interface/features/inventory/presentation/screens/inventory_overview_screen.dart';
import 'package:book_library_interface/features/loans/data/loans_repository.dart';
import 'package:book_library_interface/features/loans/presentation/screens/all_loans_screen.dart';
import 'package:book_library_interface/features/my_loans/presentation/screens/my_loans_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void _setNarrowPhoneViewport(WidgetTester tester) {
  // Base 360x800dp from the UI Design System to catch any overflow on small phones
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    LoansRepository.resetMockStore();
  });

  group('MyLoansScreen', () {
    testWidgets('hides duplicate bottom nav by default and switches tabs cleanly', (
      tester,
    ) async {
      _setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const MyLoansScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Should NOT render an inner NavigationBar by default (avoids double nav bar)
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Dune'), findsOneWidget);

      await tester.tap(find.text('Overdue (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Atomic Habits'), findsOneWidget);

      await tester.tap(find.text('Returned (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Project Hail Mary'), findsOneWidget);
    });
  });

  group('AllLoansScreen', () {
    testWidgets('persists returned overdue books across screen remounts', (
      tester,
    ) async {
      _setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const AllLoansScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Scroll horizontal filter bar left so Overdue (2) is centered on 360dp width
      await tester.drag(find.text('Borrowed (2)'), const Offset(-180, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overdue (2)'));
      await tester.pumpAndSettle();

      // Return both overdue books
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.text('Mark Returned').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm Return'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
      }

      expect(find.text('Overdue (0)'), findsOneWidget);
      expect(find.text('No overdue loans!'), findsOneWidget);

      // Simulate leaving the tab and coming back (brand-new AllLoansScreen instance)
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const AllLoansScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Overdue MUST still be 0 (not reset to 2!)
      await tester.drag(find.text('Borrowed (2)'), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.text('Overdue (0)'), findsOneWidget);
      expect(find.text('Returned (3)'), findsOneWidget);
    });
  });

  group('InventoryOverviewScreen', () {
    testWidgets('renders KPIs, filters damaged, and opens copy sheet cleanly', (
      tester,
    ) async {
      _setNarrowPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const InventoryOverviewScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Inventory Overview'), findsOneWidget);
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Atomic Habits').first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('Physical Copies (4)'), findsOneWidget);
    });
  });
}
