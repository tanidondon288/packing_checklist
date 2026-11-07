import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/packing_item.dart';

/// 持ち物リストをブラウザ内へ保存し、読み込む。
class ItemStorage {
  static const _storageKey = 'packing_items_v1';

  /// 保存済みのリストを読み込む。
  ///
  /// 保存データがない場合と、データが壊れていて読めない場合は空のリストを返す。
  Future<List<PackingItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonText = prefs.getString(_storageKey);
    if (jsonText == null) {
      return [];
    }

    try {
      final decoded = jsonDecode(jsonText) as List<dynamic>;
      return decoded
          .map((entry) => PackingItem.fromJson(entry as Map<String, dynamic>))
          .toList();
    } on FormatException catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
      return [];
    } on TypeError catch (error) {
      debugPrint('保存データを読み込めませんでした: $error');
      return [];
    }
  }

  /// リスト全体を保存する。
  Future<void> save(List<PackingItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonText = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, jsonText);
  }
}
