import 'package:flutter/material.dart';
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

  final JobApiService _apiService = JobApiService();
  final TextEditingController _searchController = TextEditingController();

  List<JobListing> _allJobs = <JobListing>[];
  Set<String> _savedIds = <String>{};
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

  Future<void> _initLoad() async {
    final ids = await _apiService.getSavedJobIds();
    if (mounted) {
      setState(() => _savedIds = ids);
    }
    await _loadJobs();
  }

  Future<void> _loadJobs({String? query}) async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final jobs = await _apiService.fetchJobs(query: query);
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
    final updated = await _apiService.getSavedJobIds();
    if (!mounted) return;
    setState(() => _savedIds = updated);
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
    final visible = _visibleJobs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entry Remote Jobs USA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined),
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
              final refreshed = await _apiService.getSavedJobIds();
              if (mounted) {
                setState(() => _savedIds = refreshed);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _loadJobs(query: value),
              decoration: InputDecoration(
                hintText:
                    'Search remote roles (e.g. support, data, assistant)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _loadJobs();
                        },
                      ),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Entry-Friendly'),
                  selected: _entryOnly,
                  onSelected: (val) => setState(() => _entryOnly = val),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pay Listed'),
                  selected: _payDisclosedOnly,
                  onSelected: (val) => setState(() => _payDisclosedOnly = val),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'US Focus',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
            child: Row(
              children: _quickCategories.map((category) {
                final selected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = category),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _errorText != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_errorText!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: () =>
                                    _loadJobs(query: _searchController.text),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : visible.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'No matching US remote jobs found.',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  if (_hasActiveFilters) ...[
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: _resetFilters,
                                      child: const Text('Reset Filters'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () =>
                                _loadJobs(query: _searchController.text),
                            child: ListView.builder(
                              padding: const EdgeInsets.only(top: 4, bottom: 16),
                              itemCount: visible.length,
                              itemBuilder: (context, index) {
                                final job = visible[index];
                                final isSaved = _savedIds.contains(job.guid);
                                return JobCard(
                                  job: job,
                                  isSaved: isSaved,
                                  onToggleSave: () => _toggleSave(job),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) => JobDetailScreen(
                                          job: job,
                                          isSaved: isSaved,
                                          onToggleSave: () => _toggleSave(job),
                                        ),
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
