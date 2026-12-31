import 'package:material_ui/material_ui.dart';

import '../models/wellness_article.dart';
import '../services/wellness_article_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key, this.articleService});

  final WellnessArticleService? articleService;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  late final WellnessArticleService _service;
  final _searchController = TextEditingController();
  List<WellnessArticle> _articles = [];
  String _selectedCategory = 'All';
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _service = widget.articleService ?? WellnessArticleService();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final articles = await _service.loadArticles();
    if (!mounted) return;
    setState(() {
      _articles = articles;
      _loading = false;
    });
  }

  List<WellnessArticle> get _filtered {
    return _articles.where((article) {
      final matchesCategory = _selectedCategory == 'All' || article.category == _selectedCategory;
      return matchesCategory && article.matchesQuery(_query);
    }).toList();
  }

  Color _tintFor(String category) {
    switch (category) {
      case 'Stress':
        return AppColors.peach;
      case 'Relationships':
        return AppColors.blush;
      case 'Anxiety':
        return AppColors.lavenderLight;
      default:
        return AppColors.mint;
    }
  }

  IconData _iconFor(String category) {
    switch (category) {
      case 'Stress':
        return Icons.local_cafe_outlined;
      case 'Relationships':
        return Icons.people_outline_rounded;
      case 'Anxiety':
        return Icons.air_rounded;
      default:
        return Icons.spa_outlined;
    }
  }

  void _openArticle(WellnessArticle article) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text('${article.category} · ${article.readTime}'),
              ),
              const SizedBox(height: 10),
              Text(article.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(
                article.summary,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 14),
              Text(article.content, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filtered = _filtered;

    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'Small practices for busy campus days.'),
            const SizedBox(height: 20),
            Text('Wellness articles', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search stress, relationships, anxiety, self-care...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in ['All', ...WellnessArticle.categories])
                  ChoiceChip(
                    label: Text(category),
                    selected: _selectedCategory == category,
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (filtered.isEmpty)
              const SectionCard(
                child: Text('No wellness articles match your search. Try another keyword or category.'),
              )
            else
              ...filtered.map(
                (article) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _openArticle(article),
                    child: ResourceTile(
                      title: article.title,
                      description: article.summary,
                      meta: '${article.category} · ${article.readTime}',
                      icon: _iconFor(article.category),
                      tint: _tintFor(article.category),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : const Color(0xFFF8F1F8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.volunteer_activism_outlined, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('When you need more help', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          'CalmCampus is not an emergency service. If you or someone else is in immediate danger, contact local emergency services or your campus emergency line right away.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
