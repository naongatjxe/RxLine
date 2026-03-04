import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../models/category.dart';
import '../../utils/app_theme.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final _db = DatabaseHelper.instance;
  List<Category> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cats = await _db.getCategories();
    setState(() {
      _categories = cats;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Categories',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                FilledButton.icon(
                  onPressed: () => _showCategoryDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Category'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _categories.isEmpty
                      ? Center(
                          child: Text('No categories yet',
                              style: TextStyle(color: AppTheme.secondaryText(context))))
                      : Card(
                          child: ListView.separated(
                            itemCount: _categories.length,
                            separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                            itemBuilder: (ctx, i) {
                              final cat = _categories[i];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.primaryGreen
                                      .withValues(alpha: 0.15),
                                  child: const Icon(Icons.category,
                                      color: AppTheme.primaryGreen),
                                ),
                                title: Text(cat.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: AppTheme.accentBlue),
                                      onPressed: () => _showCategoryDialog(
                                          category: cat),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: AppTheme.accentRed),
                                      onPressed: () => _deleteCategory(cat),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteCategory(Category cat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Delete "${cat.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style:
                  FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _db.deleteCategory(cat.id!);
      _load();
    }
  }

  Future<void> _showCategoryDialog({Category? category}) async {
    final isEdit = category != null;
    final nameCtrl = TextEditingController(text: category?.name ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Category' : 'Add Category'),
        content: SizedBox(
          width: 350,
          child: TextField(
            controller: nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(
                labelText: 'Category Name', border: OutlineInputBorder()),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              if (isEdit) {
                category.name = nameCtrl.text.trim();
                await _db.updateCategory(category);
              } else {
                await _db
                    .insertCategory(Category(name: nameCtrl.text.trim()));
              }
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: Text(isEdit ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
}
