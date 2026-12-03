import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/job_listing.dart';

class JobApiService {
  static const Duration _timeout = Duration(seconds: 12);
  static const String _savedIdsKey = 'saved_job_ids';
  static const String _savedJobsKey = 'saved_jobs_cache';
  static const String _appliedIdsKey = 'applied_job_ids';

  Future<List<JobListing>> fetchJobs({String? query}) async {
    return fetchUsRemoteJobs(query: query);
  }

  Future<List<JobListing>> fetchUsRemoteJobs({String? query}) async {
    final trimmedQuery = query?.trim() ?? '';

    final himalayasParams = <String, String>{
      'country': 'US',
      'sort': 'recent',
      'limit': '20',
    };
    if (trimmedQuery.isNotEmpty) {
      himalayasParams['q'] = trimmedQuery;
    }
    final himalayasUri =
        Uri.https('himalayas.app', '/jobs/api/search', himalayasParams);

    final jobicyParams = <String, String>{
      'geo': 'usa',
      'count': '50',
    };
    if (trimmedQuery.isNotEmpty) {
      jobicyParams['tag'] = trimmedQuery;
    }
    final jobicyUri =
        Uri.https('jobicy.com', '/api/v2/remote-jobs', jobicyParams);

    final results = await Future.wait([
      _fetchHimalayas(himalayasUri),
      _fetchJobicy(jobicyUri),
    ]);

    final combined = <JobListing>[...results[0], ...results[1]];

    final seen = <String>{};
    final deduped = <JobListing>[];
    for (final job in combined) {
      final key =
          '${job.title.toLowerCase().trim()}|${job.companyName.toLowerCase().trim()}';
      if (seen.add(key)) {
        deduped.add(job);
      }
    }

    deduped.sort((a, b) {
      final aTime = a.pubDate?.millisecondsSinceEpoch ?? 0;
      final bTime = b.pubDate?.millisecondsSinceEpoch ?? 0;
      return bTime.compareTo(aTime);
    });

    return deduped;
  }

  Future<List<JobListing>> _fetchHimalayas(Uri uri) async {
    try {
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return <JobListing>[];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return <JobListing>[];
      final rawList = decoded['jobs'];
      if (rawList is! List) return <JobListing>[];

      final parsed = <JobListing>[];
      for (final entry in rawList) {
        if (entry is Map) {
          final map = Map<String, dynamic>.from(entry);
          map['sourceName'] = 'Himalayas';
          final job = JobListing.fromJson(map);
          if (job.applicationLink.isNotEmpty) {
            parsed.add(job);
          }
        }
      }
      return parsed;
    } catch (_) {
      return <JobListing>[];
    }
  }

  Future<List<JobListing>> _fetchJobicy(Uri uri) async {
    try {
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return <JobListing>[];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return <JobListing>[];
      final rawList = decoded['jobs'];
      if (rawList is! List) return <JobListing>[];

      final parsed = <JobListing>[];
      for (final entry in rawList) {
        if (entry is Map) {
          final map = Map<String, dynamic>.from(entry);
          map['sourceName'] = 'Jobicy';
          final job = JobListing.fromJson(map);
          if (job.applicationLink.isNotEmpty) {
            parsed.add(job);
          }
        }
      }
      return parsed;
    } catch (_) {
      return <JobListing>[];
    }
  }

  Future<Set<String>> getSavedJobIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_savedIdsKey) ?? const <String>[];
    return ids.toSet();
  }

  Future<List<JobListing>> getSavedJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedJobsKey);
    if (raw == null || raw.isEmpty) return <JobListing>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <JobListing>[];
      final jobs = <JobListing>[];
      for (final item in decoded) {
        if (item is Map) {
          jobs.add(JobListing.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return jobs;
    } catch (_) {
      return <JobListing>[];
    }
  }

  Future<void> toggleSaveJob(JobListing job) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? const <String>[]).toList();
    final savedJobs = await getSavedJobs();

    final exists = ids.contains(job.guid);
    if (exists) {
      ids.removeWhere((id) => id == job.guid);
      savedJobs.removeWhere((item) => item.guid == job.guid);
    } else {
      if (job.guid.isNotEmpty && !ids.contains(job.guid)) {
        ids.add(job.guid);
      }
      savedJobs.removeWhere((item) => item.guid == job.guid);
      savedJobs.insert(0, job);
    }

    await prefs.setStringList(_savedIdsKey, ids);
    await prefs.setString(
      _savedJobsKey,
      jsonEncode(savedJobs.map((e) => e.toJson()).toList()),
    );
  }

  Future<Set<String>> getAppliedJobIds() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_appliedIdsKey) ?? const <String>[];
    return ids.toSet();
  }

  Future<void> toggleAppliedJob(String jobId) async {
    if (jobId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final ids =
        (prefs.getStringList(_appliedIdsKey) ?? const <String>[]).toList();
    if (ids.contains(jobId)) {
      ids.removeWhere((id) => id == jobId);
    } else {
      ids.add(jobId);
    }
    await prefs.setStringList(_appliedIdsKey, ids);
  }
}
