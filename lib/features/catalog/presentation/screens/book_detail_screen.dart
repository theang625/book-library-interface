import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/role_guard.dart';
import '../../../../core/theme/app_colors.dart';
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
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
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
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
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.qr_code_2_rounded,
                              color: AppColors.primary,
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
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_available_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '14-day loan · Due by ${_formatDate(expectedDue)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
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
    final role = RoleGuard.effectiveRole(ref.watch(currentUserRoleProvider));
    final canManage = RoleGuard.canManageCatalog(role);
    final bookAsync = ref.watch(bookDetailProvider(bookId));
    final inventoryAsync = ref.watch(bookInventoryProvider(bookId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Details'),
        actions: [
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
        data: (book) => RefreshIndicator(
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
              // Header card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (book.category != null) ...[
                        StatusBadge(
                          label: book.category!.name,
                          tone: BadgeTone.neutral,
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        book.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'by ${book.authors}',
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (book.isbn != null && book.isbn!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.qr_code_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'ISBN: ${book.isbn}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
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
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            minimumSize: const Size.fromHeight(44),
                          ),
                          icon: const Icon(
                            Icons.auto_stories_outlined,
                            size: 18,
                          ),
                          label: const Text('Read Book'),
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

              // Description
              if (book.description != null && book.description!.isNotEmpty) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          book.description!,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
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
              const SizedBox(height: 24),
            ],
          ),
        ),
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: inventoryAsync.when(
          loading: () => const Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text(
                'Loading live availability...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
          error: (_, _) => const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.textMuted),
              SizedBox(width: 8),
              Text(
                'Availability counts unavailable right now.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
          data: (inventory) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Live Availability',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label: inventory.isAvailable
                        ? 'Available'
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
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  _CountTile(
                    label: 'Available',
                    value: inventory.availableCopies,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 10),
                  _CountTile(
                    label: 'Borrowed',
                    value: inventory.borrowedCopies,
                    color: AppColors.warning,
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
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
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
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
