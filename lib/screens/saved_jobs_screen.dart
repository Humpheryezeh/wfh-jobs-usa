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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _loading = true);
    final jobs = await widget.apiService.getSavedJobs();
    if (!mounted) return;
    setState(() {
      _savedJobs = jobs;
      _loading = false;
    });
  }

  Future<void> _handleToggle(JobListing job) async {
    await widget.onToggleSave(job);
    await _loadSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Jobs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _savedJobs.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No saved jobs yet. Tap the bookmark icon on any role to save it here.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadSaved,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _savedJobs.length,
                    itemBuilder: (context, index) {
                      final job = _savedJobs[index];
                      final isSaved = widget.savedIds.contains(job.guid);
                      return JobCard(
                        job: job,
                        isSaved: isSaved,
                        onToggleSave: () => _handleToggle(job),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => JobDetailScreen(
                                job: job,
                                isSaved: isSaved,
                                onToggleSave: () => _handleToggle(job),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
    );
  }
}
