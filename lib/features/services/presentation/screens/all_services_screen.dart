import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../categories/data/models/category_model.dart';
import '../../../categories/presentation/providers/category_provider.dart';
import '../../../reviews/presentation/providers/review_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/service_model.dart';
import '../providers/service_provider.dart';
import '../widgets/service_image.dart';
import 'service_details_screen.dart';

enum ServiceSortOption {
  newest,
  priceLowToHigh,
  priceHighToLow,
}

class AllServicesScreen extends ConsumerStatefulWidget {
  const AllServicesScreen({
    super.key,
    this.initialQuery = '',
    this.initialCategoryId,
    this.openFilterOnStart = false,
  });

  final String initialQuery;
  final String? initialCategoryId;
  final bool openFilterOnStart;

  @override
  ConsumerState<AllServicesScreen> createState() => _AllServicesScreenState();
}

class _AllServicesScreenState extends ConsumerState<AllServicesScreen> {
  late final TextEditingController _searchController;
  String _query = '';
  String? _selectedCategoryId;
  String? _selectedPriceType;
  ServiceSortOption _sortOption = ServiceSortOption.newest;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    _searchController = TextEditingController(text: _query);
    _selectedCategoryId = widget.initialCategoryId;

    if (widget.openFilterOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showFilterSheet();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _selectedCategoryId != null ||
      _selectedPriceType != null ||
      _sortOption != ServiceSortOption.newest;

  void _resetFilters() {
    setState(() {
      _selectedCategoryId = null;
      _selectedPriceType = null;
      _sortOption = ServiceSortOption.newest;
    });
  }

  List<ServiceModel> _filterAndSort(
    List<ServiceModel> services,
    Map<String, String> categoryNames,
  ) {
    final lowerQuery = _query.trim().toLowerCase();

    final filtered = services.where((service) {
      if (_selectedCategoryId != null &&
          service.categoryId != _selectedCategoryId) {
        return false;
      }

      if (_selectedPriceType != null &&
          service.priceType != _selectedPriceType) {
        return false;
      }

      if (lowerQuery.isNotEmpty) {
        final titleMatch = service.title.toLowerCase().contains(lowerQuery);
        final descMatch =
            (service.description ?? '').toLowerCase().contains(lowerQuery);
        final catMatch = (categoryNames[service.categoryId] ?? '')
            .toLowerCase()
            .contains(lowerQuery);
        if (!titleMatch && !descMatch && !catMatch) {
          return false;
        }
      }

      return true;
    }).toList();

    switch (_sortOption) {
      case ServiceSortOption.priceLowToHigh:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case ServiceSortOption.priceHighToLow:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case ServiceSortOption.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return filtered;
  }

  Future<void> _showFilterSheet() async {
    var tempPriceType = _selectedPriceType;
    var tempSort = _sortOption;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filter & Sort',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              tempPriceType = null;
                              tempSort = ServiceSortOption.newest;
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Pricing Type',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: tempPriceType == null,
                          onSelected: (_) {
                            setSheetState(() => tempPriceType = null);
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Fixed Price'),
                          selected: tempPriceType == 'fixed',
                          onSelected: (_) {
                            setSheetState(() => tempPriceType = 'fixed');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Hourly'),
                          selected: tempPriceType == 'hourly',
                          onSelected: (_) {
                            setSheetState(() => tempPriceType = 'hourly');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Starting From'),
                          selected: tempPriceType == 'starting_from',
                          onSelected: (_) {
                            setSheetState(
                              () => tempPriceType = 'starting_from',
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Sort By',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Newest'),
                          selected: tempSort == ServiceSortOption.newest,
                          onSelected: (_) {
                            setSheetState(
                              () => tempSort = ServiceSortOption.newest,
                            );
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Price: Low to High'),
                          selected:
                              tempSort == ServiceSortOption.priceLowToHigh,
                          onSelected: (_) {
                            setSheetState(
                              () =>
                                  tempSort = ServiceSortOption.priceLowToHigh,
                            );
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Price: High to Low'),
                          selected:
                              tempSort == ServiceSortOption.priceHighToLow,
                          onSelected: (_) {
                            setSheetState(
                              () =>
                                  tempSort = ServiceSortOption.priceHighToLow,
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedPriceType = tempPriceType;
                            _sortOption = tempSort;
                          });
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Apply Filters'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final servicesAsync = ref.watch(allActiveServicesProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    final categories = categoriesAsync.asData?.value ?? <CategoryModel>[];
    final categoryNames = <String, String>{
      for (final category in categories) category.id: category.name,
    };

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Explore Services',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: _showFilterSheet,
                icon: const Icon(Icons.tune_rounded),
                tooltip: 'Filter & Sort',
              ),
              if (_selectedPriceType != null ||
                  _sortOption != ServiceSortOption.newest)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search services or categories...',
                hintStyle: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.secondaryText,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.secondaryText,
                        ),
                      )
                    : null,
                filled: true,
                fillColor: theme.scaffoldBackgroundColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colorScheme.primary),
                ),
              ),
            ),
          ),

          // Category Filter Chips
          if (categories.isNotEmpty)
            Container(
              color: colorScheme.surface,
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _selectedCategoryId == null,
                      onSelected: (_) {
                        setState(() => _selectedCategoryId = null);
                      },
                    ),
                  ),
                  ...categories.map((category) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: _selectedCategoryId == category.id,
                        onSelected: (_) {
                          setState(() {
                            _selectedCategoryId =
                                _selectedCategoryId == category.id
                                    ? null
                                    : category.id;
                          });
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),

          Divider(height: 1, color: theme.dividerColor),

          // Results List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(allActiveServicesProvider);
                ref.invalidate(categoriesProvider);
                await ref.read(allActiveServicesProvider.future);
              },
              child: servicesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Color(0xFF059669)),
                ),
                error: (error, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 120),
                    const Icon(
                      Icons.error_outline,
                      size: 52,
                      color: Color(0xFFDC2626),
                    ),
                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        'Unable to load services',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          ref.invalidate(allActiveServicesProvider);
                        },
                        child: const Text('Try Again'),
                      ),
                    ),
                  ],
                ),
                data: (services) {
                  final results = _filterAndSort(services, categoryNames);

                  if (results.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 90),
                        const Icon(
                          Icons.search_off_rounded,
                          size: 62,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            'No matching services found',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Center(
                          child: Text(
                            'Try a different keyword or adjust your filters.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                        if (_query.isNotEmpty || _hasActiveFilters) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                                _resetFilters();
                              },
                              child: const Text('Clear Search & Filters'),
                            ),
                          ),
                        ],
                      ],
                    );
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: results.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${results.length} service${results.length == 1 ? '' : 's'} found',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (_hasActiveFilters)
                                TextButton(
                                  onPressed: _resetFilters,
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('Reset filters'),
                                ),
                            ],
                          ),
                        );
                      }

                      final service = results[index - 1];
                      return _ExploreServiceCard(
                        service: service,
                        categoryName:
                            categoryNames[service.categoryId] ?? 'Service',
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

class _ExploreServiceCard extends ConsumerWidget {
  const _ExploreServiceCard({
    required this.service,
    required this.categoryName,
  });

  final ServiceModel service;
  final String categoryName;

  String _formatPrice(double price) {
    return NumberFormat('#,##0.##').format(price);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final avgRatingAsync = ref.watch(serviceAverageRatingProvider(service.id));
    final imageUrl = service.imageUrl;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceDetailsScreen(service: service),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ServiceImage(
                  imageUrl: imageUrl,
                  width: 82,
                  height: 82,
                  placeholderIconSize: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      categoryName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    if (service.description != null &&
                        service.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        service.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        avgRatingAsync.when(
                          data: (rating) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rating > 0 ? rating.toStringAsFixed(1) : 'New',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                        const Spacer(),
                        Text(
                          '৳${_formatPrice(service.price)}'
                          '${service.priceType == 'hourly' ? '/hr' : ''}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
