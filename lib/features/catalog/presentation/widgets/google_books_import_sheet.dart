import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/catalog_repository.dart';
import '../../domain/models/book.dart';
import '../../domain/models/google_book_volume.dart';
import '../providers/catalog_providers.dart';

/// Opens Screen 17: Google Books Search & Import as a modal bottom sheet.
Future<Book?> showGoogleBooksImportSheet(BuildContext context) {
  return showModalBottomSheet<Book>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const GoogleBooksImportSheet(),
  );
}

class GoogleBooksImportSheet extends ConsumerStatefulWidget {
  const GoogleBooksImportSheet({super.key});

  @override
  ConsumerState<GoogleBooksImportSheet> createState() =>
      _GoogleBooksImportSheetState();
}

class _GoogleBooksImportSheetState
    extends ConsumerState<GoogleBooksImportSheet> {
  final _searchController = TextEditingController();
  GoogleBookVolume? _selectedVolume;
  int? _selectedCategoryId;
  int _copiesCount = 1;
  String _condition = 'new';
  bool _isImporting = false;
  String? _importError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _runSearch() {
    setState(() {
      _selectedVolume = null;
      _importError = null;
    });
    ref
        .read(googleBooksSearchProvider.notifier)
        .search(_searchController.text);
  }

  Future<void> _importSelected() async {
    final volume = _selectedVolume;
    if (volume == null) return;

    setState(() {
      _isImporting = true;
      _importError = null;
    });

    try {
      final book = await ref.read(catalogRepositoryProvider).importGoogleBook(
            googleBookId: volume.googleBookId,
            categoryId: _selectedCategoryId,
            copiesCount: _copiesCount,
            condition: _condition,
          );
      ref.read(catalogListProvider.notifier).refresh();
      ref.read(categoriesProvider.notifier).refresh();
      if (mounted) {
        Navigator.of(context).pop(book);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _importError = e.message;
          _isImporting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _importError = e.toString();
          _isImporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    if (_selectedVolume != null)
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: _isImporting
                            ? null
                            : () => setState(() {
                                  _selectedVolume = null;
                                  _importError = null;
                                }),
                      ),
                    Expanded(
                      child: Text(
                        _selectedVolume == null
                            ? 'Import from Google Books'
                            : 'Preview & Import',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed:
                          _isImporting ? null : () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _selectedVolume == null
                    ? _buildSearchView(scrollController)
                    : _buildPreviewView(scrollController, _selectedVolume!),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchView(ScrollController scrollController) {
    final resultsAsync = ref.watch(googleBooksSearchProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _runSearch(),
                  decoration: InputDecoration(
                    hintText: 'Title, author, or ISBN...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(googleBooksSearchProvider.notifier)
                                  .clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _runSearch,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(84, 48),
                ),
                child: const Text('Search'),
              ),
            ],
          ),
        ),
        Expanded(
          child: resultsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorState(
              message: e.toString(),
              onRetry: _runSearch,
            ),
            data: (items) {
              if (_searchController.text.trim().isEmpty && items.isEmpty) {
                return const EmptyState(
                  icon: Icons.menu_book_rounded,
                  title: 'Search Google Books',
                  message:
                      'Look up titles, authors, or ISBNs to preview metadata and import directly into your catalog.',
                );
              }
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching volumes',
                  message: 'Try a different title, author, or ISBN.',
                );
              }

              return ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final volume = items[index];
                  return _GoogleVolumeTile(
                    volume: volume,
                    onTap: () => setState(() {
                      _selectedVolume = volume;
                      _importError = null;
                    }),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewView(
    ScrollController scrollController,
    GoogleBookVolume volume,
  ) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _VolumeThumbnail(url: volume.thumbnail, width: 76, height: 112),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    volume.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    volume.authors,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (volume.isbn != null && volume.isbn!.isNotEmpty)
                        StatusBadge(label: 'ISBN ${volume.isbn}'),
                      if (volume.pageCount != null)
                        StatusBadge(label: '${volume.pageCount} pages'),
                      ...volume.categories
                          .take(2)
                          .map((c) => StatusBadge(label: c)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (volume.description != null && volume.description!.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Description',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            volume.description!,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.textPrimary,
            ),
          ),
        ],
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 14),
        const Text(
          'Import Settings',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        categoriesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => const SizedBox.shrink(),
          data: (categories) => DropdownButtonFormField<int?>(
            initialValue: _selectedCategoryId,
            decoration: const InputDecoration(
              labelText: 'Category (optional)',
              helperText: 'Leave blank to auto-create from Google metadata',
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Auto-detect category'),
              ),
              ...categories.map(
                (c) => DropdownMenuItem<int?>(
                  value: c.id,
                  child: Text(c.name),
                ),
              ),
            ],
            onChanged: _isImporting
                ? null
                : (value) => setState(() => _selectedCategoryId = value),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _copiesCount,
                decoration: const InputDecoration(labelText: 'Initial copies'),
                items: const [0, 1, 2, 3, 5, 10]
                    .map(
                      (count) => DropdownMenuItem(
                        value: count,
                        child: Text(count == 1 ? '1 copy' : '$count copies'),
                      ),
                    )
                    .toList(),
                onChanged: _isImporting
                    ? null
                    : (value) => setState(() => _copiesCount = value ?? 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _condition,
                decoration: const InputDecoration(labelText: 'Condition'),
                items: const ['new', 'good', 'fair', 'damaged']
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c[0].toUpperCase() + c.substring(1)),
                      ),
                    )
                    .toList(),
                onChanged: _isImporting
                    ? null
                    : (value) => setState(() => _condition = value ?? 'new'),
              ),
            ),
          ],
        ),
        if (_importError != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.errorSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _importError!,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        ],
        const SizedBox(height: 20),
        AppButton(
          label: 'Import to Library Catalog',
          icon: Icons.download_rounded,
          isLoading: _isImporting,
          onPressed: _importSelected,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _GoogleVolumeTile extends StatelessWidget {
  const _GoogleVolumeTile({
    required this.volume,
    required this.onTap,
  });

  final GoogleBookVolume volume;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _VolumeThumbnail(url: volume.thumbnail, width: 46, height: 68),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      volume.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      volume.authors,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (volume.isbn != null && volume.isbn!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'ISBN ${volume.isbn}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VolumeThumbnail extends StatelessWidget {
  const _VolumeThumbnail({
    required this.url,
    required this.width,
    required this.height,
  });

  final String? url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final validUrl = url != null && url!.startsWith('http') ? url : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: validUrl != null
          ? Image.network(
              validUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceMuted,
      child: const Icon(
        Icons.menu_book_rounded,
        color: AppColors.textMuted,
      ),
    );
  }
}
