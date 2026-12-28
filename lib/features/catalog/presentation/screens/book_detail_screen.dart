import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/role_guard.dart';
import '../../../../core/storage/library_preferences_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/book_cover_widget.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/catalog_repository.dart';
import '../../domain/models/book.dart';
import '../providers/catalog_providers.dart';
import '../widgets/ai_summary_card.dart';
import 'book_reader_screen.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  bool _isBorrowing = false;
  bool _descriptionExpanded = false;

  int get bookId => widget.bookId;

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Book'),
        content: const Text(
          'Are you sure you want to delete this book? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(88, 40),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(catalogRepositoryProvider).deleteBook(bookId);
      ref.read(catalogListProvider.notifier).removeBookLocally(bookId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Book deleted.')),
        );
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _openBorrowDialog(Book book, BookInventory inventory) async {
    final availableCopies = inventory.availableCopyItems;
    BookInventoryCopy? selectedCopy = inventory.firstBorrowableCopy;
    final expectedDue = DateTime.now().add(const Duration(days: 14));

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Borrow Book',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      book.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'by ${book.authors}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (availableCopies.length > 1) ...[
                      DropdownButtonFormField<int>(
                        initialValue: selectedCopy?.id,
                        decoration: const InputDecoration(
                          labelText: 'Select Available Copy',
                          prefixIcon: Icon(Icons.qr_code_2_rounded),
                        ),
                        items: availableCopies
                            .map(
                              (copy) => DropdownMenuItem<int>(
                                value: copy.id,
                                child: Text(
                                  '${copy.barcode.isEmpty ? "Copy #${copy.id}" : copy.barcode} (${copy.condition})',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          setSheetState(() {
                            selectedCopy = availableCopies.firstWhere(
                              (c) => c.id == id,
                              orElse: () => availableCopies.first,
                            );
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ] else if (selectedCopy != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkSurfaceMuted
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.qr_code_2_rounded,
                              color: AppColors.primaryLight,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Copy: ${selectedCopy!.barcode.isEmpty ? "#${selectedCopy!.id}" : selectedCopy!.barcode} · Condition: ${selectedCopy!.condition}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkPrimaryContainer
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_available_rounded,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '14-day loan · Due by ${_formatDate(expectedDue)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            icon: const Icon(Icons.bookmark_add_rounded),
                            label: const Text('Confirm Borrow'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBorrowing = true);
    try {
      final result = await ref.read(catalogRepositoryProvider).borrowBook(
            bookId: bookId,
            bookCopyId: selectedCopy?.id,
          );
      ref.invalidate(bookInventoryProvider(bookId));
      ref.read(catalogListProvider.notifier).refresh();
      if (!mounted) return;
      setState(() => _isBorrowing = false);

      final dueText = result.dueAt != null
          ? ' Due ${_formatDate(result.dueAt!)}.'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${result.message}$dueText'),
          action: SnackBarAction(
            label: 'My Loans',
            onPressed: () => context.push('/my-loans'),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isBorrowing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBorrowing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not borrow this book right now.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final role = RoleGuard.effectiveRole(ref.watch(currentUserRoleProvider));
    final canManage = RoleGuard.canManageCatalog(role);
    final bookAsync = ref.watch(bookDetailProvider(bookId));
    final inventoryAsync = ref.watch(bookInventoryProvider(bookId));
    final prefs = ref.watch(libraryPreferencesProvider);
    final catalogBooks =
        ref.watch(catalogListProvider).value?.books ?? const <Book>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Details'),
        actions: [
          if (bookAsync.hasValue) ...[
            Builder(
              builder: (context) {
                final book = bookAsync.value!;
                final isFav = prefs.isFavorite(book.uniqueKey);
                return IconButton(
                  tooltip:
                      isFav ? 'Remove from Reading List' : 'Save to Reading List',
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? const Color(0xFFE11D48) : null,
                  ),
                  onPressed: () {
                    ref
                        .read(libraryPreferencesProvider.notifier)
                        .toggleFavoriteBook(book);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isFav
                              ? 'Removed from Reading List'
                              : 'Saved to your Reading List',
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
          if (canManage && bookAsync.hasValue) ...[
            IconButton(
              tooltip: 'Edit book',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(
                '/books/$bookId/edit',
                extra: bookAsync.value,
              ),
            ),
            IconButton(
              tooltip: 'Delete book',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _confirmDelete,
            ),
          ],
        ],
      ),
      body: bookAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () {
            ref.invalidate(bookDetailProvider(bookId));
            ref.invalidate(bookInventoryProvider(bookId));
          },
        ),
        data: (book) {
          final progress = prefs.progressFor(book.uniqueKey);
          final similarBooks = catalogBooks
              .where(
                (b) =>
                    b.id != book.id &&
                    (book.categoryId == 0 || b.categoryId == book.categoryId),
              )
              .take(8)
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(bookDetailProvider(bookId));
              ref.invalidate(bookInventoryProvider(bookId));
              await Future.wait([
                ref.read(bookDetailProvider(bookId).future),
                ref.read(bookInventoryProvider(bookId).future),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Hero Book Header Card
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BookCoverWidget(
                              title: book.title,
                              author: book.authors,
                              coverUrl: book.coverUrl,
                              isbn: book.isbn,
                              googleBookId: book.googleBookId,
                              width: 102,
                              height: 150,
                              borderRadius: 14,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (book.category != null) ...[
                                    StatusBadge(
                                      label: book.category!.name,
                                      tone: BadgeTone.info,
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Text(
                                    book.title,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'by ${book.authors}',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: textSecondary,
                                    ),
                                  ),
                                  if (book.isbn != null &&
                                      book.isbn!.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.qr_code_rounded,
                                          size: 15,
                                          color: textSecondary,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            'ISBN: ${book.isbn}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (progress != null) ...[
                                    const SizedBox(height: 10),
                                    StatusBadge(
                                      label:
                                          '${progress.progressPercent}% Read',
                                      tone: BadgeTone.success,
                                      icon: Icons.auto_stories_rounded,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => BookReaderScreen(
                                    args: BookReaderArgs.fromBook(book),
                                  ),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.primary,
                              side: BorderSide(
                                color: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.primary,
                              ),
                              minimumSize: const Size.fromHeight(46),
                            ),
                            icon: const Icon(
                              Icons.auto_stories_outlined,
                              size: 19,
                            ),
                            label: Text(
                              progress != null
                                  ? 'Read Book · Continue (${progress.progressPercent}%)'
                                  : 'Read Book',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Live availability counts + Borrow / Lend action
                _AvailabilitySection(
                  inventoryAsync: inventoryAsync,
                  canManage: canManage,
                  isBorrowing: _isBorrowing,
                  onBorrow: (inventory) => _openBorrowDialog(book, inventory),
                  onStaffCheckout: () => context.push('/scanner'),
                  onStaffManageCopies: () => context.push('/copies'),
                ),
                const SizedBox(height: 14),

                // Expandable Description
                if (book.description != null &&
                    book.description!.trim().isNotEmpty) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About this Book',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            book.description!.trim(),
                            maxLines: _descriptionExpanded ? null : 5,
                            overflow: _descriptionExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.55,
                              color: textSecondary,
                            ),
                          ),
                          if (book.description!.trim().length > 240)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () => setState(
                                  () => _descriptionExpanded =
                                      !_descriptionExpanded,
                                ),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(64, 34),
                                ),
                                child: Text(
                                  _descriptionExpanded
                                      ? 'Show less'
                                      : 'Read more',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // AI Summary card (POST /ai/summarize/{id})
                AiSummaryCard(bookId: bookId),

                // Similar Books & Related Recommendations
                if (similarBooks.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Similar Books',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      if (book.category != null)
                        Text(
                          book.category!.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 196,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: similarBooks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final related = similarBooks[index];
                        return SizedBox(
                          width: 112,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => context.push('/books/${related.id}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BookCoverWidget(
                                  title: related.title,
                                  author: related.authors,
                                  coverUrl: related.coverUrl,
                                  isbn: related.isbn,
                                  googleBookId: related.googleBookId,
                                  width: 112,
                                  height: 146,
                                  borderRadius: 12,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  related.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                Text(
                                  related.authors,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 28),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AvailabilitySection extends StatelessWidget {
  const _AvailabilitySection({
    required this.inventoryAsync,
    required this.canManage,
    required this.isBorrowing,
    required this.onBorrow,
    required this.onStaffCheckout,
    required this.onStaffManageCopies,
  });

  final AsyncValue<BookInventory> inventoryAsync;
  final bool canManage;
  final bool isBorrowing;
  final ValueChanged<BookInventory> onBorrow;
  final VoidCallback onStaffCheckout;
  final VoidCallback onStaffManageCopies;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: inventoryAsync.when(
          loading: () => Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'Loading live availability...',
                style: TextStyle(color: textSecondary),
              ),
            ],
          ),
          error: (_, _) => Row(
            children: [
              Icon(Icons.info_outline_rounded, color: textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Availability counts unavailable right now.',
                  style: TextStyle(color: textSecondary),
                ),
              ),
            ],
          ),
          data: (inventory) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Live Availability',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label: inventory.isAvailable
                        ? '${inventory.availableCopies} Available'
                        : (inventory.totalCopies == 0
                            ? 'No copies'
                            : 'All borrowed'),
                    tone: inventory.isAvailable
                        ? BadgeTone.success
                        : BadgeTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _CountTile(
                    label: 'Total',
                    value: inventory.totalCopies,
                    color: isDark ? AppColors.darkPrimary : AppColors.primary,
                    textSecondary: textSecondary,
                  ),
                  const SizedBox(width: 10),
                  _CountTile(
                    label: 'Available',
                    value: inventory.availableCopies,
                    color: AppColors.success,
                    textSecondary: textSecondary,
                  ),
                  const SizedBox(width: 10),
                  _CountTile(
                    label: 'Borrowed',
                    value: inventory.borrowedCopies,
                    color: AppColors.warning,
                    textSecondary: textSecondary,
                  ),
                ],
              ),
              if (inventory.conditionBreakdown.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in inventory.conditionBreakdown.entries)
                      StatusBadge(
                        label: '${entry.key}: ${entry.value}',
                        tone: BadgeTone.neutral,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              if (canManage)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onStaffCheckout,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                        ),
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 18,
                        ),
                        label: const Text('Lend / Checkout'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onStaffManageCopies,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('Manage Copies'),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: inventory.isAvailable && !isBorrowing
                        ? () => onBorrow(inventory)
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: isBorrowing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            inventory.isAvailable
                                ? Icons.bookmark_add_rounded
                                : Icons.block_rounded,
                            size: 19,
                          ),
                    label: Text(
                      isBorrowing
                          ? 'Borrowing...'
                          : (inventory.isAvailable
                              ? 'Borrow This Book'
                              : (inventory.totalCopies == 0
                                  ? 'No Copies Available'
                                  : 'All Copies Currently Borrowed')),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.label,
    required this.value,
    required this.color,
    required this.textSecondary,
  });

  final String label;
  final int value;
  final Color color;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
