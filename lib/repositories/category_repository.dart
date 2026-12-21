// lib/repositories/category_repository.dart
import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/category.dart';

class CategoryRepository {
  Future<List<Category>> getAllCategories() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('categories', orderBy: 'name ASC');
    return result.map((e) => Category.fromMap(e)).toList();
  }

  Future<List<Category>> getCategoriesByType(String type) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('categories', where: 'type = ?', whereArgs: [type], orderBy: 'name ASC');
    return result.map((e) => Category.fromMap(e)).toList();
  }

  Future<Category?> getCategoryById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('categories', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Category.fromMap(result.first);
    }
    return null;
  }

  Future<void> insertCategory(Category category) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateCategory(Category category) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('categories', category.toMap(), where: 'id = ?', whereArgs: [category.id]);
  }

  Future<bool> deleteCategory(String id) async {
    final db = await DatabaseHelper.instance.database;

    // Check if category is used in transactions or budgets
    final txCount = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM transactions WHERE category_id = ?',
      [id],
    ));

    final budgetCount = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM budgets WHERE category_id = ?',
      [id],
    ));

    if ((txCount ?? 0) > 0 || (budgetCount ?? 0) > 0) {
      // Historical references exist - protect category
      return false;
    }

    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    return true;
  }
}
