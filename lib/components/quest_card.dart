import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Quest/Contribution Card Component
/// Displays fundraising campaigns and contribution opportunities
class QuestCard extends StatelessWidget {
  /// Quest title
  final String title;

  /// Quest description
  final String description;

  /// Target amount to raise
  final double targetAmount;

  /// Current amount raised
  final double raisedAmount;

  /// Quest type (e.g., 'fundraising', 'mission', 'event')
  final String type;

  /// Church name that created this quest
  final String churchName;

  /// Number of contributors
  final int? contributorCount;

  /// Quest deadline (optional)
  final DateTime? deadline;

  /// Callback when "Contribute" button is tapped
  final VoidCallback? onContribute;

  /// Callback when card is tapped
  final VoidCallback? onTap;

  const QuestCard({
    super.key,
    required this.title,
    required this.description,
    required this.targetAmount,
    required this.raisedAmount,
    required this.type,
    required this.churchName,
    this.contributorCount,
    this.deadline,
    this.onContribute,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (raisedAmount / targetAmount).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF125777).withValues(alpha: 0.2),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Type badge and deadline
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _getTypeColor(type).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _getTypeIcon(type),
                              size: 14,
                              color: _getTypeColor(type),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              type.toUpperCase(),
                              style: TextStyle(
                                color: _getTypeColor(type),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (deadline != null) ...[
                        Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDeadline(deadline!),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Church name
                  Row(
                    children: [
                      Icon(
                        Icons.church,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        churchName,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Description
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 20),

                  // Progress bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progress',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '$percentage%',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF125777),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.grey[200],
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF125777),
                          ),
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Raised',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatCurrency(raisedAmount),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF125777),
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Goal',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatCurrency(targetAmount),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Footer: Contributors and Contribute button
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  // Contributors
                  if (contributorCount != null && contributorCount! > 0) ...[
                    Icon(
                      Icons.people,
                      size: 18,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$contributorCount ${contributorCount == 1 ? 'contributor' : 'contributors'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const Spacer(),

                  // Contribute button - wrapped to prevent parent tap
                  InkWell(
                    onTap: onContribute,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF125777),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.volunteer_activism, size: 18, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Contribute',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Gets color based on quest type
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'fundraising':
        return const Color(0xFF125777);
      case 'mission':
        return const Color(0xFF125777);
      case 'event':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  /// Gets icon based on quest type
  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'fundraising':
        return Icons.monetization_on;
      case 'mission':
        return Icons.explore;
      case 'event':
        return Icons.event;
      default:
        return Icons.campaign;
    }
  }

  /// Formats currency amount
  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      symbol: 'FCFA ',
      decimalDigits: 0,
      customPattern: '#,##0 \u00A4',
    );
    return formatter.format(amount);
  }

  /// Formats deadline date
  String _formatDeadline(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);

    if (difference.isNegative) {
      return 'Ended';
    } else if (difference.inDays > 30) {
      return DateFormat('MMM d').format(deadline);
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d left';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h left';
    } else {
      return 'Ending soon';
    }
  }
}
