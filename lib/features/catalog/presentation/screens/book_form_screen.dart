import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/catalog_repository.dart';
import '../../domain/models/book.dart';
import '../providers/catalog_providers.dart';

class BookFormScreen extends ConsumerStatefulWidget {
  const BookFormScreen({super.key, this.existingBook});

  final Book? existingBook;

  bool get isEditing => existingBook != null;

  @override
  ConsumerState<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends ConsumerState<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _authorsController;
  late final TextEditingController _isbnController;
  late final TextEditingController _descriptionController;

  int? _categoryId;
  bool _isSaving = false;
  String? _formError;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    final book = widget.existingBook;
    _titleController = TextEditingController(text: book?.title ?? '');
    _authorsController = TextEditingController(text: book?.authors ?? '');
    _isbnController = TextEditingController(text: book?.isbn ?? '');
    _descriptionController =
        TextEditingController(text: book?.description ?? '');
    _categoryId = book?.categoryId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorsController.dispose();
    _isbnController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field)) return;
    setState(() {
      _fieldErrors = Map.of(_fieldErrors)..remove(field);
    });
  }

  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _fieldErrors = const {};
    });

    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      setState(() {
        _fieldErrors = const {'category_id': 'Please select a category.'};
      });
      return;
    }

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final Book saved;
      if (widget.isEditing) {
        saved = await repo.updateBook(
          id: widget.existingBook!.id,
          title: _titleController.text,
          authors: _authorsController.text,
          categoryId: _categoryId!,
          isbn: _isbnController.text,
          description: _descriptionController.text,
        );
        ref.invalidate(bookDetailProvider(saved.id));
      } else {
        saved = await repo.createBook(
          title: _titleController.text,
          authors: _authorsController.text,
          categoryId: _categoryId!,
          isbn: _isbnController.text,
          description: _descriptionController.text,
        );
      }

      ref.read(catalogListProvider.notifier).refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEditing ? 'Book updated.' : 'Book created.',
            ),
          ),
        );
        context.pop(saved);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isValidationError && e.fieldErrors.isNotEmpty) {
        setState(() {
          _fieldErrors = {
            for (final entry in e.fieldErrors.entries)
              if (entry.value.isNotEmpty) entry.key: entry.value.first,
          };
          _formError = e.message;
          _isSaving = false;
        });
      } else {
        setState(() {
          _formError = e.message;
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _formError = e.toString();
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Book' : 'Add Book'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_formError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _formError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            AppTextField(
              controller: _titleController,
              label: 'Title *',
              hint: 'e.g. Clean Architecture',
              errorText: _fieldErrors['title'],
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearFieldError('title'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required.' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _authorsController,
              label: 'Author(s) *',
              hint: 'e.g. Robert C. Martin',
              errorText: _fieldErrors['authors'],
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearFieldError('authors'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Author(s) is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            categoriesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(
                'Failed to load categories: $e',
                style: const TextStyle(color: AppColors.error),
              ),
              data: (categories) {
                final validValue =
                    categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : null;
                return DropdownButtonFormField<int>(
                  initialValue: validValue,
                  decoration: InputDecoration(
                    labelText: 'Category *',
                    errorText: _fieldErrors['category_id'],
                  ),
                  items: categories
                      .map(
                        (c) => DropdownMenuItem<int>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _categoryId = value);
                    _clearFieldError('category_id');
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _isbnController,
              label: 'ISBN',
              hint: 'e.g. 9780134494166',
              errorText: _fieldErrors['isbn'],
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearFieldError('isbn'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Brief summary of the book...',
              errorText: _fieldErrors['description'],
              maxLines: 5,
              onChanged: (_) => _clearFieldError('description'),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: widget.isEditing ? 'Save Changes' : 'Create Book',
              icon: widget.isEditing ? Icons.save_outlined : Icons.add_rounded,
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
