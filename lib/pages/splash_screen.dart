import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../config/routes.dart';

/// Splash Screen
/// Displays the app logo while checking authentication status
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  Timer? _verseTimer;
  int _currentVerseIndex = 0;

  // Get bible verses based on language
  List<Map<String, String>> _getBibleVerses(String language) {
    if (language == 'fr') {
      return [
        {'text': 'Donnez, et il vous sera donné.', 'reference': 'Luc 6:38'},
        {
          'text': 'Dieu aime celui qui donne avec joie.',
          'reference': '2 Corinthiens 9:7',
        },
        {
          'text': 'Qui est bon pour les pauvres prête à l\'Éternel.',
          'reference': 'Proverbes 19:17',
        },
        {
          'text': 'N\'oubliez pas de faire du bien et de partager.',
          'reference': 'Hébreux 13:16',
        },
        {
          'text': 'L\'homme généreux sera comblé.',
          'reference': 'Proverbes 11:25',
        },
        {
          'text': 'Partagez avec les saints dans le besoin.',
          'reference': 'Romains 12:13',
        },
        {
          'text': 'Il y a plus de bonheur à donner qu\'à recevoir.',
          'reference': 'Actes 20:35',
        },
        {
          'text': 'Soyez généreux et prêts à partager.',
          'reference': '1 Timothée 6:18',
        },
        {
          'text': 'Si quelqu\'un voit son frère dans le besoin.',
          'reference': '1 Jean 3:17',
        },
        {
          'text': 'Vendez ce que vous possédez et donnez-le en aumône.',
          'reference': 'Luc 12:33',
        },
      ];
    } else {
      return [
        {
          'text': 'Give, and it will be given to you.',
          'reference': 'Luke 6:38',
        },
        {
          'text': 'God loves a cheerful giver.',
          'reference': '2 Corinthians 9:7',
        },
        {
          'text': 'Whoever is kind to the poor lends to the Lord.',
          'reference': 'Proverbs 19:17',
        },
        {
          'text': 'Do not forget to do good and to share.',
          'reference': 'Hebrews 13:16',
        },
        {
          'text': 'A generous person will prosper.',
          'reference': 'Proverbs 11:25',
        },
        {
          'text': 'Share with the Lord\'s people who are in need.',
          'reference': 'Romans 12:13',
        },
        {
          'text': 'It is more blessed to give than to receive.',
          'reference': 'Acts 20:35',
        },
        {
          'text': 'Be generous and willing to share.',
          'reference': '1 Timothy 6:18',
        },
        {
          'text':
              'If anyone has material possessions and sees a brother in need.',
          'reference': '1 John 3:17',
        },
        {
          'text': 'Sell your possessions and give to the poor.',
          'reference': 'Luke 12:33',
        },
      ];
    }
  }

  @override
  void initState() {
    super.initState();

    // Initialize animations
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    // Start animation
    _animationController.forward();

    // Start verse rotation timer
    _startVerseTimer();

    // Check authentication and navigate after the first frame is rendered
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndNavigate();
    });
  }

  void _startVerseTimer() {
    _verseTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        final verses = _getBibleVerses(languageProvider.currentLanguage);
        setState(() {
          _currentVerseIndex = (_currentVerseIndex + 1) % verses.length;
        });
      }
    });
  }

  Future<void> _checkAuthAndNavigate() async {
    // Get AuthProvider
    final authProvider = context.read<AuthProvider>();

    debugPrint('🚀 Splash: Starting auth initialization...');

    // Initialize authentication state
    await authProvider.init();

    debugPrint(
      '🚀 Splash: Auth initialized. isAuthenticated=${authProvider.isAuthenticated}',
    );
    debugPrint('🚀 Splash: User data: ${authProvider.user}');

    // Check if user has seen onboarding
    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool('seen_onboarding') ?? false;

    if (!seenOnboarding) {
      debugPrint('🚀 Splash: User has NOT seen onboarding, navigating there.');
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.onboarding);
      return;
    }

    // Wait for animation to complete
    await Future.delayed(const Duration(milliseconds: 1500));

    // Navigate based on authentication state
    if (authProvider.isAuthenticated) {
      debugPrint(' Splash: User authenticated, checking role...');

      // Check if user is admin (CHURCH_ADMIN or SUPER_ADMIN)
      if (authProvider.isAdmin()) {
        debugPrint(' Splash: User is admin, navigating to admin WebView');
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, AppRoutes.adminWebView);
      } else {
        debugPrint(' Splash: User is regular user, checking subscriptions...');

        // Regular USER - check if they have subscriptions
        final subscriptions = await authProvider.getUserSubscriptions();

        debugPrint(' Splash: Found ${subscriptions.length} subscriptions');

        if (!mounted) return;

        if (subscriptions.isEmpty) {
          debugPrint(' Splash: No subscriptions, navigating to church search');
          // No subscriptions, navigate to church search
          Navigator.pushReplacementNamed(context, AppRoutes.churchSearch);
        } else {
          debugPrint(' Splash: Has subscriptions, navigating to home');
          // Has subscriptions, navigate to home
          Navigator.pushReplacementNamed(context, AppRoutes.home);
        }
      }
    } else {
      debugPrint('🚀 Splash: User NOT authenticated, navigating to login');
      // User is not logged in, navigate to login
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _verseTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1B2A) : Colors.white,
      body: Container(
        color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
        child: Center(
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo
                      Container(
                        width: 200,
                        height: 200,
                        padding: const EdgeInsets.all(20),
                        child: Image.asset(
                          'assets/logochurch.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 40),

                      // App Name
                      Text(
                        'MyChurch',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF125777),
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Tagline
                      Text(
                        'Connecting Faith Communities',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Bible verse display
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          transitionBuilder:
                              (Widget child, Animation<double> animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              },
                          child: _buildVerseWidget(isDark, languageProvider),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildVerseWidget(bool isDark, LanguageProvider languageProvider) {
    final verses = _getBibleVerses(languageProvider.currentLanguage);
    final verse = verses[_currentVerseIndex];
    return Container(
      key: ValueKey<int>(_currentVerseIndex),
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '"${verse['text']}"',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w300,
              fontStyle: FontStyle.italic,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '- ${verse['reference']}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              fontStyle: FontStyle.italic,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
