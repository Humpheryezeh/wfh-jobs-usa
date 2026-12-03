import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/job_listing.dart';

class JobApiService {
  static const Duration _timeout = Duration(seconds: 12);

  Future<List<JobListing>> fetchUsRemoteJobs({String? query}) async {
    final trimmedQuery = query?.trim() ?? '';

    final himalayasUri = Uri.https('himalayas.app', '/jobs/api/search', {
      'country': 'US',
      'sort': 'recent',
      'limit': '20',
      if (trimmedQuery.isNotEmpty) 'q': trimmedQuery,
    });

    final jobicyUri = Uri.https('jobicy.com', '/api/v2/remote-jobs', {
      'geo': 'usa',
      'count': '50',
      if (trimmedQuery.isNotEmpty) 'tag': trimmedQuery,
    });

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
      if (response.statusCode != 200) return [];
      final decoded = jsonDecode(response.body);
      final rawList =
          decoded is Map<String, dynamic> ? decoded['jobs'] : null;
      if (rawList is! List) return [];
      return rawList
          .whereType>()
          .map((item) =>
              JobListing.fromJson({...item, 'sourceName': 'Himalayas'}))
          .where((job) => job.applicationLink.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchJobicy(Uri uri) async {
    try {
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return [];
      final decoded = jsonDecode(response.body);
      final rawList =
          decoded is Map<String, dynamic> ? decoded['jobs'] : null;
      if (rawList is! List) return [];
      return rawList
          .whereType>()
          .map((item) => JobListing.fromJson({...item, 'sourceName': 'Jobicy'}))
          .where((job) => job.applicationLink.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
