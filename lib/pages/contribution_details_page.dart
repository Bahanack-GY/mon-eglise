import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

/// Contribution Details Page
/// Shows detailed information about a specific contribution
class ContributionDetailsPage extends StatelessWidget {
  /// Contribution ID
  final String contributionId;

  /// Amount contributed
  final double amount;

  /// Date of contribution
  final DateTime date;

  /// Quest/campaign title
  final String questTitle;

  /// Quest description
  final String questDescription;

  /// Church name
  final String churchName;

  /// Church location
  final String churchLocation;

  /// Quest type
  final String questType;

  /// Payment status
  final String status;

  /// Transaction ID
  final String transactionId;

  /// Payment method
  final String? paymentMethod;

  /// IAS commission amount
  final double? commissionAmount;

  /// Net amount received by church
  final double? netAmount;

  const ContributionDetailsPage({
    super.key,
    required this.contributionId,
    required this.amount,
    required this.date,
    required this.questTitle,
    required this.questDescription,
    required this.churchName,
    required this.churchLocation,
    required this.questType,
    required this.status,
    required this.transactionId,
    this.paymentMethod,
    this.commissionAmount,
    this.netAmount,
  });

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isCompleted = status.toLowerCase() == 'completed';
    final isPending = status.toLowerCase() == 'pending';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(languageProvider.translate('contribution_details')),
        backgroundColor: const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              _shareContribution(context, languageProvider);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Success/Pending banner
            _buildStatusBanner(languageProvider, isCompleted, isPending),

            const SizedBox(height: 16),

            // Amount section
            _buildAmountSection(languageProvider),

            const SizedBox(height: 16),

            // Quest information
            _buildQuestSection(),

            const SizedBox(height: 16),

            // Church information
            _buildChurchSection(languageProvider),

            const SizedBox(height: 16),

            // Transaction details
            _buildTransactionSection(context, languageProvider),

            const SizedBox(height: 16),

            // Actions
            _buildActionButtons(context, languageProvider, isCompleted, isPending),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// Builds status banner (success or pending)
  Widget _buildStatusBanner(LanguageProvider lang, bool isCompleted, bool isPending) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isPending
            ? const Color(0xFFFF9800)
            : const Color(0xFF125777),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPending ? Icons.pending : Icons.check_circle,
              size: 50,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            lang.translate(isPending ? 'payment_pending' : 'thank_you'),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lang.translate(
              isPending ? 'complete_payment_message' : 'contribution_makes_difference',
            ),
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Builds amount section
  Widget _buildAmountSection(LanguageProvider lang) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            lang.translate('contribution_amount'),
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _formatCurrency(amount),
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w700,
              color: Color(0xFF125777),
            ),
          ),
          if (netAmount != null && commissionAmount != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildAmountRow(
                    lang.translate('amount_to_church'),
                    netAmount!,
                    const Color(0xFF125777),
                  ),
                  const SizedBox(height: 8),
                  _buildAmountRow(
                    lang.translate('platform_fee'),
                    commissionAmount!,
                    Colors.grey[700]!,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds amount breakdown row
  Widget _buildAmountRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
        Text(
          _formatCurrency(amount),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  /// Builds quest information section
  Widget _buildQuestSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getTypeColor(questType).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getTypeIcon(questType),
                  color: _getTypeColor(questType),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      questType.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        color: _getTypeColor(questType),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      questTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            questDescription,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds church information section
  Widget _buildChurchSection(LanguageProvider lang) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF125777).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.church,
              color: Color(0xFF125777),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.translate('beneficiary'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  churchName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      churchLocation,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds transaction details section
  Widget _buildTransactionSection(BuildContext context, LanguageProvider lang) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.translate('transaction_details'),
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(lang.translate('date_time'), _formatDate(date)),
          _buildDetailRow(lang.translate('status'), _getStatusLabel(status, lang), isStatus: true),
          if (paymentMethod != null)
            _buildDetailRow(lang.translate('payment_method'), paymentMethod!),
          _buildDetailRow(
            lang.translate('transaction_id'),
            transactionId,
            isCopyable: true,
            context: context,
            lang: lang,
          ),
          _buildDetailRow(
            lang.translate('contribution_id'),
            contributionId,
            isCopyable: true,
            context: context,
            lang: lang,
          ),
        ],
      ),
    );
  }

  /// Builds detail row
  Widget _buildDetailRow(
    String label,
    String value, {
    bool isStatus = false,
    bool isCopyable = false,
    BuildContext? context,
    LanguageProvider? lang,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isStatus
                          ? _getStatusColor(status)
                          : Colors.black87,
                      fontFamily: isCopyable ? 'monospace' : null,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                if (isCopyable) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context!).showSnackBar(
                        SnackBar(
                          content: Text(lang?.translate('copied_to_clipboard') ?? 'Copied to clipboard'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Icon(
                      Icons.copy,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds action buttons
  Widget _buildActionButtons(BuildContext context, LanguageProvider lang, bool isCompleted, bool isPending) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Only show download receipt button if payment is completed
          if (isCompleted)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _downloadReceipt(context, lang);
                },
                icon: const Icon(Icons.download),
                label: Text(lang.translate('download_receipt')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF125777),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          if (isCompleted) const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                _contactSupport(context, lang);
              },
              icon: const Icon(Icons.help_outline),
              label: Text(lang.translate('contact_support')),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF125777),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: const BorderSide(
                  color: Color(0xFF125777),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Helper methods

  /// Get translated status label
  String _getStatusLabel(String status, LanguageProvider lang) {
    switch (status.toLowerCase()) {
      case 'completed':
        return lang.translate('completed').toUpperCase();
      case 'pending':
        return lang.translate('pending').toUpperCase();
      case 'failed':
        return lang.translate('failed').toUpperCase();
      default:
        return status.toUpperCase();
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return const Color(0xFF125777);
      case 'pending':
        return const Color(0xFFFF9800);
      case 'failed':
        return const Color(0xFFF44336);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'fundraising':
        return const Color(0xFF125777);
      case 'mission':
        return const Color(0xFF3bbec7);
      case 'event':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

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

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      symbol: 'FCFA ',
      decimalDigits: 0,
      customPattern: '#,##0 \u00A4',
    );
    return formatter.format(amount);
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMMM d, y • h:mm a').format(date);
  }

  void _shareContribution(BuildContext context, LanguageProvider lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(lang.translate('share_feature_coming_soon'))),
    );
  }

  void _downloadReceipt(BuildContext context, LanguageProvider lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(lang.translate('downloading_receipt'))),
    );
  }

  void _contactSupport(BuildContext context, LanguageProvider lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(lang.translate('opening_support_chat'))),
    );
  }
}
