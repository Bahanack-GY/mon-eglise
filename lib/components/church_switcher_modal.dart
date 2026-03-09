import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

/// Church Switcher Modal
/// A modal bottom sheet for switching between followed churches
class ChurchSwitcherModal extends StatelessWidget {
  final String currentChurchName;

  const ChurchSwitcherModal({
    super.key,
    required this.currentChurchName,
  });

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    // TODO: In a real app, fetch this from API/database
    final followedChurches = _getFollowedChurches();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey[200]!,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.swap_horiz,
                  color: const Color(0xFF125777),
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        languageProvider.translate('my_churches'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${followedChurches.length} ${languageProvider.translate('followed_churches').toLowerCase()}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  color: Colors.grey[600],
                ),
              ],
            ),
          ),

          // Churches List
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: followedChurches.length,
              itemBuilder: (context, index) {
                final church = followedChurches[index];
                final isCurrent = church['name'] == currentChurchName;

                return _buildChurchTile(
                  context,
                  church,
                  isCurrent,
                  languageProvider,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChurchTile(
    BuildContext context,
    Map<String, dynamic> church,
    bool isCurrent,
    LanguageProvider lang,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isCurrent
            ? null
            : () {
                // Close the modal
                Navigator.pop(context);

                // TODO: In a real app, call API to switch active church
                // await ApiService().setActiveChurch(churchId);

                // Show success message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${lang.translate('switched_to')} ${church['name']}',
                    ),
                    backgroundColor: const Color(0xFF125777),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );

                // Navigate to home page to show new church content
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
        splashColor: const Color(0xFF125777).withValues(alpha: 0.1),
        highlightColor: const Color(0xFF125777).withValues(alpha: 0.05),
        child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isCurrent ? const Color(0xFF125777).withValues(alpha: 0.05) : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isCurrent ? const Color(0xFF125777) : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            // Church Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isCurrent
                    ? const Color(0xFF125777).withValues(alpha: 0.15)
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.church,
                color: isCurrent ? const Color(0xFF125777) : Colors.grey[600],
                size: 28,
              ),
            ),

            const SizedBox(width: 16),

            // Church Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    church['name'] as String,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                      color: isCurrent ? const Color(0xFF125777) : Colors.black87,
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
                      Expanded(
                        child: Text(
                          church['location'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (church['memberCount'] != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.people,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${church['memberCount']}+ ${lang.translate('members')}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Current/Active Indicator
            if (isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      lang.translate('active').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'TAP TO SWITCH',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[500],
                  letterSpacing: 0.5,
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFollowedChurches() {
    // TODO: Replace with actual API call
    return [
      {
        'name': 'New Life Fellowship',
        'location': 'Commercial Avenue, Bamenda',
        'address': '10 Hope Street, Bamenda, Cameroon',
        'phone': '+237 671 234 567',
        'email': 'contact@newlife.cm',
        'memberCount': 1,
      },
      {
        'name': 'Grace Community Church',
        'location': 'New York, NY',
        'address': '123 Main Street, New York, NY 10001',
        'phone': '+1 (212) 555-0100',
        'email': 'contact@gracechurch.com',
        'memberCount': 500,
      },
      {
        'name': 'Faith Baptist Church',
        'location': 'Brooklyn, NY',
        'address': '456 Church Ave, Brooklyn, NY 11218',
        'phone': '+1 (718) 555-0200',
        'email': 'info@faithbaptist.org',
        'memberCount': 350,
      },
      {
        'name': 'Hope Christian Center',
        'location': 'Queens, NY',
        'address': '789 Hope St, Queens, NY 11373',
        'phone': '+1 (718) 555-0300',
        'email': 'welcome@hopechristian.com',
        'memberCount': 280,
      },
    ];
  }
}
