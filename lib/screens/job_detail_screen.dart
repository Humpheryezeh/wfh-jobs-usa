import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/job_listing.dart';

class JobDetailScreen extends StatefulWidget {
  final JobListing job;
  final bool isSaved;
  final Future<void> Function() onToggleSave;

  const JobDetailScreen({
    super.key,
    required this.job,
    required this.isSaved,
    required this.onToggleSave,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late bool _saved;

  @override
  void initState() {
    super.initState();
    _saved = widget.isSaved;
  }

  Future<void> _handleSave() async {
    await widget.onToggleSave();
    if (!mounted) return;
    setState(() => _saved = !_saved);
  }

  Future<void> _applyNow(BuildContext context) async {
    final uri = Uri.tryParse(widget.job.applicationLink);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid application link')),
        );
      }
      return;
    }
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open application link')),
      );
    }
  }

  String _locationLabel() {
    if (widget.job.locationRestrictions.isEmpty) return 'United States (Remote)';
    final hasUs = widget.job.locationRestrictions.any((loc) {
      final l = loc.toLowerCase().trim();
      return l == 'us' || l == 'usa' || l.contains('united states');
    });
    if (hasUs) {
      final others = widget.job.locationRestrictions.length - 1;
      return others > 0 ? 'US Remote (+$others)' : 'United States (Remote)';
    }
    return widget.job.locationRestrictions.take(2).join(', ');
  }

  List<Widget> _buildFormattedDescription(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final raw = widget.job.cleanDescription.trim();
    if (raw.isEmpty) {
      return [
        Text(
          'Tap "Apply on Employer Site" below to view full role details on the official hiring page.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.55,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ];
    }

    final lines = raw
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final widgets = <Widget>[];
    for (final line in lines) {
      final isBullet = line.startsWith('•') ||
          line.startsWith('-') ||
          line.startsWith('*');

      if (isBullet) {
        final content = line.replaceFirst(RegExp(r'^[•\-*]\s*'), '');
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7, right: 9),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    content,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        final looksLikeHeading =
            line.length <= 55 && (line.endsWith(':') || !line.contains('.'));
        widgets.add(
          Padding(
            padding: EdgeInsets.only(
              top: looksLikeHeading ? 10 : 0,
              bottom: looksLikeHeading ? 6 : 12,
            ),
            child: Text(
              line,
              style: TextStyle(
                fontSize: looksLikeHeading ? 15.5 : 14.5,
                fontWeight: looksLikeHeading ? FontWeight.w700 : FontWeight.w400,
                height: 1.55,
                color: scheme.onSurface,
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final job = widget.job;
    final initial =
        job.companyName.isNotEmpty ? job.companyName[0].toUpperCase() : 'E';
    final hasLogo =
        job.companyLogo != null && job.companyLogo!.trim().startsWith('http');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Role Details'),
        actions: [
          IconButton(
            icon: Icon(
              _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _saved ? scheme.primary : null,
            ),
            onPressed: _handleSave,
            tooltip: _saved ? 'Saved' : 'Save job',
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(
              top: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _handleSave,
                icon: Icon(
                  _saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 20,
                ),
                label: Text(_saved ? 'Saved' : 'Save'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(104, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _applyNow(context),
                  icon: const Icon(Icons.open_in_new_rounded, size: 19),
                  label: const Text('Apply on Employer Site'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: hasLogo
                            ? Image.network(
                                job.companyLogo!.trim(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    initial,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              )
                            : Center(
                                child: Text(
                                  initial,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.companyName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${job.employmentType}  •  Via ${job.sourceName}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    job.title,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      letterSpacing: -0.25,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _SpecItem(
                          icon: Icons.payments_outlined,
                          label: 'Compensation',
                          value: job.salaryText,
                          highlight: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SpecItem(
                          icon: Icons.public_rounded,
                          label: 'Eligibility',
                          value: _locationLabel(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _SpecItem(
                          icon: Icons.verified_outlined,
                          label: 'Experience Level',
                          value: job.isEntryFriendly
                              ? 'Entry-Friendly'
                              : 'Standard / Open',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SpecItem(
                          icon: Icons.calendar_today_outlined,
                          label: 'Posted / Deadline',
                          value:
                              '${job.postedDateFormatted} • ${job.deadlineFormatted}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Role Overview',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.15,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _buildFormattedDescription(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  const _SpecItem({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: highlight ? scheme.primary : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: highlight ? scheme.primary : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
