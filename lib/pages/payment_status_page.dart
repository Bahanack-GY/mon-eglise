import 'package:flutter/material.dart';
import 'dart:async';
import '../services/api_service.dart';

class PaymentStatusPage extends StatefulWidget {
  final String transactionId;
  final String campaignTitle;
  final double amount;

  const PaymentStatusPage({
    super.key,
    required this.transactionId,
    required this.campaignTitle,
    required this.amount,
  });

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late AnimationController _animationController;
  
  String _status = 'pending';
  String _message = 'Processing your payment...';
  bool _isPolling = true;
  Timer? _pollTimer;
  int _secondsElapsed = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Start polling payment status
    _startPollingPaymentStatus();

    // Start timer to show elapsed time
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _startPollingPaymentStatus() async {
    try {
      final response = await _apiService.pollPaymentStatus(
        transactionId: widget.transactionId,
        maxAttempts: 40, // 2 minutes
        interval: const Duration(seconds: 3),
      );

      if (!mounted) return;

      setState(() {
        _isPolling = false;
      });

      if (response['timeout'] == true) {
        // Payment timeout
        setState(() {
          _status = 'timeout';
          _message = 'Payment verification is taking longer than expected. Please check your notifications or contact support.';
        });
      } else if (response['success'] == true) {
        final data = response['data'];
        
        // Safely extract status with null check
        if (data == null) {
          setState(() {
            _status = 'error';
            _message = 'Invalid payment status response. Please contact support.';
          });
          return;
        }

        final status = data['status'] as String?;
        
        if (status == null) {
          setState(() {
            _status = 'error';
            _message = 'Payment status not available. Please contact support.';
          });
          return;
        }

        setState(() {
          _status = status;
          if (status == 'completed') {
            _message = 'Payment successful! Your contribution has been recorded.';
          } else if (status == 'failed') {
            final reason = data['failedReason'] as String? ?? 'Unknown error';
            _message = 'Payment failed: $reason';
          } else {
            _message = 'Payment status: $status';
          }
        });
      } else {
        setState(() {
          _status = 'error';
          _message = response['message'] as String? ?? 'Failed to verify payment status';
        });
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('❌ Error polling payment status: $e');
      setState(() {
        _isPolling = false;
        _status = 'error';
        _message = 'An error occurred while checking payment status: ${e.toString()}';
      });
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Prevent going back while payment is processing
        if (_isPolling && mounted) {
          final shouldPop = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Payment in Progress'),
              content: const Text(
                'Your payment is still being processed. Are you sure you want to leave this page?',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    if (mounted) {
                      Navigator.of(dialogContext).pop(false);
                    }
                  },
                  child: const Text('Stay'),
                ),
                TextButton(
                  onPressed: () {
                    if (mounted) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  child: const Text('Leave'),
                ),
              ],
            ),
          );
          return shouldPop ?? false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payment Status'),
          backgroundColor: const Color(0xFF125777),
          automaticallyImplyLeading: !_isPolling,
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF125777).withOpacity(0.1),
                Colors.white,
              ],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Status Icon
                  _buildStatusIcon(),
                  const SizedBox(height: 32),

                  // Campaign Info Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            widget.campaignTitle,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet,
                                color: Color(0xFF125777),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${widget.amount.toStringAsFixed(0)} FCFA',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF125777),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Status Message
                  Text(
                    _message,
                    style: TextStyle(
                      fontSize: 16,
                      color: _getStatusColor(),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Elapsed Time (only show while polling)
                  if (_isPolling) ...[
                    Text(
                      'Time elapsed: ${_formatTime(_secondsElapsed)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Please check your phone to complete the payment',
                      style: TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colors.black54,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Action Button
                  if (!_isPolling) _buildActionButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIcon() {
    if (_isPolling) {
      return RotationTransition(
        turns: _animationController,
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF125777).withOpacity(0.1),
          ),
          child: const Icon(
            Icons.sync,
            size: 60,
            color: Color(0xFF125777),
          ),
        ),
      );
    }

    IconData icon;
    Color color;

    switch (_status) {
      case 'completed':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'failed':
        icon = Icons.cancel;
        color = Colors.red;
        break;
      case 'timeout':
        icon = Icons.access_time;
        color = Colors.orange;
        break;
      default:
        icon = Icons.error;
        color = Colors.grey;
    }

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.1),
      ),
      child: Icon(
        icon,
        size: 60,
        color: color,
      ),
    );
  }

  Color _getStatusColor() {
    switch (_status) {
      case 'completed':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'timeout':
        return Colors.orange;
      case 'pending':
        return const Color(0xFF125777);
      default:
        return Colors.grey;
    }
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          if (!mounted) return;
          
          // Pop all the way back to campaign list or home
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF125777),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          _status == 'completed' ? 'Done' : 'Back to Home',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

