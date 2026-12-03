class JobListing {
  final String guid;
  final String title;
  final String companyName;
  final String? companyLogo;
  final String employmentType;
  final List<String> locationRestrictions;
  final List<String> categories;
  final String seniority;
  final int? minSalary;
  final int? maxSalary;
  final String? salaryPeriod;
  final String? currency;
  final String description;
  final String applicationLink;
  final String sourceName;
  final DateTime? pubDate;
  final DateTime? expiryDate;

  JobListing({
    required this.guid,
    required this.title,
    required this.companyName,
    this.companyLogo,
    required this.employmentType,
    required this.locationRestrictions,
    required this.categories,
    this.seniority = '',
    this.minSalary,
    this.maxSalary,
    this.salaryPeriod,
    this.currency,
    required this.description,
    required this.applicationLink,
    this.sourceName = 'Himalayas',
    this.pubDate,
    this.expiryDate,
  });

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final month = _months[local.month - 1];
    final day = local.day.toString().padLeft(2, '0');
    return '$month $day,${local.year}';
  }

  String get postedDateFormatted {
    final formatted = _formatDate(pubDate);
    return formatted.isEmpty ? 'Recently posted' : formatted;
  }

  String get deadlineFormatted {
    final formatted = _formatDate(expiryDate);
    return formatted.isEmpty ? 'Not specified' : formatted;
  }

  bool get isEntryFriendly {
    final haystack =
        '${title.toLowerCase()} ${seniority.toLowerCase()}${categories.join(' ').toLowerCase()}';
    return haystack.contains('entry') ||
        haystack.contains('junior') ||
        haystack.contains('no experience') ||
        haystack.contains('associate') ||
        haystack.contains('trainee') ||
        haystack.contains('intern');
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final n = value.toInt();
      if (n <= 0) return null;
      final ms = n > 100000000000 ? n : n * 1000;
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    }
    if (value is String && value.trim().isNotEmpty) {
      final raw = value.trim();
      final asNum = int.tryParse(raw);
      if (asNum != null) return _parseDate(asNum);
      return DateTime.tryParse(raw);
    }
    return null;
  }

  String get cleanDescription {
    return description
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</p>|</div>|</li>|</h[1-6]>|</tr>', caseSensitive: false),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll(
          RegExp(
            r'Originally posted on Himalayas.*',
            caseSensitive: false,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(
          RegExp(r'Source:\s*Himalayas.*', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  String get salaryText {
    if (minSalary == null && maxSalary == null) return 'Pay not listed';
    final code = (currency == null || currency!.isEmpty) ? 'USD' : currency!;
    final suffix = (salaryPeriod != null &&
            salaryPeriod!.isNotEmpty &&
            salaryPeriod != 'annual' &&
            salaryPeriod != 'yearly')
        ? ' / ${salaryPeriod!}'
        : '';
    if (minSalary != null && maxSalary != null && minSalary != maxSalary) {
      return '$code${_formatNum(minSalary!)} - ${_formatNum(maxSalary!)}$suffix';
    }
    return '$code ${_formatNum(minSalary ?? maxSalary!)}$suffix';
  }

  static String _formatNum(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  factory JobListing.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        return raw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      return <String>[];
    }

    String seniorityText = '';
    if (json['seniority'] is List) {
      seniorityText =
          (json['seniority'] as List).map((e) => e.toString()).join(', ');
    } else if (json['seniority'] != null) {
      seniorityText = json['seniority'].toString();
    } else if (json['jobLevel'] != null) {
      seniorityText = json['jobLevel'].toString();
    }

    String empType = (json['employmentType'] ?? '').toString().trim();
    if (empType.isEmpty && json['jobType'] != null) {
      final jt = parseStringList(json['jobType']);
      empType = jt.isNotEmpty ? jt.first : 'Remote';
    }
    if (empType.isEmpty) empType = 'Remote';

    final rawCategories = json['categories'] ?? json['jobIndustry'];
    final rawLocations = json['locationRestrictions'] ?? json['jobGeo'];

    return JobListing(
      guid: (json['guid'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? json['jobTitle'] ?? 'Untitled Role')
          .toString()
          .trim(),
      companyName:
          (json['companyName'] ?? 'Remote Employer').toString().trim(),
      companyLogo: (json['companyLogo'] ?? json['companyLogoUrl'])?.toString(),
      employmentType: empType,
      locationRestrictions: parseStringList(rawLocations),
      categories: parseStringList(rawCategories),
      seniority: seniorityText.trim(),
      minSalary: ((json['minSalary'] ?? json['salaryMin']) as num?)?.toInt(),
      maxSalary: ((json['maxSalary'] ?? json['salaryMax']) as num?)?.toInt(),
      salaryPeriod: json['salaryPeriod']?.toString(),
      currency: (json['currency'] ?? json['salaryCurrency'])?.toString(),
      description: (json['description'] ??
              json['jobDescription'] ??
              json['jobExcerpt'] ??
              '')
          .toString(),
      applicationLink:
          (json['applicationLink'] ?? json['url'] ?? '').toString().trim(),
      sourceName: (json['sourceName'] ?? 'Himalayas').toString(),
      pubDate: _parseDate(json['pubDate']),
      expiryDate: _parseDate(json['expiryDate']),
    );
  }

  Map<String, dynamic> toJson() => {
        'guid': guid,
        'title': title,
        'companyName': companyName,
        'companyLogo': companyLogo,
        'employmentType': employmentType,
        'locationRestrictions': locationRestrictions,
        'categories': categories,
        'seniority': seniority,
        'minSalary': minSalary,
        'maxSalary': maxSalary,
        'salaryPeriod': salaryPeriod,
        'currency': currency,
        'description': description,
        'applicationLink': applicationLink,
        'sourceName': sourceName,
        'pubDate': pubDate?.millisecondsSinceEpoch,
        'expiryDate': expiryDate?.millisecondsSinceEpoch,
      };
}
