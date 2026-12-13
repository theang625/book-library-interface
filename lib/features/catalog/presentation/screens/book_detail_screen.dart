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

class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final int bookId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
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

    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(catalogRepositoryProvider).deleteBook(bookId);
      ref.read(catalogListProvider.notifier).removeBookLocally(bookId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Book deleted.')),
        );
        context.pop();
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserRoleProvider);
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
              onPressed: () => _confirmDelete(context, ref),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Live availability counts
              _AvailabilitySection(inventoryAsync: inventoryAsync),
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
  const _AvailabilitySection({required this.inventoryAsync});

  final AsyncValue<BookInventory> inventoryAsync;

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
