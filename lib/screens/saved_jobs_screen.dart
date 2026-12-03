import 'package:flutter/material.dart';
import '../models/job_listing.dart';
import '../services/job_api_service.dart';
import '../widgets/job_card.dart';
import 'job_detail_screen.dart';

class SavedJobsScreen extends StatefulWidget {
  final VoidCallback onSavedChanged;

  const SavedJobsScreen({
    super.key,
    required this.onSavedChanged,
  });

  @override
  State<SavedJobsScreen> createState() => _SavedJobsScreenState();
}

class _SavedJobsScreenState extends State<SavedJobsScreen> {
  final JobApiService _apiService = JobApiService();
  List<JobListing> _savedJobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedJobs();
  }

  Future<void> _loadSavedJobs() async {
    final jobs = await _apiService.getSavedJobs();
    if (!mounted) return;
    setState(() {
      _savedJobs = jobs;
      _isLoading = false;
    });
  }

  Future<void> _toggleSave(JobListing job) async {
    await _apiService.toggleSaveJob(job);
    widget.onSavedChanged();
    await _loadSavedJobs();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_savedJobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_border, size: 52, color: Colors.grey.shade500),
              const SizedBox(height: 12),
              const Text(
                'No Saved Jobs Yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap the bookmark icon on any listing to save it here for quick access.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      itemCount: _savedJobs.length,
      itemBuilder: (context, index) {
        final job = _savedJobs[index];
        return JobCard(
          job: job,
          isSaved: true,
          onToggleSave: () => _toggleSave(job),
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => JobDetailScreen(
                  job: job,
                  isSaved: true,
                  onToggleSave: () => _toggleSave(job),
                ),
              ),
            );
            await _loadSavedJobs();
          },
        );
      },
    );
  }
}
