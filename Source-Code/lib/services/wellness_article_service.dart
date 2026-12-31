import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wellness_article.dart';
import 'firebase_bootstrap.dart';

/// Manages searchable wellness articles with Firestore sync for admin-managed
/// content and SharedPreferences caching for offline/demo mode.
class WellnessArticleService {
  WellnessArticleService({FirebaseFirestore? firestore}) {
    _firestore = firestore;
  }

  static const _storageKey = 'calm_campus_wellness_articles';

  FirebaseFirestore? _firestore;

  FirebaseFirestore? get _db {
    if (!FirebaseBootstrap.initialized) return null;
    return _firestore ??= FirebaseFirestore.instance;
  }

  static final List<WellnessArticle> defaultArticles = [
    WellnessArticle(
      id: 'art-stress-1',
      title: 'Resetting after academic overload',
      category: 'Stress',
      summary: 'Simple ways to break big exam weeks into calm, manageable steps.',
      content:
          'When deadlines pile up, your nervous system treats every task as urgent. '
          'Pick one 25-minute block, silence non-essential notifications, and take a 5-minute stretch break afterward. '
          'Small resets keep stress from compounding across the day.',
      readTime: '3 min read',
      updatedAt: DateTime(2026, 12, 1),
    ),
    WellnessArticle(
      id: 'art-relationships-1',
      title: 'Setting kind boundaries with roommates and friends',
      category: 'Relationships',
      summary: 'How to communicate your study and rest needs clearly without guilt.',
      content:
          'Healthy campus relationships rely on clear expectations. Use "I" statements—like '
          '"I need quiet time after 10 PM to rest for my morning class"—to share what helps you show up as your best self.',
      readTime: '4 min read',
      updatedAt: DateTime(2026, 12, 2),
    ),
    WellnessArticle(
      id: 'art-anxiety-1',
      title: 'Grounding when worry spirals',
      category: 'Anxiety',
      summary: 'Use the 5-4-3-2-1 sensory check and paced breathing to return to the present.',
      content:
          'Anxiety pulls attention into "what-if" scenarios. Anchor yourself by naming 5 things you can see, '
          '4 things you can feel, 3 things you can hear, 2 things you can smell, and 1 slow exhale.',
      readTime: '3 min read',
      updatedAt: DateTime(2026, 12, 3),
    ),
    WellnessArticle(
      id: 'art-selfcare-1',
      title: 'A realistic 10-minute self-care routine',
      category: 'Self-care',
      summary: 'Low-effort habits for sleep, hydration, and gentle movement between classes.',
      content:
          'Self-care does not require an open afternoon. Drink a glass of water, step outside for natural light, '
          'and check in with your energy level before deciding what you need next.',
      readTime: '2 min read',
      updatedAt: DateTime(2026, 12, 4),
    ),
  ];

  Future<List<WellnessArticle>> loadArticles() async {
    final db = _db;
    if (db != null) {
      final snapshot = await db.collection('wellness_articles').get();
      final remote = snapshot.docs
          .map((d) => WellnessArticle.fromJson({...d.data(), 'id': d.id}))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      await _saveLocal(remote);
      return remote;
    }

    final local = await _loadLocal();
    if (local.isNotEmpty) return local;
    await _saveLocal(defaultArticles);
    return List<WellnessArticle>.from(defaultArticles);
  }

  Future<WellnessArticle> saveArticle(WellnessArticle article) async {
    final saved = article.id.isEmpty
        ? article.copyWith(id: 'art-${DateTime.now().microsecondsSinceEpoch}')
        : article;

    final db = _db;
    if (db != null) {
      await db.collection('wellness_articles').doc(saved.id).set(saved.toJson(), SetOptions(merge: true));
    }

    final current = await loadArticles();
    final idx = current.indexWhere((a) => a.id == saved.id);
    if (idx >= 0) {
      current[idx] = saved;
    } else {
      current.insert(0, saved);
    }
    await _saveLocal(current);
    return saved;
  }

  Future<void> deleteArticle(String id) async {
    final db = _db;
    if (db != null) {
      await db.collection('wellness_articles').doc(id).delete();
    }
    final current = await loadArticles();
    current.removeWhere((a) => a.id == id);
    await _saveLocal(current);
  }

  Future<List<WellnessArticle>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(WellnessArticle.fromJson)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> _saveLocal(List<WellnessArticle> articles) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(articles.map((a) => a.toJson()).toList()),
    );
  }
}
