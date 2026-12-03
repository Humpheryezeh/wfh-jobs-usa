import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/job_listing.dart';

class JobApiService {
  static const String _baseUrl = 'https://himalayas.app/jobs/api';
  static const String _savedJobsKey = 'saved_wfh_jobs_v1';

  Future<List<JobListing>> fetchJobs({
    String query = '',
    String category = 'All',
    int offset = 0,
  }) async {
    final queryParams = <String, String>{
      'limit': '25',
      'offset': offset.toString(),
      'country': 'US',
    };

    if (query.trim().isNotEmpty) {
      queryParams['q'] = query.trim();
    }

    if (category == 'Entry-Level') {
      queryParams['seniority'] = 'Entry-level';
    } else if (category == 'Part-Time') {
      queryParams['employment_type'] = 'Part Time';
    } else if (category == 'Customer Support') {
      queryParams['q'] = query.trim().isEmpty
          ? 'customer support'
          : '${query.trim()} customer support';
    } else if (category == 'Data & Admin') {
      queryParams['q'] = query.trim().isEmpty
          ? 'data entry admin'
          : '${query.trim()} data entry admin';
    }

    final uri = Uri.parse(_baseUrl).replace(queryParameters: queryParams);
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'User-Agent': 'WFHJobsUSAApp/1.0',
      },
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Failed to load jobs (Status ${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawJobs = (decoded['jobs'] as List<dynamic>?) ?? [];

    return rawJobs
        .map((item) => JobListing.fromJson(item as Map<String, dynamic>))
        .where((job) => job.title.isNotEmpty && job.applicationLink.isNotEmpty)
        .toList();
  }

  Future<List<JobListing>> getSavedJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_savedJobsKey) ?? [];
    return rawList
        .map((str) => JobListing.fromJson(jsonDecode(str) as Map<String, dynamic>))
        .toList();
  }

  Future<Set<String>> getSavedJobIds() async {
    final jobs = await getSavedJobs();
    return jobs.map((j) => j.guid).toSet();
  }

  Future<bool> toggleSaveJob(JobListing job) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getSavedJobs();
    final existingIndex = current.indexWhere((item) => item.guid == job.guid);

    bool isNowSaved;
    if (existingIndex >= 0) {
      current.removeAt(existingIndex);
      isNowSaved = false;
    } else {
      current.insert(0, job);
      isNowSaved = true;
    }

    final encoded = current.map((j) => jsonEncode(j.toJson())).toList();
    await prefs.setStringList(_savedJobsKey, encoded);
    return isNowSaved;
  }
}
