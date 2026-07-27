import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:finance/models/customer.dart';
import 'package:finance/core/constants.dart';

/// A card widget that displays a customer's summary information
/// in a list. Shows name, phone, loan progress, balance, due date,
/// and status with visual badges for overdue/defaulted states.
/// //his
class CustomerCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback onTap;

  const CustomerCard({
    super.key,
    required this.customer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currencyFormat = NumberFormat('#,##,###.##', 'en_IN');
    final dateFormat = DateFormat(AppConstants.dateFormat);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Name, status badge
              Row(
                children: [
                  // Profile avatar
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _statusColor.withValues(alpha: 0.15),
                    backgroundImage: customer.profilePhoto != null
                        ? NetworkImage(customer.profilePhoto!)
                        : null,
                    child: customer.profilePhoto == null
                        ? Text(
                            customer.name.isNotEmpty
                                ? customer.name[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: _statusColor,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  // Name & phone
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              customer.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              customer.shortId,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 12, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              customer.phone,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (customer.location != null && customer.location!.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.location_on, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  customer.location!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Status badge
                  _buildStatusBadge(context),
                ],
              ),
              const SizedBox(height: 14),

              // Progress bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Week ${customer.completedWeeks}/${customer.totalWeeks}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${(customer.progressPercent * 100).toStringAsFixed(0)}%',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: customer.progressPercent.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor:
                          colorScheme.surfaceContainerHighest,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(_statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Bottom row: Weekly amount, balance, due date
              Row(
                children: [
                  _buildInfoChip(
                    context,
                    Icons.payments_outlined,
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.weeklyAmount)}/wk',
                  ),
                  const SizedBox(width: 12),
                  _buildInfoChip(
                    context,
                    Icons.account_balance_wallet_outlined,
                    '${AppConstants.currencySymbol}${currencyFormat.format(customer.balanceAmount)}',
                  ),
                  const Spacer(),
                  // Next due date or overdue badge
                  if (customer.isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.red.shade200, width: 0.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 14, color: Colors.red.shade700),
                          const SizedBox(width: 4),
                          Text(
                            '${customer.daysOverdue}d overdue',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'Due: ${dateFormat.format(customer.nextDueDate)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 11,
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

  /// Returns the color associated with the customer's status.
  Color get _statusColor {
    switch (customer.status) {
      case AppConstants.statusCompleted:
        return Colors.blue.shade600;
      case AppConstants.statusDefaulted:
        return Colors.red.shade600;
      case AppConstants.statusActive:
      default:
        return Colors.green.shade600;
    }
  }

  /// Builds the status badge chip in the top-right corner.
  Widget _buildStatusBadge(BuildContext context) {
    final String label;
    final Color bgColor;
    final Color textColor;

    switch (customer.status) {
      case AppConstants.statusCompleted:
        label = 'Completed';
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        break;
      case AppConstants.statusDefaulted:
        label = 'Defaulted';
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        break;
      case AppConstants.statusActive:
      default:
        label = 'Active';
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  /// Builds a small info chip with icon + text.
  Widget _buildInfoChip(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
