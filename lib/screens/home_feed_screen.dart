import 'package:flutter/material.dart';
import '../models/job_listing.dart';
import '../services/ad_service.dart';
import '../services/job_api_service.dart';
import '../widgets/job_card.dart';
import 'job_detail_screen.dart';

class HomeFeedScreen extends StatefulWidget {
  final Set<String> savedIds;
  final Future<void> Function(JobListing job) onToggleSave;

  const HomeFeedScreen({
    super.key,
    required this.savedIds,
    required this.onToggleSave,
  });

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final JobApiService _apiService = JobApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<String> _categories = [
    'All',
    'Entry-Level',
    'Customer Support',
    'Data & Admin',
    'Part-Time',
  ];

  String _selectedCategory = 'All';
  List<JobListing> _jobs = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadJobs(reset: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250 &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore) {
      _loadJobs(reset: false);
    }
  }

  Future<void> _loadJobs({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _hasMore = true;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final offset = reset ? 0 : _jobs.length;
      final fetched = await _apiService.fetchJobs(
        query: _searchController.text,
        category: _selectedCategory,
        offset: offset,
      );

      if (!mounted) return;
      setState(() {
        if (reset) {
          _jobs = fetched;
        } else {
          _jobs.addAll(fetched);
        }
        _hasMore = fetched.length >= 25;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load jobs right now. Pull down to retry.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _openJob(JobListing job) {
    AdService.instance.onJobOpened(
      onProceed: () {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => JobDetailScreen(
              job: job,
              isSaved: widget.savedIds.contains(job.guid),
              onToggleSave: () => widget.onToggleSave(job),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _loadJobs(reset: true),
            decoration: InputDecoration(
              hintText: 'Search remote jobs (e.g. chat, data, support)...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                        _loadJobs(reset: true);
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = category == _selectedCategory;
              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                onSelected: (_) {
                  if (_selectedCategory == category) return;
                  setState(() => _selectedCategory = category);
                  _loadJobs(reset: true);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _buildFeedBody(),
        ),
      ],
    );
  }

  Widget _buildFeedBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _jobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => _loadJobs(reset: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_jobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'No matching remote jobs found.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _selectedCategory = 'All');
                  _loadJobs(reset: true);
                },
                child: const Text('Reset Filters'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadJobs(reset: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        itemCount: _jobs.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _jobs.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final job = _jobs[index];
          return JobCard(
            job: job,
            isSaved: widget.savedIds.contains(job.guid),
            onTap: () => _openJob(job),
            onToggleSave: () => widget.onToggleSave(job),
          );
        },
      ),
    );
  }
}
