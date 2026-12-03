import 'package:flutter/material.dart';
import '../main.dart';
import '../models/job_listing.dart';
import '../services/job_api_service.dart';
import '../widgets/job_card.dart';
import 'job_detail_screen.dart';
import 'saved_jobs_screen.dart';

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  static const List<String> _quickCategories = [
    'All',
    'Support',
    'Data & Admin',
    'Content',
    'Sales / SDR',
  ];

  static const Set<String> _redundantSearchWords = {
    'us',
    'usa',
    'united',
    'states',
    'remote',
    'remotely',
    'work',
    'from',
    'home',
    'job',
    'jobs',
  };

  final JobApiService _apiService = JobApiService();
  final TextEditingController _searchController = TextEditingController();

  List<JobListing> _allJobs = <JobListing>[];
  Set<String> _savedIds = <String>{};
  Set<String> _appliedIds = <String>{};
  bool _loading = true;
  bool _entryOnly = false;
  bool _payDisclosedOnly = false;
  String _selectedCategory = 'All';
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _cleanSearchQuery(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final tokens = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s-]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && !_redundantSearchWords.contains(word))
        .toList();
    return tokens.join(' ').trim();
  }

  Future<void> _initLoad() async {
    final results = await Future.wait([
      _apiService.getSavedJobIds(),
      _apiService.getAppliedJobIds(),
    ]);
    if (mounted) {
      setState(() {
        _savedIds = results[0];
        _appliedIds = results[1];
      });
    }
    await _loadJobs();
  }

  Future<void> _refreshLocalStatuses() async {
    final results = await Future.wait([
      _apiService.getSavedJobIds(),
      _apiService.getAppliedJobIds(),
    ]);
    if (mounted) {
      setState(() {
        _savedIds = results[0];
        _appliedIds = results[1];
      });
    }
  }

  Future<void> _loadJobs({String? query}) async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    final cleaned = _cleanSearchQuery(query);
    try {
      final jobs = await _apiService.fetchJobs(
        query: cleaned.isEmpty ? null : cleaned,
      );
      if (!mounted) return;
      setState(() {
        _allJobs = jobs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Could not load US remote jobs right now. Pull to retry.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleSave(JobListing job) async {
    await _apiService.toggleSaveJob(job);
    await _refreshLocalStatuses();
  }

  bool _matchesCategory(JobListing job) {
    if (_selectedCategory == 'All') return true;
    final haystack =
        '${job.title.toLowerCase()} ${job.categories.join(' ').toLowerCase()}';

    switch (_selectedCategory) {
      case 'Support':
        return haystack.contains('support') ||
            haystack.contains('customer') ||
            haystack.contains('help desk') ||
            haystack.contains('success');
      case 'Data & Admin':
        return haystack.contains('data') ||
            haystack.contains('admin') ||
            haystack.contains('assistant') ||
            haystack.contains('operations') ||
            haystack.contains('entry');
      case 'Content':
        return haystack.contains('content') ||
            haystack.contains('writer') ||
            haystack.contains('writing') ||
            haystack.contains('copy') ||
            haystack.contains('social') ||
            haystack.contains('marketing');
      case 'Sales / SDR':
        return haystack.contains('sales') ||
            haystack.contains('sdr') ||
            haystack.contains('bdr') ||
            haystack.contains('account') ||
            haystack.contains('outreach');
      default:
        return true;
    }
  }

  List<JobListing> get _visibleJobs {
    return _allJobs.where((job) {
      if (_entryOnly && !job.isEntryFriendly) return false;
      if (_payDisclosedOnly && job.minSalary == null && job.maxSalary == null) {
        return false;
      }
      if (!_matchesCategory(job)) return false;
      return true;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _entryOnly || _payDisclosedOnly || _selectedCategory != 'All';

  void _resetFilters() {
    setState(() {
      _entryOnly = false;
      _payDisclosedOnly = false;
      _selectedCategory = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visible = _visibleJobs;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _loadJobs(query: _searchController.text),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              titleSpacing: 16,
              title: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.work_outline_rounded,
                      size: 17,
                      color: scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Flexible(
                              child: Text(
                                'EntryPath Remote Jobs',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                'US',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Curated US Entry-Level Remote Roles',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    size: 21,
                  ),
                  tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                  onPressed: () => ThemeController.toggle(context),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: IconButton(
                    icon: Badge(
                      isLabelVisible: _savedIds.isNotEmpty,
                      label: Text('${_savedIds.length}'),
                      child: const Icon(Icons.bookmarks_outlined, size: 21),
                    ),
                    tooltip: 'Saved Jobs',
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SavedJobsScreen(
                            apiService: _apiService,
                            savedIds: _savedIds,
                            onToggleSave: _toggleSave,
                          ),
                        ),
                      );
                      await _refreshLocalStatuses();
                    },
                  ),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => _loadJobs(query: value),
                  decoration: InputDecoration(
                    hintText: 'Search role or skill (support, data, admin)...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 19),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              _loadJobs();
                            },
                          ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('Entry-Friendly'),
                      selected: _entryOnly,
                      visualDensity: VisualDensity.compact,
                      onSelected: (val) => setState(() => _entryOnly = val),
                    ),
                    const SizedBox(width: 7),
                    FilterChip(
                      label: const Text('Pay Listed'),
                      selected: _payDisclosedOnly,
                      visualDensity: VisualDensity.compact,
                      onSelected: (val) =>
                          setState(() => _payDisclosedOnly = val),
                    ),
                    Container(
                      height: 20,
                      width: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 9),
                      color: scheme.outlineVariant,
                    ),
                    ..._quickCategories.map((category) {
                      final selected = _selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: selected,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = category),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            if (!_loading && _errorText == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${visible.length} ${visible.length == 1 ? 'role' : 'roles'} available',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (_hasActiveFilters)
                        GestureDetector(
                          onTap: _resetFilters,
                          child: Text(
                            'Reset filters',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (_loading)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const _SkeletonJobCard(),
                  childCount: 6,
                ),
              )
            else if (_errorText != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 40,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorText!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () =>
                              _loadJobs(query: _searchController.text),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 40,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No matching US remote jobs',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try clearing filters or searching a broader keyword like support or data.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (_hasActiveFilters) ...[
                          const SizedBox(height: 14),
                          OutlinedButton(
                            onPressed: _resetFilters,
                            child: const Text('Reset All Filters'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(top: 2, bottom: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final job = visible[index];
                      final isSaved = _savedIds.contains(job.guid);
                      final isApplied = _appliedIds.contains(job.guid);
                      return JobCard(
                        job: job,
                        isSaved: isSaved,
                        isApplied: isApplied,
                        onToggleSave: () => _toggleSave(job),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => JobDetailScreen(
                                job: job,
                                isSaved: isSaved,
                                onToggleSave: () => _toggleSave(job),
                              ),
                            ),
                          );
                          await _refreshLocalStatuses();
                        },
                      );
                    },
                    childCount: visible.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonJobCard extends StatelessWidget {
  const _SkeletonJobCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final barColor = scheme.surfaceContainerHighest;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 15,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 160,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 12,
                width: 110,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              Container(
                height: 12,
                width: 75,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
