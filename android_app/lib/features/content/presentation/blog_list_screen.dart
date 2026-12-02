import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/content_repository.dart';

class BlogFilterState {
  final String search;
  final String? category;
  final String? tag;
  final String sort;

  const BlogFilterState({
    this.search = '',
    this.category,
    this.tag,
    this.sort = 'newest',
  });

  BlogFilterState copyWith({
    String? search,
    String? category,
    String? tag,
    String? sort,
    bool clearCategory = false,
    bool clearTag = false,
  }) {
    return BlogFilterState(
      search: search ?? this.search,
      category: clearCategory ? null : (category ?? this.category),
      tag: clearTag ? null : (tag ?? this.tag),
      sort: sort ?? this.sort,
    );
  }
}

final blogFilterProvider = StateProvider<BlogFilterState>((ref) {
  return const BlogFilterState();
});

final blogCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.read(contentRepositoryProvider).getBlogCategories();
});

final blogTagsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.read(contentRepositoryProvider).getBlogTags();
});

final blogPostsProvider = FutureProvider<List<dynamic>>((ref) async {
  final filter = ref.watch(blogFilterProvider);
  return ref.read(contentRepositoryProvider).getBlogPosts(
        category: filter.category,
        tag: filter.tag,
        search: filter.search,
        sort: filter.sort,
      );
});

class BlogListScreen extends ConsumerStatefulWidget {
  const BlogListScreen({super.key});

  @override
  ConsumerState<BlogListScreen> createState() => _BlogListScreenState();
}

class _BlogListScreenState extends ConsumerState<BlogListScreen> {
  final _searchController = TextEditingController();

  static const Map<String, String> _sortOptions = {
    'newest': 'Newest First',
    'popular': 'Most Popular',
    'oldest': 'Oldest First',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(blogFilterProvider);
    final categoriesAsync = ref.watch(blogCategoriesProvider);
    final tagsAsync = ref.watch(blogTagsProvider);
    final blogsAsync = ref.watch(blogPostsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text('Patient Health Guides & Blog'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) {
                    ref.read(blogFilterProvider.notifier).update((s) => s.copyWith(search: v.trim()));
                  },
                  decoration: InputDecoration(
                    hintText: 'Search articles, exercises, recovery tips...',
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.primary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(LucideIcons.x, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(blogFilterProvider.notifier).update((s) => s.copyWith(search: ''));
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Category Dropdown + Sort Dropdown Row
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: categoriesAsync.when(
                        data: (categories) {
                          final validCat = categories.any((c) => c['slug']?.toString() == filter.category)
                              ? filter.category
                              : null;
                          return Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: validCat,
                                isExpanded: true,
                                icon: const Icon(LucideIcons.chevronDown, size: 15, color: Color(0xFF64748B)),
                                hint: const Text('All Categories', style: TextStyle(fontSize: 12.5)),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('All Categories', style: TextStyle(fontSize: 12.5)),
                                  ),
                                  ...categories.map(
                                    (c) => DropdownMenuItem<String?>(
                                      value: c['slug']?.toString(),
                                      child: Text(
                                        c['name']?.toString() ?? 'Category',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  ref.read(blogFilterProvider.notifier).update(
                                        (s) => s.copyWith(category: val, clearCategory: val == null),
                                      );
                                },
                              ),
                            ),
                          );
                        },
                        loading: () => const SizedBox(height: 40),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sortOptions.containsKey(filter.sort) ? filter.sort : 'newest',
                            isExpanded: true,
                            icon: const Icon(LucideIcons.chevronDown, size: 15, color: Color(0xFF64748B)),
                            items: _sortOptions.entries
                                .map(
                                  (e) => DropdownMenuItem<String>(
                                    value: e.key,
                                    child: Text(
                                      e.value,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                ref.read(blogFilterProvider.notifier).update((s) => s.copyWith(sort: val));
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Tag Filter Chips
                tagsAsync.when(
                  data: (tags) {
                    if (tags.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: tags.length + 1,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            if (idx == 0) {
                              final selected = filter.tag == null;
                              return ChoiceChip(
                                label: const Text('All Topics', style: TextStyle(fontSize: 11.5)),
                                selected: selected,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppColors.headingText,
                                  fontWeight: FontWeight.w600,
                                ),
                                showCheckmark: false,
                                onSelected: (_) {
                                  ref.read(blogFilterProvider.notifier).update((s) => s.copyWith(clearTag: true));
                                },
                              );
                            }
                            final tag = tags[idx - 1];
                            final slug = tag['slug']?.toString() ?? '';
                            final name = tag['name']?.toString() ?? slug;
                            final selected = filter.tag == slug;
                            return ChoiceChip(
                              label: Text('#$name', style: const TextStyle(fontSize: 11.5)),
                              selected: selected,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : AppColors.headingText,
                                fontWeight: FontWeight.w600,
                              ),
                              showCheckmark: false,
                              onSelected: (_) {
                                ref.read(blogFilterProvider.notifier).update(
                                      (s) => selected ? s.copyWith(clearTag: true) : s.copyWith(tag: slug),
                                    );
                              },
                            );
                          },
                        ),
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                ref.invalidate(blogCategoriesProvider);
                ref.invalidate(blogTagsProvider);
                return ref.refresh(blogPostsProvider.future).then((_) {});
              },
              child: blogsAsync.when(
                data: (posts) {
                  if (posts.isEmpty) {
                    return ListView(
                      children: [
                        const SizedBox(height: 80),
                        const Icon(LucideIcons.bookOpen, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Center(
                          child: Text('No articles match your filters.', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 6),
                        const Center(
                          child: Text(
                            'Try clearing filters or searching another clinical topic.',
                            style: TextStyle(color: AppColors.bodyText, fontSize: 13),
                          ),
                        ),
                        if (filter.category != null || filter.tag != null || filter.search.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                ref.read(blogFilterProvider.notifier).state = const BlogFilterState();
                              },
                              child: const Text('Reset Filters'),
                            ),
                          ),
                        ],
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: posts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final post = posts[index] as Map<String, dynamic>;
                      final slug = post['slug']?.toString() ?? post['id']?.toString() ?? 'article-$index';
                      final coverUrl = ApiConstants.resolveMediaUrl(
                        post['coverImage']?.toString() ?? post['featuredImage']?.toString(),
                      );
                      final summary = post['summary']?.toString() ?? post['excerpt']?.toString();

                      return Card(
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFF1F5F9), width: 1.5),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => context.push('/blog/$slug', extra: post),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: coverUrl != null
                                      ? CachedNetworkImage(
                                          imageUrl: coverUrl,
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, _, _) => _fallbackThumb(),
                                        )
                                      : _fallbackThumb(),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        post['title']?.toString() ?? 'Health Guide',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                      ),
                                      if (summary != null && summary.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          summary,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: AppColors.bodyText, fontSize: 12.5),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(LucideIcons.chevronRight, size: 18, color: Color(0xFF94A3B8)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (e, _) => Center(child: Text('Error loading articles: $e')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackThumb() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: const Color(0xFFEBF8FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(LucideIcons.bookOpen, size: 22, color: AppColors.primary),
    );
  }
}
