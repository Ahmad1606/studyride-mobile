import 'package:flutter/material.dart';

import '../../../app/themes/app_theme.dart';

// ==============================================================
// "ARRIVED AT ...?" CARD (Home + Operation, during a trip)
// ==============================================================

/// Shown when the bus is within 50 m of the next stop.
/// "Yes, next stop" = the Next Stop action; "Not yet" hides it.
class DriverArrivalCard extends StatelessWidget {
  final String stopName;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDismiss;

  const DriverArrivalCard({
    super.key,
    required this.stopName,
    required this.busy,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.liveDotColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.liveDotColor.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.liveDotColor.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.where_to_vote_rounded,
                  color: AppTheme.successColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STOP REACHED?',
                      style: AppTheme.eyebrow(color: AppTheme.successColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Arrived at $stopName?',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Confirm so students see the right stop.',
                      style: AppTheme.body(
                        11.5,
                        color: AppTheme.mutedColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: busy ? null : onDismiss,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textColor,
                      side: const BorderSide(color: AppTheme.borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Not yet',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w600,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: busy ? null : onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      'Yes, next stop',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
