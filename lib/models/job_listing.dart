class JobListing {
  final String guid;
  final String title;
  final String companyName;
  final String? companyLogo;
  final String employmentType;
  final String excerpt;
  final String descriptionHtml;
  final String applicationLink;
  final List<String> locationRestrictions;
  final List<String> seniority;
  final double? minSalary;
  final double? maxSalary;
  final String salaryPeriod;
  final String currency;
  final int pubDate;

  JobListing({
    required this.guid,
    required this.title,
    required this.companyName,
    this.companyLogo,
    required this.employmentType,
    required this.excerpt,
    required this.descriptionHtml,
    required this.applicationLink,
    required this.locationRestrictions,
    required this.seniority,
    this.minSalary,
    this.maxSalary,
    required this.salaryPeriod,
    required this.currency,
    required this.pubDate,
  });

  factory JobListing.fromJson(Map<String, dynamic> json) {
    return JobListing(
      guid: (json['guid'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Role').toString(),
      companyName: (json['companyName'] ?? 'Remote Employer').toString(),
      companyLogo: json['companyLogo']?.toString(),
      employmentType: (json['employmentType'] ?? 'Full Time').toString(),
      excerpt: (json['excerpt'] ?? '').toString(),
      descriptionHtml: (json['description'] ?? '').toString(),
      applicationLink: (json['applicationLink'] ?? '').toString(),
      locationRestrictions: (json['locationRestrictions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      seniority: (json['seniority'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      minSalary: (json['minSalary'] as num?)?.toDouble(),
      maxSalary: (json['maxSalary'] as num?)?.toDouble(),
      salaryPeriod: (json['salaryPeriod'] ?? 'annual').toString(),
      currency: (json['currency'] ?? 'USD').toString(),
      pubDate: (json['pubDate'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guid': guid,
      'title': title,
      'companyName': companyName,
      'companyLogo': companyLogo,
      'employmentType': employmentType,
      'excerpt': excerpt,
      'description': descriptionHtml,
      'applicationLink': applicationLink,
      'locationRestrictions': locationRestrictions,
      'seniority': seniority,
      'minSalary': minSalary,
      'maxSalary': maxSalary,
      'salaryPeriod': salaryPeriod,
      'currency': currency,
      'pubDate': pubDate,
    };
  }

  String get formattedSalary {
    if (minSalary == null && maxSalary == null) return 'Pay not listed';
    String fmt(double val) {
      if (val >= 1000 && salaryPeriod == 'annual') {
        return '${(val / 1000).toStringAsFixed(0)}k';
      }
      return val.toStringAsFixed(val % 1 == 0 ? 0 : 2);
    }

    final prefix = currency == 'USD' ? '\$' : '$currency ';
    if (minSalary != null && maxSalary != null) {
      return '$prefix${fmt(minSalary!)} - $prefix${fmt(maxSalary!)} / $salaryPeriod';
    }
    final single = minSalary ?? maxSalary!;
    return '$prefix${fmt(single)} / $salaryPeriod';
  }

  String get cleanDescription {
    return descriptionHtml
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>|</li>|</h[1-6]>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
