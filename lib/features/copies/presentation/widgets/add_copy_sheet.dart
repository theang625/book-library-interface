import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/models/book_copy_model.dart';

class AddCopyRequest {
  final BookOptionModel book;
  final int quantity;
  final String condition;
  final bool isBulk;

  const AddCopyRequest({
    required this.book,
    required this.quantity,
    required this.condition,
    required this.isBulk,
  });
}

Future<AddCopyRequest?> showAddCopySheet(
  BuildContext context, {
  required List<BookOptionModel> books,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return showModalBottomSheet<AddCopyRequest>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _AddCopySheetContent(books: books),
  );
}

class _AddCopySheetContent extends StatefulWidget {
  final List<BookOptionModel> books;

  const _AddCopySheetContent({required this.books});

  @override
  State<_AddCopySheetContent> createState() => _AddCopySheetContentState();
}

class _AddCopySheetContentState extends State<_AddCopySheetContent> {
  late BookOptionModel _selectedBook;
  bool _isBulk = false;
  int _quantity = 5;
  String _condition = 'new';

  @override
  void initState() {
    super.initState();
    _selectedBook = widget.books.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveQty = _isBulk ? _quantity : 1;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Physical Copies',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Auto-generates unique LIB-XXXXXXXX barcodes for inventory.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),

              // Single vs Bulk toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF131726)
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _ModeTab(
                      label: 'Single Copy',
                      selected: !_isBulk,
                      onTap: () => setState(() => _isBulk = false),
                    ),
                    _ModeTab(
                      label: 'Bulk Copies',
                      selected: _isBulk,
                      onTap: () => setState(() => _isBulk = true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Book selector
              const Text(
                'Select Book',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<BookOptionModel>(
                initialValue: _selectedBook,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF131726)
                      : AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF2B3147)
                          : AppColors.borderFaint,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF2B3147)
                          : AppColors.borderFaint,
                    ),
                  ),
                ),
                items: widget.books
                    .map(
                      (book) => DropdownMenuItem(
                        value: book,
                        child: Text(
                          '${book.title} — ${book.authors}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedBook = value);
                },
              ),

              // Bulk quantity picker
              if (_isBulk) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'Quantity',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _quantity > 2
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: _quantity < 50
                          ? () => setState(() => _quantity++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [2, 5, 10, 20].map((preset) {
                    return ChoiceChip(
                      label: Text('$preset copies'),
                      selected: _quantity == preset,
                      onSelected: (_) => setState(() => _quantity = preset),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 16),
              const Text(
                'Copy Condition',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['new', 'good', 'fair', 'damaged'].map((cond) {
                  final selected = _condition == cond;
                  return ChoiceChip(
                    label: Text(cond[0].toUpperCase() + cond.substring(1)),
                    selected: selected,
                    onSelected: (_) => setState(() => _condition = cond),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Preview info banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : AppColors.primarySoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 18,
                      color: isDark
                          ? const Color(0xFF93C5FD)
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Will generate $effectiveQty new LIB-XXXXXXXX ${effectiveQty == 1 ? 'barcode' : 'barcodes'} (${_condition.toUpperCase()})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFBFDBFE)
                              : AppColors.onPrimarySoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop(
                      AddCopyRequest(
                        book: _selectedBook,
                        quantity: effectiveQty,
                        condition: _condition,
                        isBulk: _isBulk,
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(
                    _isBulk
                        ? 'Create $_quantity Copies'
                        : 'Create Physical Copy',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? const Color(0xFF252C44) : AppColors.surface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? (isDark ? Colors.white : AppColors.primary)
                    : (isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
