import 'package:flutter/material.dart';
import '../models/job_listing.dart';
import '../services/job_api_service.dart';
import '../widgets/job_card.dart';
import 'job_detail_screen.dart';

class SavedJobsScreen extends StatefulWidget {
  final JobApiService apiService;
  final Set<String> savedIds;
  final Future<void> Function(JobListing job) onToggleSave;

  const SavedJobsScreen({
    super.key,
    required this.apiService,
    required this.savedIds,
    required this.onToggleSave,
  });

  @override
  State<SavedJobsScreen> createState() => _SavedJobsScreenState();
}

class _SavedJobsScreenState extends State<SavedJobsScreen> {
  List<JobListing> _savedJobs = <JobListing>[];
  Set<String> _appliedIds = <String>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      widget.apiService.getSavedJobs(),
      widget.apiService.getAppliedJobIds(),
    ]);
    if (!mounted) return;
    setState(() {
      _savedJobs = results[0] as List<JobListing>;
      _appliedIds = results[1] as Set<String>;
      _loading = false;
    });
  }

  Future<void> _handleToggleSave(JobListing job) async {
    await widget.onToggleSave(job);
    await _loadData();
  }

  Future<void> _handleToggleApplied(String jobId) async {
    await widget.apiService.toggleAppliedJob(jobId);
    final updated = await widget.apiService.getAppliedJobIds();
    if (!mounted) return;
    setState(() => _appliedIds = updated);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Jobs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _savedJobs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No saved jobs yet. Tap the bookmark icon on any role to save it here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _savedJobs.length,
                    itemBuilder: (context, index) {
                      final job = _savedJobs[index];
                      final isSaved = widget.savedIds.contains(job.guid);
                      final isApplied = _appliedIds.contains(job.guid);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          JobCard(
                            job: job,
                            isSaved: isSaved,
                            onToggleSave: () => _handleToggleSave(job),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => JobDetailScreen(
                                    job: job,
                                    isSaved: isSaved,
                                    onToggleSave: () => _handleToggleSave(job),
                                  ),
                                ),
                              );
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                FilterChip(
                                  avatar: Icon(
                                    isApplied
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isApplied ? 'Applied' : 'Mark Applied',
                                  ),
                                  selected: isApplied,
                                  onSelected: (_) =>
                                      _handleToggleApplied(job.guid),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
    );
  }
}
