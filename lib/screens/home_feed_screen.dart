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
  final JobApiService _apiService = JobApiService();
  final TextEditingController _searchController = TextEditingController();

  List<JobListing> _allJobs = <JobListing>[];
  Set<String> _savedIds = <String>{};
  bool _loading = true;
  bool _entryOnly = false;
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

  List<JobListing> get _visibleJobs {
    if (!_entryOnly) return _allJobs;
    return _allJobs.where((j) => j.isEntryFriendly).toList();
  }

  @override
  Widget build(BuildContext context) {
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
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _loadJobs();
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Entry-Friendly Only'),
                  selected: _entryOnly,
                  onSelected: (val) => setState(() => _entryOnly = val),
                ),
                const SizedBox(width: 8),
                const Chip(label: Text('United States')),
              ],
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
                        ? const Center(
                            child: Text('No matching US remote jobs found.'),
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
