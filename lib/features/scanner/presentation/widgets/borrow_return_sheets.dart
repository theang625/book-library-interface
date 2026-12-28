import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../../copies/domain/models/book_copy_model.dart';
import '../../data/circulation_repository.dart';
import '../../domain/models/circulation_models.dart';

Future<CirculationReceipt?> showBorrowCheckoutSheet(
  BuildContext context, {
  required ScannedCopyResult scanned,
  required CirculationRepository repository,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<CirculationReceipt>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _BorrowSheetBody(
      scanned: scanned,
      repository: repository,
    ),
  );
}

Future<CirculationReceipt?> showReturnCheckinSheet(
  BuildContext context, {
  required ScannedCopyResult scanned,
  required CirculationRepository repository,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<CirculationReceipt>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ReturnSheetBody(
      scanned: scanned,
      repository: repository,
    ),
  );
}

Future<bool?> showCirculationReceiptSheet(
  BuildContext context, {
  required CirculationReceipt receipt,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF14532D)
                      : AppColors.successSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 32,
                  color: isDark
                      ? const Color(0xFF4ADE80)
                      : AppColors.success,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                receipt.isReturn
                    ? 'Book Returned Successfully'
                    : 'Loan Confirmed',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${receipt.bookTitle} (${receipt.barcode})',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF131726)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _ReceiptRow(label: 'Loan ID', value: '#${receipt.loanId}'),
                    _ReceiptRow(label: 'Member', value: receipt.memberName),
                    _ReceiptRow(
                      label: receipt.isReturn ? 'Condition' : 'Due Date',
                      value: receipt.isReturn
                          ? receipt.condition[0].toUpperCase() +
                                receipt.condition.substring(1)
                          : receipt.formattedDueAt,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text(
                        'Scan Another',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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
}

class _BorrowSheetBody extends StatefulWidget {
  final ScannedCopyResult scanned;
  final CirculationRepository repository;

  const _BorrowSheetBody({
    required this.scanned,
    required this.repository,
  });

  @override
  State<_BorrowSheetBody> createState() => _BorrowSheetBodyState();
}

class _BorrowSheetBodyState extends State<_BorrowSheetBody> {
  final TextEditingController _memberSearchCtrl = TextEditingController();
  List<CirculationMemberModel> _members = const [];
  CirculationMemberModel? _selectedMember;
  bool _loadingMembers = true;
  bool _submitting = false;

  BookCopyItemModel get _copy => widget.scanned.copy;

  String? get _blockReason {
    if (_copy.isBorrowed) {
      final holder = widget.scanned.activeLoan?.borrowerName;
      return holder != null
          ? 'This copy is currently borrowed by $holder and cannot be checked out.'
          : 'This copy is currently borrowed and unavailable.';
    }
    if (_copy.isDamaged) {
      return 'This copy is marked DAMAGED. Repair or update condition before issuing.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadMembers('');
  }

  @override
  void dispose() {
    _memberSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers(String query) async {
    setState(() => _loadingMembers = true);
    final results = await widget.repository.searchMembers(query);
    if (!mounted) return;
    setState(() {
      _members = results;
      _loadingMembers = false;
    });
  }

  Future<void> _submitBorrow() async {
    final member = _selectedMember;
    if (member == null || !member.isActive) return;

    setState(() => _submitting = true);
    final receipt = await widget.repository.borrowCopy(
      copy: _copy,
      member: member,
    );
    if (!mounted) return;
    Navigator.of(context).pop(receipt);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final blocked = _blockReason != null;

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
                'Borrow Book Checkout',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _ScannedCopyHeader(copy: _copy),
              const SizedBox(height: 14),

              if (blocked) ...[
                _WarningBox(message: _blockReason!),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Scan Another Copy'),
                  ),
                ),
              ] else ...[
                const Text(
                  'Select Borrower (Member)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _memberSearchCtrl,
                  onChanged: _loadMembers,
                  decoration: InputDecoration(
                    hintText: 'Search member by name or email...',
                    prefixIcon: const Icon(Icons.person_search_rounded, size: 20),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF131726)
                        : AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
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
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: _loadingMembers
                      ? const Center(child: CircularProgressIndicator())
                      : _members.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'No members found matching "${_memberSearchCtrl.text.trim()}".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: _members.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final member = _members[index];
                            final selected = _selectedMember?.id == member.id;
                            return Material(
                              color: selected
                                  ? (isDark
                                        ? const Color(0xFF252C44)
                                        : AppColors.primarySoft.withValues(
                                            alpha: 0.55,
                                          ))
                                  : (isDark
                                        ? const Color(0xFF131726)
                                        : AppColors.background),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: member.isActive
                                    ? () => setState(
                                        () => _selectedMember = member,
                                      )
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: member.isActive
                                            ? AppColors.primary.withValues(
                                                alpha: 0.16,
                                              )
                                            : AppColors.errorSoft,
                                        child: Text(
                                          member.name[0].toUpperCase(),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: member.isActive
                                                ? AppColors.primary
                                                : AppColors.error,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              member.name,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: member.isActive
                                                    ? null
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                            Text(
                                              member.email,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!member.isActive)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.errorSoft,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Text(
                                            'Inactive',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.onErrorSoft,
                                            ),
                                          ),
                                        )
                                      else if (selected)
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: AppColors.primary,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: (_selectedMember == null || _submitting)
                        ? null
                        : _submitBorrow,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _submitting ? 'Issuing Loan...' : 'Confirm Borrow (14 Days)',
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ReturnSheetBody extends StatefulWidget {
  final ScannedCopyResult scanned;
  final CirculationRepository repository;

  const _ReturnSheetBody({
    required this.scanned,
    required this.repository,
  });

  @override
  State<_ReturnSheetBody> createState() => _ReturnSheetBodyState();
}

class _ReturnSheetBodyState extends State<_ReturnSheetBody> {
  late String _selectedCondition;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedCondition = widget.scanned.copy.condition;
  }

  Future<void> _submitReturn() async {
    setState(() => _submitting = true);
    final receipt = await widget.repository.returnCopy(
      scanned: widget.scanned,
      condition: _selectedCondition,
    );
    if (!mounted) return;
    Navigator.of(context).pop(receipt);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final copy = widget.scanned.copy;
    final loan = widget.scanned.activeLoan;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Return Book Check-In',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _ScannedCopyHeader(copy: copy),
              const SizedBox(height: 14),

              if (loan == null) ...[
                const _WarningBox(
                  message:
                      'This copy has no active loan — it is already marked as available.',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF131726)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: loan.isOverdue
                          ? AppColors.errorBorderSoft
                          : (isDark
                                ? const Color(0xFF2B3147)
                                : AppColors.borderFaint),
                    ),
                  ),
                  child: Column(
                    children: [
                      _ReceiptRow(label: 'Borrower', value: loan.borrowerName),
                      _ReceiptRow(
                        label: 'Borrowed',
                        value: loan.formattedBorrowedAt,
                      ),
                      _ReceiptRow(
                        label: 'Due Date',
                        value: loan.isOverdue
                            ? '${loan.formattedDueAt} (${loan.daysOverdue}d overdue)'
                            : loan.formattedDueAt,
                        isError: loan.isOverdue,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Inspect & Update Copy Condition',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['new', 'good', 'fair', 'damaged'].map((cond) {
                    return ChoiceChip(
                      label: Text(cond[0].toUpperCase() + cond.substring(1)),
                      selected: _selectedCondition == cond,
                      onSelected: (_) =>
                          setState(() => _selectedCondition = cond),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submitReturn,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.assignment_return_rounded),
                    label: Text(
                      _submitting ? 'Completing Return...' : 'Confirm Return',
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannedCopyHeader extends StatelessWidget {
  final BookCopyItemModel copy;

  const _ScannedCopyHeader({required this.copy});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131726) : AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: copy.coverAccent,
              boxShadow: AppShadows.bookCover,
            ),
            clipBehavior: Clip.antiAlias,
            child: copy.coverUrl != null && copy.coverUrl!.isNotEmpty
                ? Image.network(
                    copy.coverUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.menu_book_rounded,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.menu_book_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.bookTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  copy.bookAuthors,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      copy.barcode,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '· ${copy.conditionLabel}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: copy.isDamaged
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningBox extends StatelessWidget {
  final String message;

  const _WarningBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF451218) : AppColors.errorSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF991B1B) : AppColors.errorBorderSoft,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.block_rounded,
            color: isDark ? const Color(0xFFFCA5A5) : AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFFECACA)
                    : AppColors.onErrorSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isError;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isError ? AppColors.error : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
