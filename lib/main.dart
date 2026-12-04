import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const String kPrivacyPolicyUrl = 'https://nyscinfo.com/privacy-policy';
const String kSupportEmail = 'support@nyscinfo.com';
const String kAndroidBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    await MobileAds.instance.initialize();
  }
  runApp(const EntryPathJobApp());
}

class EntryPathJobApp extends StatefulWidget {
  const EntryPathJobApp({super.key});

  @override
  State<EntryPathJobApp> createState() => _EntryPathJobAppState();
}

class _EntryPathJobAppState extends State<EntryPathJobApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('is_dark_mode') ?? true;
    if (mounted) {
      setState(() {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      });
    }
  }

  Future<void> _toggleTheme() async {
    final nextDark = _themeMode != ThemeMode.dark;
    setState(() {
      _themeMode = nextDark ? ThemeMode.dark : ThemeMode.light;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', nextDark);
  }

  @override
  Widget build(BuildContext context) {
    const brandTeal = Color(0xFF0F4C5C);
    const brandAmber = Color(0xFFF59E0B);

    final darkScheme = ColorScheme.fromSeed(
      seedColor: brandTeal,
      brightness: Brightness.dark,
      primary: const Color(0xFF1E7E96),
      secondary: brandAmber,
      surface: const Color(0xFF0E151B),
    );

    final lightScheme = ColorScheme.fromSeed(
      seedColor: brandTeal,
      brightness: Brightness.light,
      primary: brandTeal,
      secondary: brandAmber,
      surface: const Color(0xFFF5F8FA),
    );

    return MaterialApp(
      title: 'EntryPathJob',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFF3F6F8),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: const Color(0xFF0A1015),
        cardTheme: CardThemeData(
          color: const Color(0xFF121C24),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF1E2D3A)),
          ),
        ),
      ),
      home: JobFeedScreen(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

enum JobRegion {
  all('All', 'Global'),
  usa('USA', 'US'),
  uk('UK', 'UK'),
  canada('Canada', 'CA'),
  eu('EU', 'EU'),
  global('Worldwide', 'Global');

  final String label;
  final String shortCode;
  const JobRegion(this.label, this.shortCode);
}

class JobListing {
  final String id;
  final String title;
  final String company;
  final String companyLogo;
  final String locationLabel;
  final JobRegion region;
  final String salaryText;
  final bool hasSalary;
  final bool isEntryFriendly;
  final bool hasVisaSponsorship;
  final String applyUrl;
  final String descriptionSnippet;
  final String source;
  final DateTime postedAt;
  final List<String> tags;

  JobListing({
    required this.id,
    required this.title,
    required this.company,
    required this.companyLogo,
    required this.locationLabel,
    required this.region,
    required this.salaryText,
    required this.hasSalary,
    required this.isEntryFriendly,
    required this.hasVisaSponsorship,
    required this.applyUrl,
    required this.descriptionSnippet,
    required this.source,
    required this.postedAt,
    required this.tags,
  });

  int get qualityScore {
    int score = 0;
    if (hasSalary) score += 35;
    if (hasVisaSponsorship) score += 30;
    if (isEntryFriendly) score += 20;
    if (companyLogo.isNotEmpty) score += 10;
    if (descriptionSnippet.length > 140) score += 10;
    final ageDays = DateTime.now().difference(postedAt).inDays.clamp(0, 60);
    score += (30 - (ageDays ~/ 2)).clamp(0, 30);
    return score;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'company': company,
        'companyLogo': companyLogo,
        'locationLabel': locationLabel,
        'region': region.name,
        'salaryText': salaryText,
        'hasSalary': hasSalary,
        'isEntryFriendly': isEntryFriendly,
        'hasVisaSponsorship': hasVisaSponsorship,
        'applyUrl': applyUrl,
        'descriptionSnippet': descriptionSnippet,
        'source': source,
        'postedAt': postedAt.millisecondsSinceEpoch,
        'tags': tags,
      };

  factory JobListing.fromJson(Map<String, dynamic> json) {
    final regionName = (json['region'] ?? 'global').toString();
    final region = JobRegion.values.firstWhere(
      (r) => r.name == regionName,
      orElse: () => JobRegion.global,
    );
    return JobListing(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      company: (json['company'] ?? '').toString(),
      companyLogo: (json['companyLogo'] ?? '').toString(),
      locationLabel: (json['locationLabel'] ?? '').toString(),
      region: region,
      salaryText: (json['salaryText'] ?? 'Pay not listed').toString(),
      hasSalary: json['hasSalary'] == true,
      isEntryFriendly: json['isEntryFriendly'] == true,
      hasVisaSponsorship: json['hasVisaSponsorship'] == true,
      applyUrl: (json['applyUrl'] ?? '').toString(),
      descriptionSnippet: (json['descriptionSnippet'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      postedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['postedAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      ),
      tags: (json['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class JobRepository {
  static const String _cacheKey = 'cached_job_listings_v2';
  static const String _cacheTimeKey = 'cached_job_listings_ts_v2';
  static const Duration _cacheTtl = Duration(minutes: 20);

  static const Map<String, String> _requestHeaders = {
    'User-Agent': 'EntryPathJobApp/1.0 (+https://nyscinfo.com)',
    'Accept': 'application/json, application/xml, text/xml, */*',
  };

  static final RegExp _seniorTitleRegex = RegExp(
    r'\b(senior|sr\.?|director|vp|vice president|principal|staff|lead|head of|chief|architect|manager|mgr)\b',
    caseSensitive: false,
  );

  static final RegExp _juniorOverrideRegex = RegExp(
    r'\b(junior|jr\.?|entry|associate|assistant|trainee|intern|coordinator|representative|specialist|support)\b',
    caseSensitive: false,
  );

  static final RegExp _negativeSponsorRegex = RegExp(
    r'(no\s+visa|no\s+sponsorship|without\s+sponsorship|not\s+sponsor|cannot\s+sponsor|unable\s+to\s+sponsor|us\s+citizens?\s+only)',
    caseSensitive: false,
  );

  static final RegExp _positiveSponsorRegex = RegExp(
    r'\b(visa\s+sponsor\w*|sponsorship\s+available|relocation\s+package|relocation\s+support|h-?1b|skilled\s+worker\s+visa|tier\s+2|blue\s+card)\b',
    caseSensitive: false,
  );

  static bool _detectEntryFriendly(String title, List<String> tags) {
    final t = title.toLowerCase();
    final joinedTags = tags.join(' ').toLowerCase();
    if (_seniorTitleRegex.hasMatch(t)) {
      if (t.contains('assistant') || t.contains('trainee') || t.contains('junior')) {
        return true;
      }
      return false;
    }
    if (_juniorOverrideRegex.hasMatch(t) ||
        joinedTags.contains('entry') ||
        joinedTags.contains('junior') ||
        joinedTags.contains('customer support') ||
        joinedTags.contains('data entry')) {
      return true;
    }
    return true;
  }

  static bool _detectVisaSponsorship({
    required String title,
    required String description,
    required List<String> tags,
    bool nativeFlag = false,
  }) {
    final combined = '$title $description ${tags.join(' ')}';
    if (_negativeSponsorRegex.hasMatch(combined)) {
      return false;
    }
    if (nativeFlag) return true;
    return _positiveSponsorRegex.hasMatch(combined);
  }

  static JobRegion _classifyRegion(
    String rawLocation, {
    JobRegion fallback = JobRegion.global,
  }) {
    final loc = rawLocation.toLowerCase().trim();
    if (loc.isEmpty ||
        loc.contains('worldwide') ||
        loc.contains('anywhere') ||
        loc == 'remote') {
      return fallback;
    }

    if (RegExp(
      r'\b(mexico|brazil|argentina|colombia|chile|peru|latam|latin america|india|philippines|nigeria|kenya|south africa|australia|new zealand|singapore|japan)\b',
    ).hasMatch(loc)) {
      return JobRegion.global;
    }

    if (loc.contains('united states') ||
        loc.contains('usa') ||
        loc.contains('u.s.') ||
        RegExp(r'\b(us|california|new york|texas|florida|remote - us|us remote|americas)\b')
            .hasMatch(loc)) {
      return JobRegion.usa;
    }
    if (loc.contains('united kingdom') ||
        loc.contains('london') ||
        loc.contains('england') ||
        loc.contains('scotland') ||
        RegExp(r'\b(uk|u\.k\.)\b').hasMatch(loc)) {
      return JobRegion.uk;
    }
    if (loc.contains('canada') ||
        loc.contains('toronto') ||
        loc.contains('vancouver') ||
        loc.contains('montreal') ||
        loc.contains('ontario')) {
      return JobRegion.canada;
    }
    if (loc.contains('europe') ||
        loc.contains('germany') ||
        loc.contains('berlin') ||
        loc.contains('munich') ||
        loc.contains('netherlands') ||
        loc.contains('amsterdam') ||
        loc.contains('ireland') ||
        loc.contains('dublin') ||
        loc.contains('france') ||
        loc.contains('spain') ||
        loc.contains('poland') ||
        loc.contains('portugal') ||
        loc.contains('sweden') ||
        RegExp(r'\b(eu|emea)\b').hasMatch(loc)) {
      return JobRegion.eu;
    }
    return fallback;
  }

  static String _stripHtml(String htmlText) {
    return htmlText
        .replaceAll('<![CDATA[', '')
        .replaceAll(']]>', '')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<List<JobListing>> fetchAllJobs({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final cachedRaw = prefs.getString(_cacheKey);
      final cachedTs = prefs.getInt(_cacheTimeKey) ?? 0;
      final isFresh = DateTime.now().millisecondsSinceEpoch - cachedTs < _cacheTtl.inMilliseconds;
      if (cachedRaw != null && cachedRaw.isNotEmpty && isFresh) {
        try {
          final decoded = jsonDecode(cachedRaw) as List<dynamic>;
          final list = decoded
              .map((e) => JobListing.fromJson(e as Map<String, dynamic>))
              .toList();
          if (list.isNotEmpty) return list;
        } catch (_) {}
      }
    }

    final results = await Future.wait([
      _fetchHimalayas(),
      _fetchJobicy(geo: 'usa', fallbackRegion: JobRegion.usa),
      _fetchJobicy(geo: 'uk', fallbackRegion: JobRegion.uk),
      _fetchJobicy(geo: 'canada', fallbackRegion: JobRegion.canada),
      _fetchJobicy(geo: 'europe', fallbackRegion: JobRegion.eu),
      _fetchArbeitnow(),
      _fetchRemotive(),
      _fetchRemoteFirstJobs(),
      _fetchWeWorkRemotelyRss(),
    ]);

    final seenKeys = <String>{};
    final merged = <JobListing>[];

    for (final list in results) {
      for (final job in list) {
        final dedupeKey = '${job.title.toLowerCase()}|${job.company.toLowerCase()}';
        if (seenKeys.add(dedupeKey)) {
          merged.add(job);
        }
      }
    }

    merged.sort((a, b) {
      final qualityCmp = b.qualityScore.compareTo(a.qualityScore);
      if (qualityCmp != 0) return qualityCmp;
      return b.postedAt.compareTo(a.postedAt);
    });

    if (merged.isNotEmpty) {
      await prefs.setString(
        _cacheKey,
        jsonEncode(merged.map((e) => e.toJson()).toList()),
      );
      await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    }

    return merged;
  }

  Future<List<JobListing>> _fetchHimalayas() async {
    try {
      final uri = Uri.parse('https://himalayas.app/jobs/api?limit=50');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final jobs = (decoded['jobs'] as List<dynamic>? ?? []);
      final parsed = <JobListing>[];

      for (final item in jobs) {
        final map = item as Map<String, dynamic>;
        final title = (map['title'] ?? '').toString().trim();
        final company = (map['companyName'] ?? 'Remote Company').toString().trim();
        final applyUrl = (map['applicationLink'] ?? map['guid'] ?? '').toString().trim();
        if (title.isEmpty || applyUrl.isEmpty) continue;

        final locationRestrictions = (map['locationRestrictions'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();
        final rawLoc = locationRestrictions.isEmpty
            ? 'Worldwide Remote'
            : locationRestrictions.join(', ');
        final region = _classifyRegion(rawLoc, fallback: JobRegion.global);

        final minSal = map['minSalary'];
        final maxSal = map['maxSalary'];
        final currency = (map['currency'] ?? 'USD').toString();
        String salaryText = 'Pay not listed';
        bool hasSalary = false;
        if (minSal != null && maxSal != null && (minSal as num) > 0) {
          salaryText = '$currency ${_formatNumber(minSal)} - ${_formatNumber(maxSal as num)}';
          hasSalary = true;
        } else if (minSal != null && (minSal as num) > 0) {
          salaryText = '$currency ${_formatNumber(minSal)}+';
          hasSalary = true;
        }

        final categories = (map['categories'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();
        final rawDesc = _stripHtml((map['description'] ?? map['excerpt'] ?? '').toString());
        final pubDate = map['pubDate'];
        final postedAt = pubDate is int
            ? DateTime.fromMillisecondsSinceEpoch(pubDate * 1000)
            : DateTime.now();

        parsed.add(
          JobListing(
            id: 'him_${map['guid'] ?? '${company}_$title'.hashCode}',
            title: title,
            company: company,
            companyLogo: (map['companyLogo'] ?? '').toString(),
            locationLabel: locationRestrictions.isEmpty
                ? 'Worldwide Remote'
                : '${region.shortCode} • ${locationRestrictions.first}',
            region: region,
            salaryText: salaryText,
            hasSalary: hasSalary,
            isEntryFriendly: _detectEntryFriendly(title, categories),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: categories,
            ),
            applyUrl: applyUrl,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'Himalayas',
            postedAt: postedAt,
            tags: categories.take(3).toList(),
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchJobicy({
    required String geo,
    required JobRegion fallbackRegion,
  }) async {
    try {
      final uri = Uri.parse('https://jobicy.com/api/v2/remote-jobs?count=30&geo=$geo');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final jobs = (decoded['jobs'] as List<dynamic>? ?? []);
      final parsed = <JobListing>[];

      for (final item in jobs) {
        final map = item as Map<String, dynamic>;
        final title = _stripHtml((map['jobTitle'] ?? '').toString());
        final company = _stripHtml((map['companyName'] ?? 'Remote Company').toString());
        final applyUrl = (map['url'] ?? '').toString().trim();
        if (title.isEmpty || applyUrl.isEmpty) continue;

        final jobGeo = (map['jobGeo'] ?? fallbackRegion.label).toString();
        final region = _classifyRegion(jobGeo, fallback: fallbackRegion);

        final minSal = map['annualSalaryMin'];
        final maxSal = map['annualSalaryMax'];
        final currency = (map['salaryCurrency'] ?? 'USD').toString();
        String salaryText = 'Pay not listed';
        bool hasSalary = false;
        if (minSal != null &&
            minSal.toString().isNotEmpty &&
            maxSal != null &&
            maxSal.toString().isNotEmpty) {
          salaryText = '$currency $minSal - $maxSal / yr';
          hasSalary = true;
        }

        final industry = (map['jobIndustry'] as List<dynamic>? ?? [])
            .map((e) => _stripHtml(e.toString()))
            .toList();
        final jobLevel = (map['jobLevel'] ?? '').toString();
        final tags = [...industry, if (jobLevel.isNotEmpty) jobLevel];
        final rawDesc = _stripHtml((map['jobDescription'] ?? map['jobExcerpt'] ?? '').toString());
        final pubStr = (map['pubDate'] ?? '').toString();
        final postedAt = DateTime.tryParse(pubStr) ?? DateTime.now();

        parsed.add(
          JobListing(
            id: 'jcy_${map['id'] ?? '${company}_$title'.hashCode}',
            title: title,
            company: company,
            companyLogo: (map['companyLogo'] ?? '').toString(),
            locationLabel: '${region.shortCode} • $jobGeo',
            region: region,
            salaryText: salaryText,
            hasSalary: hasSalary,
            isEntryFriendly: _detectEntryFriendly(title, tags),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: tags,
            ),
            applyUrl: applyUrl,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'Jobicy',
            postedAt: postedAt,
            tags: tags.take(3).toList(),
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchArbeitnow() async {
    try {
      final uri = Uri.parse('https://www.arbeitnow.com/api/job-board-api');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final jobs = (decoded['data'] as List<dynamic>? ?? []);
      final parsed = <JobListing>[];

      for (final item in jobs.take(45)) {
        final map = item as Map<String, dynamic>;
        final title = (map['title'] ?? '').toString().trim();
        final company = (map['company_name'] ?? 'Employer').toString().trim();
        final applyUrl = (map['url'] ?? '').toString().trim();
        if (title.isEmpty || applyUrl.isEmpty) continue;

        final rawLoc = (map['location'] ?? 'Europe').toString();
        final region = _classifyRegion(rawLoc, fallback: JobRegion.eu);
        final nativeVisa = map['visa_sponsorship'] == true;
        final tags = (map['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
        final rawDesc = _stripHtml((map['description'] ?? '').toString());
        final createdAt = map['created_at'];
        final postedAt = createdAt is int
            ? DateTime.fromMillisecondsSinceEpoch(createdAt * 1000)
            : DateTime.now();

        parsed.add(
          JobListing(
            id: 'arb_${map['slug'] ?? '${company}_$title'.hashCode}',
            title: title,
            company: company,
            companyLogo: '',
            locationLabel: '${region.shortCode} • $rawLoc',
            region: region,
            salaryText: 'Pay not listed',
            hasSalary: false,
            isEntryFriendly: _detectEntryFriendly(title, tags),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: tags,
              nativeFlag: nativeVisa,
            ),
            applyUrl: applyUrl,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'Arbeitnow',
            postedAt: postedAt,
            tags: tags.take(3).toList(),
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchRemotive() async {
    try {
      final uri = Uri.parse('https://remotive.com/api/remote-jobs?limit=50');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final jobs = (decoded['jobs'] as List<dynamic>? ?? []);
      final parsed = <JobListing>[];

      for (final item in jobs) {
        final map = item as Map<String, dynamic>;
        final title = (map['title'] ?? '').toString().trim();
        final company = (map['company_name'] ?? 'Remote Company').toString().trim();
        final applyUrl = (map['url'] ?? '').toString().trim();
        if (title.isEmpty || applyUrl.isEmpty) continue;

        final rawLoc = (map['candidate_required_location'] ?? 'Worldwide').toString().trim();
        final region = _classifyRegion(rawLoc, fallback: JobRegion.global);

        final rawSal = (map['salary'] ?? '').toString().trim();
        final hasSalary = rawSal.isNotEmpty;
        final salaryText = hasSalary ? rawSal : 'Pay not listed';

        final category = (map['category'] ?? '').toString();
        final tags = <String>[
          if (category.isNotEmpty) category,
          ...(map['tags'] as List<dynamic>? ?? []).map((e) => e.toString()),
        ];
        final rawDesc = _stripHtml((map['description'] ?? '').toString());
        final pubStr = (map['publication_date'] ?? '').toString();
        final postedAt = DateTime.tryParse(pubStr) ?? DateTime.now();

        parsed.add(
          JobListing(
            id: 'rmv_${map['id'] ?? '${company}_$title'.hashCode}',
            title: title,
            company: company,
            companyLogo: (map['company_logo'] ?? '').toString(),
            locationLabel: rawLoc.isEmpty ? 'Worldwide Remote' : '${region.shortCode} • $rawLoc',
            region: region,
            salaryText: salaryText,
            hasSalary: hasSalary,
            isEntryFriendly: _detectEntryFriendly(title, tags),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: tags,
            ),
            applyUrl: applyUrl,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'Remotive',
            postedAt: postedAt,
            tags: tags.take(3).toList(),
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchRemoteFirstJobs() async {
    try {
      final uri = Uri.parse('https://remotefirstjobs.com/api/search-jobs?page=1');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final decoded = jsonDecode(response.body);
      final List<dynamic> jobs = decoded is List
          ? decoded
          : (decoded is Map<String, dynamic>
              ? (decoded['jobs'] ?? decoded['data'] ?? []) as List<dynamic>
              : []);
      final parsed = <JobListing>[];

      for (final item in jobs.take(45)) {
        final map = item as Map<String, dynamic>;
        final title = (map['title'] ?? map['position'] ?? '').toString().trim();
        final company = (map['company'] ?? map['companyName'] ?? 'Remote Company').toString().trim();
        final applyUrl = (map['url'] ?? map['applyUrl'] ?? map['link'] ?? '').toString().trim();
        if (title.isEmpty || applyUrl.isEmpty) continue;

        final rawLoc = (map['location'] ?? map['locations'] ?? 'Worldwide').toString().trim();
        final region = _classifyRegion(rawLoc, fallback: JobRegion.global);

        final rawSal = (map['salary'] ?? map['compensation'] ?? '').toString().trim();
        final hasSalary = rawSal.isNotEmpty;
        final salaryText = hasSalary ? rawSal : 'Pay not listed';

        final tags = (map['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
        final rawDesc = _stripHtml((map['description'] ?? '').toString());
        final pubStr = (map['publishedAt'] ?? map['createdAt'] ?? '').toString();
        final postedAt = DateTime.tryParse(pubStr) ?? DateTime.now();

        parsed.add(
          JobListing(
            id: 'rfj_${map['id'] ?? '${company}_$title'.hashCode}',
            title: title,
            company: company,
            companyLogo: (map['companyLogo'] ?? map['logo'] ?? '').toString(),
            locationLabel: rawLoc.isEmpty ? 'Worldwide Remote' : '${region.shortCode} • $rawLoc',
            region: region,
            salaryText: salaryText,
            hasSalary: hasSalary,
            isEntryFriendly: _detectEntryFriendly(title, tags),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: tags,
            ),
            applyUrl: applyUrl,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'Remote First Jobs',
            postedAt: postedAt,
            tags: tags.take(3).toList(),
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  Future<List<JobListing>> _fetchWeWorkRemotelyRss() async {
    try {
      final uri = Uri.parse('https://weworkremotely.com/remote-jobs.rss');
      final response = await http
          .get(uri, headers: _requestHeaders)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return [];

      final xml = response.body;
      final itemMatches = RegExp(r'<item>([\s\S]*?)</item>').allMatches(xml);
      final parsed = <JobListing>[];

      String extractTag(String block, String tag) {
        final match = RegExp('<$tag[^>]*>([\\s\\S]*?)</$tag>').firstMatch(block);
        return match != null ? _stripHtml(match.group(1) ?? '') : '';
      }

      for (final match in itemMatches.take(40)) {
        final block = match.group(1) ?? '';
        final fullTitle = extractTag(block, 'title');
        final link = extractTag(block, 'link');
        if (fullTitle.isEmpty || link.isEmpty) continue;

        String company = 'We Work Remotely';
        String title = fullTitle;
        final colonIdx = fullTitle.indexOf(':');
        if (colonIdx > 0 && colonIdx < fullTitle.length - 2) {
          company = fullTitle.substring(0, colonIdx).trim();
          title = fullTitle.substring(colonIdx + 1).trim();
        }

        final rawRegion = extractTag(block, 'region');
        final category = extractTag(block, 'category');
        final rawDesc = extractTag(block, 'description');
        final region = _classifyRegion(
          rawRegion.isEmpty ? 'Worldwide' : rawRegion,
          fallback: JobRegion.global,
        );
        final tags = <String>[if (category.isNotEmpty) category];

        parsed.add(
          JobListing(
            id: 'wwr_${link.hashCode}',
            title: title,
            company: company,
            companyLogo: '',
            locationLabel: rawRegion.isEmpty
                ? 'Worldwide Remote'
                : '${region.shortCode} • $rawRegion',
            region: region,
            salaryText: 'Pay not listed',
            hasSalary: false,
            isEntryFriendly: _detectEntryFriendly(title, tags),
            hasVisaSponsorship: _detectVisaSponsorship(
              title: title,
              description: rawDesc,
              tags: tags,
            ),
            applyUrl: link,
            descriptionSnippet: rawDesc.length > 480 ? '${rawDesc.substring(0, 480)}...' : rawDesc,
            source: 'We Work Remotely',
            postedAt: DateTime.now(),
            tags: tags,
          ),
        );
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  static String _formatNumber(num n) {
    final intVal = n.round();
    return intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
  }
}

class JobFeedScreen extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const JobFeedScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<JobFeedScreen> createState() => _JobFeedScreenState();
}

class _JobFeedScreenState extends State<JobFeedScreen> with WidgetsBindingObserver {
  final JobRepository _repository = JobRepository();
  final TextEditingController _searchController = TextEditingController();

  List<JobListing> _allJobs = [];
  Set<String> _savedIds = {};
  Set<String> _appliedIds = {};
  Set<String> _hiddenIds = {};

  JobRegion _selectedRegion = JobRegion.all;
  bool _onlyEntryFriendly = false;
  bool _onlyVisaSponsored = false;
  bool _onlyPayListed = false;
  bool _showSavedOnly = false;
  bool _isLoading = true;
  String? _errorMessage;

  JobListing? _pendingAppliedJob;
  BannerAd? _bannerAd;
  bool _isBannerReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initUserDataAndJobs();
    _loadBannerAd();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingAppliedJob != null) {
      final job = _pendingAppliedJob!;
      _pendingAppliedJob = null;
      if (!_appliedIds.contains(job.id) && mounted) {
        _promptMarkApplied(job);
      }
    }
  }

  void _loadBannerAd() {
    if (!Platform.isAndroid) return;
    final ad = BannerAd(
      adUnitId: kAndroidBannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() {
              _bannerAd = ad as BannerAd;
              _isBannerReady = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    );
    ad.load();
  }

  Future<void> _initUserDataAndJobs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _savedIds = (prefs.getStringList('saved_job_ids') ?? []).toSet();
      _appliedIds = (prefs.getStringList('applied_job_ids') ?? []).toSet();
      _hiddenIds = (prefs.getStringList('hidden_job_ids') ?? []).toSet();
    });
    await _loadJobs();
  }

  Future<void> _loadJobs({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final jobs = await _repository.fetchAllJobs(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _allJobs = jobs;
          _isLoading = false;
          if (jobs.isEmpty) {
            _errorMessage = 'No live listings returned right now. Pull down to refresh.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to load job feeds. Check your connection and retry.';
        });
      }
    }
  }

  Future<void> _toggleSaved(String jobId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_savedIds.contains(jobId)) {
        _savedIds.remove(jobId);
      } else {
        _savedIds.add(jobId);
      }
    });
    await prefs.setStringList('saved_job_ids', _savedIds.toList());
  }

  Future<void> _markApplied(String jobId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _appliedIds.add(jobId);
    });
    await prefs.setStringList('applied_job_ids', _appliedIds.toList());
  }

  Future<void> _hideListing(String jobId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _hiddenIds.add(jobId);
    });
    await prefs.setStringList('hidden_job_ids', _hiddenIds.toList());
  }

  void _resetAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedRegion = JobRegion.all;
      _onlyEntryFriendly = false;
      _onlyVisaSponsored = false;
      _onlyPayListed = false;
      _showSavedOnly = false;
    });
  }

  List<JobListing> get _filteredJobs {
    final q = _searchController.text.trim().toLowerCase();
    return _allJobs.where((job) {
      if (_hiddenIds.contains(job.id)) return false;
      if (_showSavedOnly && !_savedIds.contains(job.id)) return false;
      if (_selectedRegion != JobRegion.all && job.region != _selectedRegion) {
        return false;
      }
      if (_onlyEntryFriendly && !job.isEntryFriendly) return false;
      if (_onlyVisaSponsored && !job.hasVisaSponsorship) return false;
      if (_onlyPayListed && !job.hasSalary) return false;

      if (q.isNotEmpty) {
        final haystack =
            '${job.title} ${job.company} ${job.locationLabel} ${job.source} ${job.tags.join(' ')}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openApplyUrl(JobListing job) async {
    final uri = Uri.tryParse(job.applyUrl);
    if (uri == null) return;
    _pendingAppliedJob = job;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      _pendingAppliedJob = null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open application link.')),
      );
    }
  }

  void _promptMarkApplied(JobListing job) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Track Application?'),
        content: Text(
          'Did you submit your application for "${job.title}" at ${job.company}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Yet'),
          ),
          FilledButton(
            onPressed: () {
              _markApplied(job.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Marked as Applied')),
              );
            },
            child: const Text('Yes, Mark Applied'),
          ),
        ],
      ),
    );
  }

  void _showJobDetails(JobListing job) {
    final isSaved = _savedIds.contains(job.id);
    final isApplied = _appliedIds.contains(job.id);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final savedNow = _savedIds.contains(job.id);
            final bottomSystemInset = MediaQuery.of(ctx).viewPadding.bottom;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.74,
              minChildSize: 0.52,
              maxChildSize: 0.92,
              builder: (_, scrollController) {
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    bottomSystemInset > 0 ? bottomSystemInset + 14 : 22,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _CompanyAvatar(company: job.company, logoUrl: job.companyLogo),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  job.title,
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${job.company} • ${job.locationLabel}',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: savedNow ? 'Remove Bookmark' : 'Save Job',
                            onPressed: () async {
                              await _toggleSaved(job.id);
                              setModalState(() {});
                            },
                            icon: Icon(
                              savedNow ? Icons.bookmark : Icons.bookmark_border,
                              color: savedNow ? const Color(0xFFF59E0B) : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TagPill(
                            label: job.region.label,
                            bgColor: const Color(0xFF0F4C5C).withValues(alpha: 0.22),
                            fgColor: const Color(0xFF38BDF8),
                          ),
                          if (job.hasVisaSponsorship)
                            _TagPill(
                              label: 'Visa Sponsorship',
                              bgColor: const Color(0xFF10B981).withValues(alpha: 0.18),
                              fgColor: const Color(0xFF34D399),
                            ),
                          if (job.isEntryFriendly)
                            _TagPill(
                              label: 'Entry-Friendly',
                              bgColor: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                              fgColor: const Color(0xFFFBBF24),
                            ),
                          if (isApplied)
                            _TagPill(
                              label: 'Applied',
                              bgColor: Colors.green.withValues(alpha: 0.2),
                              fgColor: Colors.greenAccent,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Compensation', style: TextStyle(fontSize: 12)),
                                  const SizedBox(height: 2),
                                  Text(
                                    job.salaryText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('Source', style: TextStyle(fontSize: 12)),
                                const SizedBox(height: 2),
                                Text(
                                  job.source,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Role Overview',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: Text(
                            job.descriptionSnippet.isEmpty
                                ? 'Tap Apply below to view full responsibilities, visa details, and application requirements on ${job.source}.'
                                : job.descriptionSnippet,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.only(top: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                ),
                                onPressed: () {
                                  final shareText =
                                      '${job.title} at ${job.company} (${job.locationLabel})\nApply: ${job.applyUrl}\nFound via EntryPathJob';
                                  Clipboard.setData(ClipboardData(text: shareText));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Job link & details copied to clipboard'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.share_outlined, size: 18),
                                label: const Text('Share'),
                              ),
                              const SizedBox(width: 8),
                              IconButton.outlined(
                                tooltip: 'Hide / Report Listing',
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _hideListing(job.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Listing hidden from your feed'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.flag_outlined, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F4C5C),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _openApplyUrl(job);
                                  },
                                  icon: const Icon(Icons.open_in_new, size: 18),
                                  label: Text(isSaved ? 'Apply Now' : 'Apply on Site'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showLegalAndInfoSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset > 0 ? bottomInset + 16 : 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F4C5C),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.work_outline, color: Color(0xFFF59E0B)),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EntryPathJob',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const Text('Version 1.0.0 • US, UK, Canada & EU'),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Independent Job Aggregator & Visa Disclaimer',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'EntryPathJob aggregates publicly available remote and visa-sponsored job listings from third-party job boards (Himalayas, Jobicy, Arbeitnow, Remotive, Remote First Jobs, and We Work Remotely). We are not an employer, recruitment agency, or immigration authority, and we do not issue visas or guarantee sponsorship. Always verify sponsorship terms directly on the employer’s official website.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Privacy & Advertising Disclosure',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Saved bookmarks, applied statuses, and hidden listings are stored locally on your device. This app uses Google AdMob to display advertisements, which may collect device identifiers and usage diagnostics in accordance with Google’s Privacy Policy.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 18),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Read Full Privacy Policy'),
                    subtitle: const Text(kPrivacyPolicyUrl),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () async {
                      final uri = Uri.parse(kPrivacyPolicyUrl);
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mail_outline),
                    title: const Text('Contact & Feedback'),
                    subtitle: const Text(kSupportEmail),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () async {
                      final uri = Uri.parse('mailto:$kSupportEmail?subject=EntryPathJob%20Support');
                      await launchUrl(uri);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleJobs = _filteredJobs;
    final hasActiveFilters = _searchController.text.isNotEmpty ||
        _selectedRegion != JobRegion.all ||
        _onlyEntryFriendly ||
        _onlyVisaSponsored ||
        _onlyPayListed ||
        _showSavedOnly;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF0F4C5C),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF59E0B), width: 1.4),
              ),
              alignment: Alignment.center,
              child: const Text(
                'JOB',
                style: TextStyle(
                  color: Color(0xFFF59E0B),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'EntryPathJob',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  Text(
                    'Remote & Visa-Sponsored Jobs',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Light Mode' : 'Dark Mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          IconButton(
            tooltip: 'Saved Jobs',
            onPressed: () {
              setState(() {
                _showSavedOnly = !_showSavedOnly;
              });
            },
            icon: Badge(
              isLabelVisible: _savedIds.isNotEmpty,
              label: Text('${_savedIds.length}'),
              child: Icon(
                _showSavedOnly ? Icons.bookmark : Icons.bookmark_border,
                color: _showSavedOnly ? const Color(0xFFF59E0B) : null,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Privacy Policy & Info',
            onPressed: _showLegalAndInfoSheet,
            icon: const Icon(Icons.info_outline),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search role, skill, visa, or company...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: Theme.of(context).cardTheme.color,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: JobRegion.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final region = JobRegion.values[index];
                final selected = _selectedRegion == region;
                return ChoiceChip(
                  label: Text(
                    region.label,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12.5,
                    ),
                  ),
                  selected: selected,
                  selectedColor: const Color(0xFF0F4C5C),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : null,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _selectedRegion = region;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                FilterChip(
                  label: const Text('Entry-Friendly', style: TextStyle(fontSize: 12.5)),
                  selected: _onlyEntryFriendly,
                  selectedColor: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                  onSelected: (v) => setState(() => _onlyEntryFriendly = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Visa Sponsorship', style: TextStyle(fontSize: 12.5)),
                  selected: _onlyVisaSponsored,
                  selectedColor: const Color(0xFF10B981).withValues(alpha: 0.25),
                  onSelected: (v) => setState(() => _onlyVisaSponsored = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pay Listed', style: TextStyle(fontSize: 12.5)),
                  selected: _onlyPayListed,
                  selectedColor: const Color(0xFF0F4C5C).withValues(alpha: 0.35),
                  onSelected: (v) => setState(() => _onlyPayListed = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _showSavedOnly
                      ? '${visibleJobs.length} saved roles'
                      : '${visibleJobs.length} roles available',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (hasActiveFilters)
                  GestureDetector(
                    onTap: _resetAllFilters,
                    child: const Text(
                      'Reset filters',
                      style: TextStyle(
                        color: Color(0xFFF59E0B),
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null && _allJobs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: () => _loadJobs(forceRefresh: true),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : visibleJobs.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.search_off, size: 44, color: Colors.grey),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'No matching roles found',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Try clearing one of your active filters or switching regions.',
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton(
                                    onPressed: _resetAllFilters,
                                    child: const Text('Reset Filters'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _loadJobs(forceRefresh: true),
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: visibleJobs.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final job = visibleJobs[index];
                                return _JobCard(
                                  job: job,
                                  isSaved: _savedIds.contains(job.id),
                                  isApplied: _appliedIds.contains(job.id),
                                  onTap: () => _showJobDetails(job),
                                  onToggleSave: () => _toggleSaved(job.id),
                                );
                              },
                            ),
                          ),
          ),
          if (_isBannerReady && _bannerAd != null)
            SafeArea(
              top: false,
              child: Container(
                alignment: Alignment.center,
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final JobListing job;
  final bool isSaved;
  final bool isApplied;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const _JobCard({
    required this.job,
    required this.isSaved,
    required this.isApplied,
    required this.onTap,
    required this.onToggleSave,
  });

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CompanyAvatar(company: job.company, logoUrl: job.companyLogo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${job.company} • ${job.locationLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleSave,
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: isSaved ? const Color(0xFFF59E0B) : null,
                      size: 21,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          job.salaryText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: job.hasSalary
                                ? const Color(0xFF34D399)
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (job.hasVisaSponsorship)
                          _TagPill(
                            label: 'Visa Sponsor',
                            bgColor: const Color(0xFF10B981).withValues(alpha: 0.18),
                            fgColor: const Color(0xFF34D399),
                          ),
                        if (job.isEntryFriendly)
                          _TagPill(
                            label: 'Entry-Friendly',
                            bgColor: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                            fgColor: const Color(0xFFFBBF24),
                          ),
                        if (isApplied)
                          _TagPill(
                            label: 'Applied',
                            bgColor: Colors.green.withValues(alpha: 0.2),
                            fgColor: Colors.greenAccent,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(job.postedAt),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompanyAvatar extends StatelessWidget {
  final String company;
  final String logoUrl;

  const _CompanyAvatar({required this.company, required this.logoUrl});

  @override
  Widget build(BuildContext context) {
    final initials = company
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF0F4C5C).withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: logoUrl.isNotEmpty
          ? Image.network(
              logoUrl,
              fit: BoxFit.cover,
              width: 44,
              height: 44,
              errorBuilder: (_, __, ___) => Text(
                initials.isEmpty ? 'JB' : initials,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF59E0B),
                ),
              ),
            )
          : Text(
              initials.isEmpty ? 'JB' : initials,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFFF59E0B),
              ),
            ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _TagPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
