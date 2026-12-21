// lib/providers/categories_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category.dart';
import '../repositories/category_repository.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository();
});

class CategoriesNotifier extends StateNotifier<AsyncValue<List<Category>>> {
  final CategoryRepository _repository;

  CategoriesNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final categories = await _repository.getAllCategories();
      state = AsyncValue.data(categories);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addCategory(Category category) async {
    await _repository.insertCategory(category);
    await loadCategories();
  }

  Future<void> updateCategory(Category category) async {
    await _repository.updateCategory(category);
    await loadCategories();
  }

  Future<bool> deleteCategory(String id) async {
    final success = await _repository.deleteCategory(id);
    if (success) {
      await loadCategories();
    }
    return success;
  }
}

final categoriesProvider = StateNotifierProvider<CategoriesNotifier, AsyncValue<List<Category>>>((ref) {
  final repo = ref.watch(categoryRepositoryProvider);
  return CategoriesNotifier(repo);
});

final expenseCategoriesProvider = Provider<List<Category>>((ref) {
  final asyncVal = ref.watch(categoriesProvider);
  return asyncVal.when(
    data: (list) => list.where((c) => c.type == 'expense').toList(),
    loading: () => [],
    error: (err, stack) => [],
  );
});

final incomeCategoriesProvider = Provider<List<Category>>((ref) {
  final asyncVal = ref.watch(categoriesProvider);
  return asyncVal.when(
    data: (list) => list.where((c) => c.type == 'income').toList(),
    loading: () => [],
    error: (err, stack) => [],
  );
});
