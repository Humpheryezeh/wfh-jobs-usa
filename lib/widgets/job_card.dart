import 'package:flutter/material.dart';
import '../models/job_listing.dart';

class JobCard extends StatelessWidget {
  final JobListing job;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const JobCard({
    super.key,
    required this.job,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  String _locationLabel() {
    if (job.locationRestrictions.isEmpty) return 'United States (Remote)';
    final hasUs = job.locationRestrictions.any((loc) {
      final l = loc.toLowerCase().trim();
      return l == 'us' || l == 'usa' || l.contains('united states');
    });
    if (hasUs) {
      final others = job.locationRestrictions.length - 1;
      return others > 0 ? 'United States +$others' : 'United States';
    }
    return job.locationRestrictions.take(2).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial =
        job.companyName.isNotEmpty ? job.companyName[0].toUpperCase() : 'W';
    final hasLogo =
        job.companyLogo != null && job.companyLogo!.trim().startsWith('http');

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(11),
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
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initial,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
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
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                job.companyName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                job.sourceName,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color:
                          isSaved ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                    onPressed: onToggleSave,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MetaPill(
                    icon: Icons.location_on_outlined,
                    label: _locationLabel(),
                    bgColor: scheme.primary.withValues(alpha: 0.11),
                    fgColor: scheme.primary,
                    bold: true,
                  ),
                  if (job.isEntryFriendly)
                    _MetaPill(
                      icon: Icons.verified_outlined,
                      label: 'Entry-Friendly',
                      bgColor: scheme.secondaryContainer,
                      fgColor: scheme.onSecondaryContainer,
                      bold: true,
                    ),
                  _MetaPill(
                    icon: Icons.payments_outlined,
                    label: job.salaryText,
                    bgColor: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                    fgColor: scheme.onSurfaceVariant,
                  ),
                  _MetaPill(
                    icon: Icons.calendar_today_outlined,
                    label: 'Posted: ${job.postedDateFormatted}',
                    bgColor: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                    fgColor: scheme.onSurfaceVariant,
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

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final bool bold;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
