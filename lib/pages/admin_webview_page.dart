import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../services/secure_storage_service.dart';
import '../config/routes.dart';
import '../main.dart'; // Import for navigatorKey

/// Admin WebView Page
/// Displays the admin dashboard in a WebView for CHURCH_ADMIN and SUPER_ADMIN users
class AdminWebViewPage extends StatefulWidget {
  const AdminWebViewPage({super.key});

  @override
  State<AdminWebViewPage> createState() => _AdminWebViewPageState();
}

class _AdminWebViewPageState extends State<AdminWebViewPage> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String? _errorMessage;
  final String _adminUrl = 'https://mychurchadmin.evols.online/';
  bool _tokensInjected = false; // Flag to prevent multiple injections
  bool _loginFormFilled = false; // Flag to prevent multiple form fills

  @override
  void initState() {
    super.initState();
    // Safety check: Ensure only admins can access this page
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUserRole();
    });
    _initializeWebView();
  }

  /// Safety check: Redirect non-admin users away from admin WebView
  void _checkUserRole() {
    final authProvider = context.read<AuthProvider>();

    // If user is not authenticated or is a regular user, redirect
    if (!authProvider.isAuthenticated || !authProvider.isAdmin()) {
      debugPrint('Non-admin user or not authenticated, redirecting...');
      debugPrint('isAuthenticated: ${authProvider.isAuthenticated}');
      debugPrint('isAdmin: ${authProvider.isAdmin()}');
      debugPrint('User role: ${authProvider.getUserRole()}');

      // Redirect to appropriate page
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          if (authProvider.isAuthenticated) {
            // Regular user - go to home
            Navigator.pushReplacementNamed(context, AppRoutes.home);
          } else {
            // Not authenticated - go to login
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          }
        }
      });
    }
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'FlutterErrorHandler',
        onMessageReceived: (JavaScriptMessage message) {
          // Handle errors from the web app
          final errorData = jsonDecode(message.message) as Map<String, dynamic>;
          final errorType = errorData['type'] as String?;
          final errorMessage = errorData['message'] as String?;
          final statusCode = errorData['statusCode'] as int?;

          debugPrint(
            '🌐 WebView Error: type=$errorType, message=$errorMessage, statusCode=$statusCode',
          );

          if (statusCode == 403) {
            setState(() {
              _errorMessage =
                  errorMessage ??
                  'Access denied. Please check your permissions.';
            });
          } else if (statusCode == 401) {
            // Token might be expired, try to refresh
            debugPrint('⚠️ WebView: Token expired, attempting refresh...');
            _refreshTokensInWebView();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            // Reset login form filled flag when navigating to a new page
            // This allows re-attempting if user navigates back to login
            if (url.contains('/login') ||
                url.endsWith('/') ||
                url.contains('login')) {
              _loginFormFilled = false;
            }

            setState(() {
              _isLoading = true;
              _errorMessage = null;
            });
          },
          onPageFinished: (String url) {
            // Inject authentication tokens into WebView's localStorage (only once)
            if (!_tokensInjected) {
              _injectAuthTokens();
            }

            // Check if we're on the login page and auto-fill the form
            _checkAndAutoFillLoginForm(url);

            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('❌ WebView Resource Error: ${error.description}');
            debugPrint('   Error code: ${error.errorCode}');
            debugPrint('   Error type: ${error.errorType}');

            // Check if it's a 403 error
            if (error.errorCode == 403 ||
                error.description.toLowerCase().contains('forbidden') ||
                error.description.toLowerCase().contains('403')) {
              setState(() {
                _isLoading = false;
                _errorMessage =
                    'Access denied (403). Please check your admin permissions.';
              });
            } else {
              setState(() {
                _isLoading = false;
                _errorMessage = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_adminUrl));
  }

  /// Inject authentication tokens into WebView's localStorage
  /// This allows the admin dashboard to use the tokens from the mobile app
  Future<void> _injectAuthTokens() async {
    if (_tokensInjected) {
      debugPrint('🔐 Tokens already injected, skipping...');
      return;
    }

    try {
      final authProvider = context.read<AuthProvider>();
      final accessToken = authProvider.accessToken;
      final user = authProvider.user;

      debugPrint('🔐 Injecting auth tokens into WebView...');
      debugPrint('🔐 Access token exists: ${accessToken != null}');
      debugPrint('🔐 User exists: ${user != null}');
      if (user != null) {
        debugPrint('🔐 User role: ${user['role']}');
      }

      if (accessToken != null && user != null) {
        // Get refresh token from secure storage
        final storage = SecureStorageService();
        final refreshToken = await storage.getRefreshToken() ?? '';

        // Convert user data to JSON string, properly escaped
        final userJson = jsonEncode(user);
        final escapedUserJson = userJson
            .replaceAll('\\', '\\\\')
            .replaceAll("'", "\\'")
            .replaceAll('\$', '\\\$')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r');
        final escapedAccessToken = accessToken
            .replaceAll("'", "\\'")
            .replaceAll('\\', '\\\\')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r');
        final escapedRefreshToken = refreshToken
            .replaceAll("'", "\\'")
            .replaceAll('\\', '\\\\')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r');

        // Inject tokens and set up error handler
        await _controller.runJavaScript('''
          (function() {
            try {
              // Check if tokens are already set to avoid reload loop
              const existingToken = localStorage.getItem('auth_token');
              if (existingToken && existingToken === '$escapedAccessToken') {
                console.log('[Flutter] Auth tokens already set, skipping injection');
                return;
              }
              
              // Set tokens in localStorage
              localStorage.setItem('auth_token', '$escapedAccessToken');
              if ('$escapedRefreshToken' && '$escapedRefreshToken' !== 'null' && '$escapedRefreshToken' !== '') {
                localStorage.setItem('refresh_token', '$escapedRefreshToken');
              }
              localStorage.setItem('user', '$escapedUserJson');
              console.log('[Flutter] Auth tokens and user data injected into WebView');
              
              // Set up global error handler to catch API errors
              if (typeof window !== 'undefined') {
                // Intercept fetch requests to catch 403 errors
                const originalFetch = window.fetch;
                window.fetch = function(...args) {
                  return originalFetch.apply(this, args)
                    .then(response => {
                      if (response.status === 403) {
                        console.error('[Flutter] 403 Forbidden error detected');
                        if (typeof FlutterErrorHandler !== 'undefined' && FlutterErrorHandler.postMessage) {
                          FlutterErrorHandler.postMessage(JSON.stringify({
                            type: 'api_error',
                            statusCode: 403,
                            message: 'Access denied. Please check your admin permissions.'
                          }));
                        }
                      } else if (response.status === 401) {
                        console.error('[Flutter] 401 Unauthorized error detected');
                        if (typeof FlutterErrorHandler !== 'undefined' && FlutterErrorHandler.postMessage) {
                          FlutterErrorHandler.postMessage(JSON.stringify({
                            type: 'api_error',
                            statusCode: 401,
                            message: 'Session expired. Please refresh.'
                          }));
                        }
                      }
                      return response;
                    })
                    .catch(error => {
                      console.error('[Flutter] Fetch error:', error);
                      return Promise.reject(error);
                    });
                };
                
                // Also intercept XMLHttpRequest
                const originalXHROpen = XMLHttpRequest.prototype.open;
                const originalXHRSend = XMLHttpRequest.prototype.send;
                XMLHttpRequest.prototype.open = function(method, url, ...args) {
                  this._url = url;
                  return originalXHROpen.apply(this, [method, url, ...args]);
                };
                XMLHttpRequest.prototype.send = function(...args) {
                  this.addEventListener('load', function() {
                    if (this.status === 403) {
                      console.error('[Flutter] 403 Forbidden error detected in XHR');
                      if (typeof FlutterErrorHandler !== 'undefined' && FlutterErrorHandler.postMessage) {
                        FlutterErrorHandler.postMessage(JSON.stringify({
                          type: 'api_error',
                          statusCode: 403,
                          message: 'Access denied. Please check your admin permissions.'
                        }));
                      }
                    } else if (this.status === 401) {
                      console.error('[Flutter] 401 Unauthorized error detected in XHR');
                      if (typeof FlutterErrorHandler !== 'undefined' && FlutterErrorHandler.postMessage) {
                        FlutterErrorHandler.postMessage(JSON.stringify({
                          type: 'api_error',
                          statusCode: 401,
                          message: 'Session expired. Please refresh.'
                        }));
                      }
                    }
                  });
                  return originalXHRSend.apply(this, args);
                };
              }
              
              // Only reload if we're on login page and tokens weren't already set
              const currentPath = window.location.pathname;
              if ((currentPath === '/' || currentPath === '/login') && !existingToken) {
                // Small delay to ensure localStorage is set before any auth checks
                setTimeout(function() {
                  console.log('[Flutter] Reloading page after token injection');
                  window.location.reload();
                }, 500);
              }
            } catch (e) {
              console.error('[Flutter] Error injecting auth tokens:', e);
            }
          })();
        ''');

        _tokensInjected = true;
        debugPrint('✅ Tokens injected successfully');
      } else {
        debugPrint('❌ Cannot inject tokens: accessToken or user is null');
        setState(() {
          _errorMessage =
              'Authentication tokens are missing. Please log in again.';
        });
      }
    } catch (e) {
      debugPrint('❌ Error injecting auth tokens: $e');
      setState(() {
        _errorMessage = 'Failed to inject authentication tokens: $e';
      });
    }
  }

  /// Check if we're on the login page and auto-fill the form
  Future<void> _checkAndAutoFillLoginForm(String url) async {
    // Check if URL contains login path
    final isLoginPage =
        url.contains('/login') || url.endsWith('/') || url.contains('login');

    if (isLoginPage && !_loginFormFilled) {
      debugPrint('🔐 Detected login page, attempting to auto-fill form...');

      // Wait a bit for the page to fully render, then try multiple times
      for (int attempt = 1; attempt <= 3; attempt++) {
        await Future.delayed(Duration(milliseconds: 1000 * attempt));

        debugPrint('🔐 Attempting to auto-fill form (attempt $attempt/3)...');
        await _autoFillAndSubmitLoginForm();

        // Mark as attempted after first try
        if (attempt == 1) {
          _loginFormFilled = true;
        }
      }
    }
  }

  /// Auto-fill the admin login form and submit it
  Future<void> _autoFillAndSubmitLoginForm() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.user;

      if (user == null) {
        debugPrint('❌ Cannot auto-fill: user is null');
        return;
      }

      final userEmail = user['email'] as String?;

      if (userEmail == null || userEmail.isEmpty) {
        debugPrint('❌ Cannot auto-fill: user email is null or empty');
        return;
      }

      debugPrint('🔐 Auto-filling login form with email: $userEmail');

      // Escape email for JavaScript
      final escapedEmail = userEmail
          .replaceAll("'", "\\'")
          .replaceAll('\\', '\\\\')
          .replaceAll('\n', '\\n')
          .replaceAll('\r', '\\r');

      await _controller.runJavaScript('''
        (function() {
          try {
            console.log('[Flutter] Attempting to auto-fill login form...');
            
            // Try multiple common selectors for email/username field
            const emailSelectors = [
              'input[type="email"]',
              'input[name="email"]',
              'input[id="email"]',
              'input[placeholder*="email" i]',
              'input[placeholder*="Email" i]',
              'input[placeholder*="e-mail" i]',
              'input[placeholder*="E-mail" i]',
              'input[type="text"][name*="email" i]',
              'input[type="text"][id*="email" i]',
              'input[type="text"][placeholder*="email" i]'
            ];
            
            let emailField = null;
            for (const selector of emailSelectors) {
              emailField = document.querySelector(selector);
              if (emailField) {
                console.log('[Flutter] Found email field with selector:', selector);
                break;
              }
            }
            
            if (emailField) {
              // Set email value
              emailField.value = '$escapedEmail';
              
              // Trigger input events to ensure React/Vue forms detect the change
              emailField.dispatchEvent(new Event('input', { bubbles: true }));
              emailField.dispatchEvent(new Event('change', { bubbles: true }));
              emailField.dispatchEvent(new Event('blur', { bubbles: true }));
              
              console.log('[Flutter] Email field filled');
            } else {
              console.warn('[Flutter] Email field not found');
            }
            
            // Try to find password field (we'll leave it empty or try to find it)
            const passwordSelectors = [
              'input[type="password"]',
              'input[name="password"]',
              'input[id="password"]',
              'input[placeholder*="password" i]',
              'input[placeholder*="Password" i]',
              'input[placeholder*="mot de passe" i]',
              'input[placeholder*="Mot de passe" i]'
            ];
            
            let passwordField = null;
            for (const selector of passwordSelectors) {
              passwordField = document.querySelector(selector);
              if (passwordField) {
                console.log('[Flutter] Found password field with selector:', selector);
                break;
              }
            }
            
            // Note: We don't have the password, so we'll skip filling it
            // The form might work with tokens, or user might need to enter password manually
            
            // Try to find and click the submit button
            // Look for button with text containing "seconnecter", "connecter", "login", "submit", etc.
            const submitButtonSelectors = [
              'button[type="submit"]',
              'button:contains("seconnecter")',
              'button:contains("Seconnecter")',
              'button:contains("SE CONNECTER")',
              'button:contains("Se connecter")',
              'button:contains("tableau de bord")',
              'button:contains("Tableau de bord")',
              'input[type="submit"]',
              'button.btn-primary',
              'button[class*="submit"]',
              'button[class*="login"]',
              'a[class*="login"]',
              'a[class*="submit"]'
            ];
            
            // Also try to find by text content
            const allButtons = document.querySelectorAll('button, a, input[type="submit"]');
            let submitButton = null;
            
            for (const button of allButtons) {
              const text = button.textContent || button.innerText || '';
              const lowerText = text.toLowerCase();
              
              if (lowerText.includes('seconnecter') || 
                  lowerText.includes('se connecter') ||
                  lowerText.includes('tableau de bord') ||
                  lowerText.includes('connecter') ||
                  lowerText.includes('login') ||
                  lowerText.includes('connexion') ||
                  (button.type === 'submit' && text.trim().length > 0)) {
                submitButton = button;
                console.log('[Flutter] Found submit button with text:', text);
                break;
              }
            }
            
            // If not found by text, try selectors
            if (!submitButton) {
              for (const selector of submitButtonSelectors) {
                try {
                  submitButton = document.querySelector(selector);
                  if (submitButton) {
                    console.log('[Flutter] Found submit button with selector:', selector);
                    break;
                  }
                } catch (e) {
                  // Some selectors like :contains() might not work in querySelector
                  continue;
                }
              }
            }
            
            if (submitButton) {
              console.log('[Flutter] Clicking submit button...');
              
              // Scroll button into view
              submitButton.scrollIntoView({ behavior: 'smooth', block: 'center' });
              
              // Wait a bit then click
              setTimeout(function() {
                // Try multiple click methods
                submitButton.click();
                
                // Also try dispatching events
                submitButton.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
                submitButton.dispatchEvent(new Event('click', { bubbles: true, cancelable: true }));
                
                console.log('[Flutter] Submit button clicked');
              }, 500);
            } else {
              console.warn('[Flutter] Submit button not found. Available buttons:', 
                Array.from(document.querySelectorAll('button, a')).map(b => b.textContent || b.innerText || b.className)
              );
            }
            
            // Mark as filled to prevent multiple attempts
            window._flutterLoginFormFilled = true;
            
          } catch (e) {
            console.error('[Flutter] Error auto-filling login form:', e);
          }
        })();
      ''');

      _loginFormFilled = true;
      debugPrint('✅ Login form auto-fill attempted');
    } catch (e) {
      debugPrint('❌ Error auto-filling login form: $e');
    }
  }

  /// Refresh tokens in WebView if they expire
  Future<void> _refreshTokensInWebView() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final accessToken = authProvider.accessToken;

      if (accessToken != null) {
        final storage = SecureStorageService();
        final refreshToken = await storage.getRefreshToken() ?? '';

        final escapedAccessToken = accessToken
            .replaceAll("'", "\\'")
            .replaceAll('\\', '\\\\')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r');
        final escapedRefreshToken = refreshToken
            .replaceAll("'", "\\'")
            .replaceAll('\\', '\\\\')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r');

        await _controller.runJavaScript('''
          (function() {
            try {
              localStorage.setItem('auth_token', '$escapedAccessToken');
              if ('$escapedRefreshToken' && '$escapedRefreshToken' !== 'null' && '$escapedRefreshToken' !== '') {
                localStorage.setItem('refresh_token', '$escapedRefreshToken');
              }
              console.log('[Flutter] Tokens refreshed in WebView');
            } catch (e) {
              console.error('[Flutter] Error refreshing tokens:', e);
            }
          })();
        ''');

        debugPrint('✅ Tokens refreshed in WebView');
      }
    } catch (e) {
      debugPrint('❌ Error refreshing tokens in WebView: $e');
    }
  }

  Future<void> _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.logout();

    // Navigate to login page using global navigator key
    // This ensures navigation works even if context is no longer valid
    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false, // Remove all previous routes
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode(context);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D1B2A) : Colors.white,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: const Color(0xFF125777),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              _controller.reload();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: Stack(
        children: [
          // WebView
          WebViewWidget(controller: _controller),

          // Loading indicator
          if (_isLoading)
            Container(
              color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF125777),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Loading admin dashboard...',
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Error message
          if (_errorMessage != null && !_isLoading)
            Container(
              color: isDark ? const Color(0xFF0D1B2A) : Colors.white,
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load admin dashboard',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage ?? 'Unknown error',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        _controller.reload();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF125777),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
