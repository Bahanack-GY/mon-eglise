import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../utils/error_handler.dart';
import 'payment_status_page.dart';

class QuestDetailPage extends StatefulWidget {
  final Map<String, dynamic> quest;

  const QuestDetailPage({super.key, required this.quest});

  @override
  State<QuestDetailPage> createState() => _QuestDetailPageState();
}

class _QuestDetailPageState extends State<QuestDetailPage> {
  late Map<String, dynamic> _quest;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _quest = Map<String, dynamic>.from(widget.quest);
  }

  /// Reload quest data from backend
  Future<void> _reloadQuestData() async {
    try {
      final campaignId = _quest['id'];
      if (campaignId == null) return;

      final response = await ApiService().get('/campaigns/$campaignId');
      if (response['success'] && response['data'] != null) {
        // Get donation stats to update contributors count
        final statsResponse = await ApiService().get(
          '/donations/campaign/$campaignId/stats',
        );

        if (!mounted) return;

        setState(() {
          _quest = response['data'];
          if (statsResponse['success'] && statsResponse['data'] != null) {
            _quest['contributorsCount'] =
                statsResponse['data']['contributors'] ?? 0;
          }
        });
      }
    } catch (e) {
      debugPrint('Error reloading quest data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    final churchName = _quest['church']?['name'] ?? '';
    final questReason =
        _quest['reason']?.toString() ?? _quest['description']?.toString() ?? '';
    final contributorsCount = _quest['contributorsCount'] ?? 0;

    // Safely parse amounts
    final goalAmount = _quest['goalAmount'];
    final currentAmount = _quest['currentAmount'];

    double targetAmount = 0;
    double raisedAmount = 0;

    if (goalAmount != null) {
      if (goalAmount is num) {
        targetAmount = goalAmount.toDouble();
      } else {
        targetAmount = double.tryParse(goalAmount.toString()) ?? 0;
      }
    }

    if (currentAmount != null) {
      if (currentAmount is num) {
        raisedAmount = currentAmount.toDouble();
      } else {
        raisedAmount = double.tryParse(currentAmount.toString()) ?? 0;
      }
    }

    final progress = targetAmount > 0 ? raisedAmount / targetAmount : 0.0;
    final progressPercentage = (progress * 100).toStringAsFixed(0);
    final remainingAmount = targetAmount - raisedAmount;

    // Parse dates
    final startDate = _quest['startDate'] != null
        ? DateTime.tryParse(_quest['startDate'].toString())
        : null;
    final endDate = _quest['endDate'] != null
        ? DateTime.tryParse(_quest['endDate'].toString())
        : null;

    int? daysLeft;
    if (endDate != null) {
      final now = DateTime.now();
      daysLeft = endDate.difference(now).inDays;
    }

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // App Bar with Gradient
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: const Color(0xFF125777),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Solid Background
                  Container(
                    decoration: const BoxDecoration(color: Color(0xFF125777)),
                  ),
                  // Content
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Church badge
                          if (churchName.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.church,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    churchName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          // Progress percentage
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.trending_up,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$progressPercentage% ${languageProvider.translate('completed')}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    _quest['title'] ?? 'Quest',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : Colors.black87,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Quest Reason with icon
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF125777).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF125777).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.emoji_events,
                          color: Color(0xFF125777),
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            questReason,
                            style: TextStyle(
                              fontSize: 15,
                              color: isDark
                                  ? Colors.grey[300]
                                  : Colors.grey[700],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stats Cards Row
                  Row(
                    children: [
                      // Raised Amount Card
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1B263B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                languageProvider.translate('raised'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.grey[500]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                raisedAmount.toStringAsFixed(0),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              Text(
                                'FCFA',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Contributors Card
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1B263B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                languageProvider.translate('contributors'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.grey[500]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.people,
                                    color: Color(0xFF125777),
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$contributorsCount',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF125777),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Goal and Progress Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1B263B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${languageProvider.translate('goal')}: ${targetAmount.toStringAsFixed(0)} FCFA',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              '$progressPercentage%',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF125777),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Progress bar
                        Stack(
                          children: [
                            Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.grey[800]
                                    : Colors.grey[200],
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: Container(
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF125777),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (remainingAmount > 0)
                          Text(
                            '${languageProvider.translate('remaining')}: ${remainingAmount.toStringAsFixed(0)} FCFA',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Timeline Section
                  if (startDate != null || endDate != null)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B263B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule,
                                color: Color(0xFF125777),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                languageProvider.translate('timeline'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (startDate != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.play_circle_outline,
                                  size: 18,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${languageProvider.translate('started')}: ${DateFormat('MMM d, y').format(startDate)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.grey[300]
                                        : Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          if (startDate != null && endDate != null)
                            const SizedBox(height: 12),
                          if (endDate != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.flag_outlined,
                                  size: 18,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${languageProvider.translate('ends')}: ${DateFormat('MMM d, y').format(endDate)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.grey[300]
                                        : Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          if (daysLeft != null && daysLeft > 0) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF125777,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$daysLeft ${languageProvider.translate('days_left')}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF125777),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  const SizedBox(height: 120), // Space for bottom button
                ],
              ),
            ),
          ),
        ],
      ),
      // Floating contribute button
      floatingActionButton: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: () {
              _showContributeDialog(context, _quest, isDark);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                color: const Color(0xFF125777),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.favorite, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    Text(
                      languageProvider.translate('contribute_now'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  void _showContributeDialog(
    BuildContext context,
    Map<String, dynamic> quest,
    bool isDark,
  ) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final amountController = TextEditingController();
    final messageController = TextEditingController();
    final phoneController = TextEditingController();

    // Try to get user's saved phone number
    ApiService().getSavedUserData().then((userData) {
      if (userData != null && userData['phone'] != null) {
        phoneController.text = userData['phone'].toString();
      }
    });

    String selectedProvider = 'MTN_MOMO';
    bool isAnonymous = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1B263B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF125777),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.favorite,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  languageProvider.translate('contribute_now'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Campaign title
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF125777).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF125777).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign,
                        color: Color(0xFF125777),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          quest['title'] ?? 'Campaign',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Amount field
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('amount'),
                    hintText: languageProvider.translate('enter_amount'),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.attach_money,
                      color: Color(0xFF125777),
                    ),
                    suffixText: 'FCFA',
                    suffixStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontWeight: FontWeight.w600,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Payment provider dropdown
                DropdownButtonFormField<String>(
                  initialValue: selectedProvider,
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('payment_provider'),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.payment,
                      color: Color(0xFF125777),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                  dropdownColor: isDark
                      ? const Color(0xFF1B263B)
                      : Colors.white,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'MTN_MOMO',
                      child: Text('MTN Mobile Money'),
                    ),
                    DropdownMenuItem(
                      value: 'ORANGE_MONEY',
                      child: Text('Orange Money'),
                    ),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedProvider = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Phone number field
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    labelText: languageProvider.translate('phone_number'),
                    hintText: '+237XXXXXXXXX',
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Icon(
                      Icons.phone,
                      color: Color(0xFF125777),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Message field (optional)
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        '${languageProvider.translate('message')} (${languageProvider.translate('optional')})',
                    hintText: languageProvider.translate(
                      'donation_message_hint',
                    ),
                    hintStyle: TextStyle(
                      color: isDark ? Colors.grey[600] : Colors.grey[400],
                    ),
                    labelStyle: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 50),
                      child: Icon(Icons.message, color: Color(0xFF125777)),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF125777),
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF0D1B2A)
                        : Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 16),

                // Anonymous checkbox
                InkWell(
                  onTap: () {
                    setDialogState(() {
                      isAnonymous = !isAnonymous;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0D1B2A) : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isAnonymous,
                          onChanged: (value) {
                            setDialogState(() {
                              isAnonymous = value ?? false;
                            });
                          },
                          activeColor: const Color(0xFF125777),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                languageProvider.translate(
                                  'donate_anonymously',
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              Text(
                                languageProvider.translate('anonymous_hint'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                languageProvider.translate('cancel'),
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                // Validation
                final amount = amountController.text.trim();
                if (amount.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('please_enter_amount'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final amountValue = double.tryParse(amount);
                if (amountValue == null || amountValue <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('invalid_amount'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final phone = phoneController.text.trim();
                if (phone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        languageProvider.translate('please_enter_phone'),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Capture navigator before closing dialog
                final navigator = Navigator.of(context);

                Navigator.pop(context);

                if (!mounted) return;

                // Show loading
                setState(() {
                  _isLoading = true;
                });

                try {
                  debugPrint('💰 Creating donation...');
                  debugPrint('   Campaign ID: ${quest['id']}');
                  debugPrint('   Amount: $amountValue FCFA');
                  debugPrint('   Provider: $selectedProvider');
                  debugPrint('   Phone: $phone');
                  debugPrint('   Anonymous: $isAnonymous');

                  final donationBody = {
                    'campaignId': quest['id'],
                    'amount': amountValue,
                    'paymentProvider': selectedProvider,
                    'paymentPhone': phone,
                    'isAnonymous': isAnonymous,
                  };

                  // Add message if provided
                  final message = messageController.text.trim();
                  if (message.isNotEmpty) {
                    donationBody['message'] = message;
                    debugPrint('   Message: $message');
                  }

                  final response = await ApiService().post(
                    '/donations',
                    body: donationBody,
                  );

                  debugPrint('📥 Donation Response: $response');

                  if (response['success'] == true) {
                    if (!mounted) return;
                    setState(() {
                      _isLoading = false;
                    });

                    final data = response['data'];

                    // Safely extract transactionId
                    if (data == null) {
                      debugPrint('❌ Error: Response data is null');
                      if (mounted) {
                        ErrorHandler.showApiError(context, {
                          'success': false,
                          'message':
                              'Invalid response from server. Please contact support.',
                        });
                      }
                      return;
                    }

                    final transactionId = data['transactionId'] as String?;

                    if (transactionId == null || transactionId.isEmpty) {
                      debugPrint(
                        '❌ Error: transactionId is null or empty in response',
                      );
                      debugPrint('   Response data: $data');
                      if (mounted) {
                        ErrorHandler.showApiError(context, {
                          'success': false,
                          'message':
                              'Failed to get transaction ID. Please contact support.',
                        });
                      }
                      return;
                    }

                    debugPrint(
                      '✅ Transaction created successfully: $transactionId',
                    );

                    // Navigate to payment status page
                    if (mounted) {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (context) => PaymentStatusPage(
                            transactionId: transactionId,
                            campaignTitle: _quest['title'] ?? 'Campaign',
                            amount: amountValue,
                          ),
                        ),
                      );
                    }
                  } else {
                    debugPrint('❌ Donation failed: ${response['message']}');
                    if (mounted) {
                      ErrorHandler.showApiError(context, response);
                    }
                  }
                } catch (e, stackTrace) {
                  debugPrint('❌ Error making contribution: $e');
                  debugPrint('   Stack trace: $stackTrace');
                  if (mounted) {
                    ErrorHandler.showApiError(context, {
                      'success': false,
                      'message': 'Failed to process donation. ${e.toString()}',
                    });
                  }
                } finally {
                  if (mounted) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF125777),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    languageProvider.translate('contribute'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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
}
