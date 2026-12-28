import 'package:book_library_interface/core/theme/app_theme.dart';
import 'package:book_library_interface/features/copies/data/book_copies_repository.dart';
import 'package:book_library_interface/features/copies/presentation/screens/book_copies_screen.dart';
import 'package:book_library_interface/features/scanner/data/circulation_repository.dart';
import 'package:book_library_interface/features/scanner/domain/models/circulation_models.dart';
import 'package:book_library_interface/features/scanner/presentation/widgets/borrow_return_sheets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void _setMobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    BookCopiesRepository.resetMockStore();
    CirculationRepository.resetMockStore();
  });
  group('BookCopiesScreen', () {
    testWidgets('loads copies, adds bulk copies, and previews barcode', (
      tester,
    ) async {
      _setMobileViewport(tester);
      final repo = BookCopiesRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BookCopiesScreen(repository: repo),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Book Copies'), findsOneWidget);
      expect(find.text('LIB-00001425'), findsOneWidget);

      // Open Add Copy sheet -> switch to Bulk Copies -> create 5 copies
      await tester.tap(find.text('Add Copy'));
      await tester.pumpAndSettle();

      expect(find.text('Add Physical Copies'), findsOneWidget);
      await tester.tap(find.text('Bulk Copies'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create 5 Copies'));
      await tester.tap(find.text('Create 5 Copies'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      // Newly generated barcode should appear at the top of the list
      expect(find.text('LIB-00006101'), findsOneWidget);

      // Tap newly created copy to open barcode label preview
      await tester.tap(find.text('LIB-00006101'));
      await tester.pumpAndSettle();

      expect(find.text('LIBRARYHUB PHYSICAL COPY LABEL'), findsOneWidget);
      expect(find.text('Copy Code'), findsOneWidget);
      expect(find.text('Print Label'), findsOneWidget);
    });
  });

  group('CirculationRepository & Borrow/Return Sheets', () {
    test('handles lookup 404, borrow checkout, and return check-in', () async {
      final repo = CirculationRepository();

      // Unknown barcode returns null (404)
      final missing = await repo.lookupByBarcode('LIB-99999999');
      expect(missing, isNull);

      // Available copy lookup
      final available = await repo.lookupByBarcode('LIB-00001425');
      expect(available, isNotNull);
      expect(available!.copy.isAvailable, isTrue);

      // Borrow copy -> copy becomes borrowed with an active loan
      final members = await repo.searchMembers('Maya');
      expect(members, isNotEmpty);

      final borrowReceipt = await repo.borrowCopy(
        copy: available.copy,
        member: members.first,
      );
      expect(borrowReceipt.isReturn, isFalse);
      expect(borrowReceipt.memberName, 'Maya Lin');

      final afterBorrow = await repo.lookupByBarcode('LIB-00001425');
      expect(afterBorrow!.copy.isBorrowed, isTrue);
      expect(afterBorrow.activeLoan, isNotNull);

      // Return copy -> copy becomes available again with updated condition
      final returnReceipt = await repo.returnCopy(
        scanned: afterBorrow,
        condition: 'fair',
      );
      expect(returnReceipt.isReturn, isTrue);
      expect(returnReceipt.condition, 'fair');

      final afterReturn = await repo.lookupByBarcode('LIB-00001425');
      expect(afterReturn!.copy.isAvailable, isTrue);
      expect(afterReturn.copy.condition, 'fair');
      expect(afterReturn.activeLoan, isNull);
    });

    testWidgets('blocks checkout for damaged copy and allows valid borrow', (
      tester,
    ) async {
      _setMobileViewport(tester);
      final repo = CirculationRepository();
      final damaged = (await tester.runAsync(
        () => repo.lookupByBarcode('LIB-00002092'),
      ))!;
      final available = (await tester.runAsync(
        () => repo.lookupByBarcode('LIB-00003101'),
      ))!;
      CirculationReceipt? resultReceipt;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showBorrowCheckoutSheet(
                      context,
                      scanned: damaged,
                      repository: repo,
                    ),
                    child: const Text('Open Damaged'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      resultReceipt = await showBorrowCheckoutSheet(
                        context,
                        scanned: available,
                        repository: repo,
                      );
                    },
                    child: const Text('Open Valid'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // 1. Damaged copy is blocked
      await tester.tap(find.text('Open Damaged'));
      await tester.pumpAndSettle();
      expect(find.textContaining('DAMAGED'), findsOneWidget);
      await tester.tap(find.text('Scan Another Copy'));
      await tester.pumpAndSettle();

      // 2. Valid copy allows selecting a member and confirming borrow
      await tester.tap(find.text('Open Valid'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maya Lin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirm Borrow (14 Days)'));
      await tester.tap(find.text('Confirm Borrow (14 Days)'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(resultReceipt, isNotNull);
      expect(resultReceipt!.barcode, 'LIB-00003101');
      expect(resultReceipt!.memberName, 'Maya Lin');
    });

    testWidgets('shows overdue warning and completes return check-in', (
      tester,
    ) async {
      _setMobileViewport(tester);
      final repo = CirculationRepository();
      final overdue = (await tester.runAsync(
        () => repo.lookupByBarcode('LIB-00002091'),
      ))!;
      CirculationReceipt? returnReceipt;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  returnReceipt = await showReturnCheckinSheet(
                    context,
                    scanned: overdue,
                    repository: repo,
                  );
                },
                child: const Text('Open Return'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Return'));
      await tester.pumpAndSettle();

      expect(find.text('Return Book Check-In'), findsOneWidget);
      expect(find.textContaining('overdue'), findsOneWidget);

      await tester.ensureVisible(find.text('Confirm Return'));
      await tester.tap(find.text('Confirm Return'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(returnReceipt, isNotNull);
      expect(returnReceipt!.isReturn, isTrue);
      expect(returnReceipt!.barcode, 'LIB-00002091');
    });
  });
}
