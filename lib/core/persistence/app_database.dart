import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'seed_data.dart';

/// Local SQLite database storing pass wallet, transactions, orders, schedule,
/// nutrition overrides, kitchen edits, and 90-day demand history.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;
  static AppDatabase? _instance;

  static Future<AppDatabase> open() async {
    if (_instance != null) return _instance!;
    final dir = await getDatabasesPath();
    final dbPath = p.join(dir, 'swiggy_stay.db');
    final db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
        await SeedData.seed(db);
      },
    );
    _instance = AppDatabase._(db);
    return _instance!;
  }

  static Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY,
        phone TEXT NOT NULL,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        selected_address_id TEXT NOT NULL,
        dietary_preference TEXT NOT NULL,
        fitness_goal TEXT NOT NULL,
        allergies_csv TEXT NOT NULL,
        managed_kitchen_id TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_pass (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        plan_id TEXT NOT NULL,
        plan_name TEXT NOT NULL,
        total_half_units INTEGER NOT NULL,
        remaining_half_units INTEGER NOT NULL,
        reserved_half_units INTEGER NOT NULL,
        valid_from TEXT NOT NULL,
        valid_until TEXT NOT NULL,
        renewal_date TEXT NOT NULL,
        rollover_half_units INTEGER NOT NULL,
        is_paused INTEGER NOT NULL,
        pause_until TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE pass_transactions (
        id TEXT PRIMARY KEY,
        pass_id TEXT NOT NULL,
        type TEXT NOT NULL,
        delta_half_units INTEGER NOT NULL,
        description TEXT NOT NULL,
        created_at TEXT NOT NULL,
        meal_tier TEXT,
        reference_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        kitchen_id TEXT NOT NULL,
        kitchen_name TEXT NOT NULL,
        item_id TEXT NOT NULL,
        item_name TEXT NOT NULL,
        tier TEXT NOT NULL,
        credit_half_units INTEGER NOT NULL,
        menu_price_inr INTEGER NOT NULL,
        protein_grams REAL NOT NULL,
        carbs_grams REAL NOT NULL,
        calories INTEGER NOT NULL,
        status TEXT NOT NULL,
        placed_at TEXT NOT NULL,
        eta_minutes INTEGER NOT NULL,
        delivery_partner_name TEXT NOT NULL,
        address_label TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        rating INTEGER,
        feedback TEXT,
        is_scheduled INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE scheduled_meals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        slot TEXT NOT NULL,
        scheduled_at TEXT NOT NULL,
        kitchen_id TEXT NOT NULL,
        kitchen_name TEXT NOT NULL,
        item_id TEXT NOT NULL,
        item_name TEXT NOT NULL,
        tier TEXT NOT NULL,
        reserved_half_units INTEGER NOT NULL,
        protein_grams REAL NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE nutrition_overrides (
        item_id TEXT PRIMARY KEY,
        kitchen_id TEXT NOT NULL,
        item_name TEXT NOT NULL,
        price_inr INTEGER NOT NULL,
        daily_cap INTEGER NOT NULL,
        protein_grams REAL NOT NULL,
        carbs_grams REAL NOT NULL,
        fat_grams REAL NOT NULL,
        calories INTEGER NOT NULL,
        claimed_tier TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE demand_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date_key TEXT NOT NULL,
        kitchen_id TEXT NOT NULL,
        item_id TEXT NOT NULL,
        tier TEXT NOT NULL,
        units_sold INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_demand_kitchen_date ON demand_history(kitchen_id, date_key)',
    );
    await db.execute(
      'CREATE INDEX idx_orders_user_placed ON orders(user_id, placed_at)',
    );
  }
}
