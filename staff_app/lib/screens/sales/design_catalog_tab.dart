import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../services/api_service.dart';
import '../../widgets/ui_kit.dart';

class DesignCatalogTab extends StatefulWidget {
  final ValueChanged<Map<String, dynamic>>? onCustomizeInAiMix;
  const DesignCatalogTab({super.key, this.onCustomizeInAiMix});

  @override
  State<DesignCatalogTab> createState() => _DesignCatalogTabState();
}

class _DesignCatalogTabState extends State<DesignCatalogTab> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  List<String> _categories = List<String>.from(AppConstants.woodworkCategories);
  List<dynamic> _designs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final catalogFuture = ApiService.instance.get('/catalog');
      final categoriesFuture = ApiService.instance
          .get('/categories')
          .catchError((_) => <String, dynamic>{});

      final results = await Future.wait([catalogFuture, categoriesFuture]);
      if (!mounted) return;

      final designs = (results[0]['designs'] as List?) ?? [];
      final rawCats = (results[1]['categories'] as List?) ?? [];
      final dynamicCats = rawCats
          .map((c) => (c is Map ? (c['name'] ?? '') : c).toString().trim())
          .where((name) => name.isNotEmpty)
          .toList();

      List<String> mergedCats;
      if (dynamicCats.isNotEmpty) {
        mergedCats = dynamicCats;
      } else {
        mergedCats = List<String>.from(AppConstants.woodworkCategories);
        for (final raw in designs) {
          final cat = ((raw as Map)['category'] ?? '').toString().trim();
          if (cat.isNotEmpty && !mergedCats.any((e) => e.toLowerCase() == cat.toLowerCase())) {
            mergedCats.add(cat);
          }
        }
      }

      setState(() {
        _designs = designs;
        _categories = mergedCats;
        if (_selectedCategory != 'All') {
          final matchedIdx = _categories.indexWhere((c) => c.toLowerCase() == _selectedCategory.toLowerCase());
          if (matchedIdx >= 0) {
            _selectedCategory = _categories[matchedIdx];
          } else {
            _selectedCategory = 'All';
          }
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> get _visibleDesigns {
    final q = _searchCtrl.text.trim().toLowerCase();
    final selCat = _selectedCategory.trim().toLowerCase();
    return _designs.where((raw) {
      final d = raw as Map;
      if (_selectedCategory != 'All') {
        final cat = (d['category'] ?? '').toString().trim().toLowerCase();
        if (cat != selCat) return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${d['title'] ?? ''} ${d['carving_style'] ?? ''} ${d['tags'] ?? ''} ${d['wood_species'] ?? ''} ${d['category'] ?? ''}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  String _formatDisplayTitle(String raw) {
    final trimmed = raw.trim();
    final stripped = trimmed
        .replaceFirst(RegExp(r"^suresh\s+timber'?s?\s*[-:|•]?\s*", caseSensitive: false), '')
        .trim();
    return stripped.isNotEmpty ? stripped : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search style, wood, tags...',
                      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textMuted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.info, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: IconButton(
                    tooltip: 'Refresh Catalog',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFF475569)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: ['All', ..._categories].map((c) {
                final selected = _selectedCategory == c;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _selectedCategory = c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.textDark : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: selected ? AppTheme.textDark : AppTheme.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        c,
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final visible = _visibleDesigns;
                        if (visible.isEmpty) {
                          return ListView(
                            children: const [
                              SizedBox(height: 80),
                              Center(
                                child: Text(
                                  'No designs found in this category.',
                                  style: TextStyle(color: Colors.black54, fontSize: 14),
                                ),
                              ),
                            ],
                          );
                        }
                        final cols = constraints.maxWidth > 900 ? 4 : (constraints.maxWidth > 600 ? 3 : 2);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisExtent: 332,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: visible.length,
                          itemBuilder: (_, i) {
                            final d = Map<String, dynamic>.from(visible[i] as Map);
                            final isTrending = d['is_trending'] == 1;
                            final imgUrl = ApiService.instance.mediaUrl(d['image_url']?.toString());
                            final carving = (d['carving_style'] ?? '').toString().trim();
                            final rawTitle = '${d['title'] ?? ''}';
                            final cleanTitle = _formatDisplayTitle(rawTitle);

                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppTheme.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Clean unobstructed door image (TRENDING badge moved below image)
                                  Expanded(
                                    child: MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: () => UiKit.showFullImagePopup(
                                          context,
                                          imageUrl: imgUrl,
                                          title: cleanTitle,
                                          subtitle: '${d['wood_species'] ?? ''} • ${d['category'] ?? ''}',
                                          badge: isTrending ? 'TRENDING' : null,
                                        ),
                                        child: Container(
                                          width: double.infinity,
                                          color: Colors.white,
                                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                                          child: Image.network(
                                            imgUrl,
                                            fit: BoxFit.contain,
                                            filterQuality: FilterQuality.medium,
                                            errorBuilder: (_, __, ___) => Container(
                                              color: const Color(0xFFF8FAFC),
                                              child: const Icon(
                                                Icons.door_front_door_rounded,
                                                size: 46,
                                                color: AppTheme.woodPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isTrending) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF9C3),
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: const Color(0xFFFDE047)),
                                            ),
                                            child: const Text(
                                              'TRENDING',
                                              style: TextStyle(
                                                fontSize: 9.2,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.3,
                                                color: Color(0xFF854D0E),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                        ],
                                        Text(
                                          cleanTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.2,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${d['wood_species'] ?? ''} • ${d['category'] ?? ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                        ),
                                        if (carving.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            carving,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.8,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.woodPrimary,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.textDark,
                                              backgroundColor: const Color(0xFFF8FAFC),
                                              side: const BorderSide(color: AppTheme.border),
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                              minimumSize: const Size(0, 32),
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                            ),
                                            onPressed: widget.onCustomizeInAiMix != null
                                                ? () => widget.onCustomizeInAiMix!(d)
                                                : null,
                                            child: const Text(
                                              'Customize in AI Mix',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
