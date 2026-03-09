import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../components/contribution_history_card.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/api_service.dart';
import 'contribution_details_page.dart';

class MyContributionsPage extends StatefulWidget {
  const MyContributionsPage({super.key});

  @override
  State<MyContributionsPage> createState() => _MyContributionsPageState();
}

class _MyContributionsPageState extends State<MyContributionsPage>
    with AutomaticKeepAliveClientMixin {
  String _selectedFilter = 'all'; // all, completed, pending
  List<Map<String, dynamic>> _allContributions = [];
  bool _isLoading = true;
  bool _hasLoadedData = false;
  double _totalGiven = 0.0;
  int _totalContributions = 0;

  @override
  bool get wantKeepAlive => true; // Keep this widget alive

  @override
  void initState() {
    super.initState();
    if (!_hasLoadedData) {
      _loadContributions();
    }

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   _showTutorial();
    // });
  }

  // void _showTutorial() {
  //   final languageProvider = Provider.of<LanguageProvider>(
  //     context,
  //     listen: false,
  //   );
  //   TutorialService().showContributionsTour(
  //     context: context,
  //     statsKey: _statsKey,
  //     languageProvider: languageProvider,
  //   );
  // }

  /// Load contributions from backend
  Future<void> _loadContributions() async {
    try {
      // Check if widget is still mounted before setting state
      if (!mounted) return;

      setState(() {
        _isLoading = true;
      });

      // Fetch donations from backend
      final response = await ApiService().get('/donations/my-donations');

      // Check if widget is still mounted after async operation
      if (!mounted) return;

      if (response['success']) {
        final donations = response['data'] as List<dynamic>;

        // Transform donations to match UI format
        final List<Map<String, dynamic>> contributions = [];
        double total = 0.0;

        for (var donation in donations) {
          final campaign = donation['campaign'];
          final amount = double.parse(donation['amount'].toString());
          total += amount;

          // Get transaction for this donation
          final transactionResponse = await ApiService().get(
            '/transactions/donation/${donation['id']}',
          );

          // Check if widget is still mounted after async operation
          if (!mounted) return;

          Map<String, dynamic>? transaction;
          if (transactionResponse['success'] &&
              transactionResponse['data'] != null) {
            transaction = transactionResponse['data'];
          }

          contributions.add({
            'id': donation['id'],
            'amount': amount,
            'date': DateTime.parse(donation['createdAt']),
            'questTitle': campaign['title'] ?? 'Untitled Campaign',
            'questDescription': campaign['description'] ?? '',
            'churchName': campaign['church']?['name'] ?? 'Unknown Church',
            'churchLocation': campaign['church']?['location'] ?? '',
            'questType':
                campaign['type']?.toString().toLowerCase() ?? 'fundraising',
            'status':
                transaction?['status']?.toString().toLowerCase() ?? 'pending',
            'transactionId': transaction?['id'] ?? '',
            'paymentMethod': transaction?['provider'] ?? '',
            'commissionAmount': transaction != null
                ? double.parse(transaction['commissionAmount'].toString())
                : 0.0,
            'netAmount': transaction != null
                ? double.parse(transaction['churchNetAmount'].toString())
                : amount,
            'message': donation['message'],
            'isAnonymous': donation['isAnonymous'] ?? false,
          });
        }

        // Check if widget is still mounted before updating state
        if (!mounted) return;

        setState(() {
          _allContributions = contributions;
          _totalGiven = total;
          _totalContributions = contributions.length;
          _isLoading = false;
          _hasLoadedData = true;
        });
      } else {
        // Check if widget is still mounted before updating state
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _hasLoadedData = true;
        });
      }
    } catch (e) {
      debugPrint('Error loading contributions: $e');

      // Check if widget is still mounted before updating state
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _hasLoadedData = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0D1B2A)
            : const Color(0xFFF8F9FA),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 220,
            floating: false,
            pinned: true,
            backgroundColor: isDark
                ? const Color(0xFF1B263B)
                : const Color(0xFF125777),
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                // Calculate if the app bar is collapsed
                final isCollapsed =
                    constraints.maxHeight <= kToolbarHeight + 50;

                return FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
                  title: AnimatedOpacity(
                    opacity: isCollapsed ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      languageProvider.translate('my_contributions'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  background: Container(
                    color: isDark
                        ? const Color(0xFF1B263B)
                        : const Color(0xFF125777),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 60),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [_buildStatsRow(languageProvider)],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Filter chips
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              child: Row(
                children: [
                  _buildFilterChip(languageProvider.translate('all'), 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    languageProvider.translate('completed'),
                    'completed',
                  ),
                  const SizedBox(width: 8),
                  _buildFilterChip(
                    languageProvider.translate('pending'),
                    'pending',
                  ),
                ],
              ),
            ),
          ),

          // Contributions list
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final contribution = _getFilteredContributions()[index];
              return ContributionHistoryCard(
                contributionId: contribution['id'],
                amount: contribution['amount'],
                date: contribution['date'],
                questTitle: contribution['questTitle'],
                churchName: contribution['churchName'],
                questType: contribution['questType'],
                status: contribution['status'],
                transactionId: contribution['transactionId'],
                onTap: () {
                  _navigateToDetails(context, contribution);
                },
              );
            }, childCount: _getFilteredContributions().length),
          ),

          // Empty state
          if (_getFilteredContributions().isEmpty)
            SliverFillRemaining(child: _buildEmptyState()),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }

  /// Builds statistics row
  Widget _buildStatsRow(LanguageProvider languageProvider) {
    return Row(
      // key: _statsKey,
      children: [
        Expanded(
          child: _buildStatCard(
            label: languageProvider.translate('total_given'),
            value: _totalGiven.toStringAsFixed(0),
            unit: 'FCFA',
            icon: Icons.volunteer_activism_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            label: languageProvider.translate('contributions'),
            value: _totalContributions.toString(),
            unit: '',
            icon: Icons.receipt_long_outlined,
          ),
        ),
      ],
    );
  }

  /// Builds individual stat card
  Widget _buildStatCard({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.0,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    unit,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.8,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.95),
              letterSpacing: -0.2,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Builds filter chip
  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDark = themeProvider.isDarkMode(context);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = value;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF125777)
                : (isDark ? const Color(0xFF1B263B) : Colors.grey[100]),
            borderRadius: BorderRadius.circular(12),
            border: isSelected
                ? null
                : Border.all(
                    color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                    width: 1,
                  ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.grey[300] : Colors.grey[800]),
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds empty state
  Widget _buildEmptyState() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final isDark = themeProvider.isDarkMode(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 80,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            languageProvider.translate('no_contributions_yet'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            languageProvider.translate('start_making_difference'),
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  /// Gets filtered contributions based on selected filter
  List<Map<String, dynamic>> _getFilteredContributions() {
    if (_selectedFilter == 'all') {
      return _allContributions;
    }
    return _allContributions
        .where((c) => c['status'] == _selectedFilter)
        .toList();
  }

  /// Navigates to contribution details page
  void _navigateToDetails(
    BuildContext context,
    Map<String, dynamic> contribution,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContributionDetailsPage(
          contributionId: contribution['id'],
          amount: contribution['amount'],
          date: contribution['date'],
          questTitle: contribution['questTitle'],
          questDescription: contribution['questDescription'],
          churchName: contribution['churchName'],
          churchLocation: contribution['churchLocation'],
          questType: contribution['questType'],
          status: contribution['status'],
          transactionId: contribution['transactionId'],
          paymentMethod: contribution['paymentMethod'],
          commissionAmount: contribution['commissionAmount'],
          netAmount: contribution['netAmount'],
        ),
      ),
    );
  }
}
