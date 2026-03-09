import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../pages/payment_status_page.dart';

/// Donation Dialog
/// A reusable dialog for making donations to quests/campaigns
class DonationDialog extends StatefulWidget {
  final String questId;
  final String questTitle;

  const DonationDialog({
    super.key,
    required this.questId,
    required this.questTitle,
  });

  @override
  State<DonationDialog> createState() => _DonationDialogState();
}

class _DonationDialogState extends State<DonationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _messageController = TextEditingController();
  final _phoneController = TextEditingController();
  final ApiService _apiService = ApiService();

  String _selectedPaymentProvider = 'MTN_MOMO';
  bool _isAnonymous = false;
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _paymentProviders = [
    {
      'value': 'MTN_MOMO',
      'label': 'MTN Mobile Money',
      'icon': Icons.phone_android,
    },
    {
      'value': 'ORANGE_MONEY',
      'label': 'Orange Money',
      'icon': Icons.phone_android,
    },
    {'value': 'WAVE', 'label': 'Wave', 'icon': Icons.account_balance_wallet},
    {
      'value': 'BANK_TRANSFER',
      'label': 'Bank Transfer',
      'icon': Icons.account_balance,
    },
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _messageController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitDonation() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Capture context-dependent objects before any async operations
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    setState(() {
      _isSubmitting = true;
    });

    try {
      final amount = double.parse(_amountController.text);
      final message = _messageController.text.trim();
      final phone = _phoneController.text.trim();

      if (kDebugMode) {
        debugPrint('💰 Creating donation...');
        debugPrint('   Campaign ID: ${widget.questId}');
        debugPrint('   Amount: $amount FCFA');
        debugPrint('   Provider: $_selectedPaymentProvider');
        debugPrint('   Phone: $phone');
      }

      final response = await _apiService.makeDonation(
        campaignId: widget.questId,
        amount: amount,
        message: message.isNotEmpty ? message : null,
        isAnonymous: _isAnonymous,
        paymentProvider: _selectedPaymentProvider,
        paymentPhone: phone,
      );

      if (!mounted) return;

      if (kDebugMode) {
        debugPrint('📥 Donation Response: $response');
      }

      if (response['success'] == true) {
        final data = response['data'];
        
        // Safely extract transactionId
        if (data == null) {
          if (kDebugMode) {
            debugPrint('❌ Error: Response data is null');
          }
          if (mounted) {
            setState(() {
              _isSubmitting = false;
            });
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: const Text('Invalid response from server. Please contact support.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        final transactionId = data['transactionId'] as String?;
        
        if (transactionId == null || transactionId.isEmpty) {
          if (kDebugMode) {
            debugPrint('❌ Error: transactionId is null or empty in response');
            debugPrint('   Response data: $data');
          }
          if (mounted) {
            setState(() {
              _isSubmitting = false;
            });
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: const Text('Failed to get transaction ID. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        if (kDebugMode) {
          debugPrint('✅ Transaction created successfully: $transactionId');
        }

        // Close the donation dialog
        navigator.pop();

        // Navigate to payment status page using the captured navigator
        if (mounted) {
          navigator.push(
            MaterialPageRoute(
              builder: (context) => PaymentStatusPage(
                transactionId: transactionId,
                campaignTitle: widget.questTitle,
                amount: amount,
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
          if (kDebugMode) {
            debugPrint('❌ Donation failed: ${response['message']}');
          }
          // Show specific error message from API
          final errorMessage = response['message'] as String? ?? 'Failed to process donation. Please try again.';
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e, stackTrace) {
      if (!mounted) return;

      if (kDebugMode) {
        debugPrint('❌ Error making donation: $e');
        debugPrint('   Stack trace: $stackTrace');
      }

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        // Show error with details using captured scaffold messenger
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Failed to process donation. ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Icon(
                      Icons.volunteer_activism,
                      color: Color(0xFF125777),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Make a Donation',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            widget.questTitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Amount Input
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Amount (FCFA)',
                    hintText: 'Enter amount',
                    prefixIcon: const Icon(Icons.monetization_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    if (amount < 100) {
                      return 'Minimum donation is 100 FCFA';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Payment Provider Selection
                const Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey[50],
                  ),
                  child: Column(
                    children: _paymentProviders.map((provider) {
                      final isSelected =
                          _selectedPaymentProvider == provider['value'];
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedPaymentProvider = provider['value'];
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.blue[50]
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                provider['icon'],
                                color: isSelected
                                    ? const Color(0xFF125777)
                                    : Colors.grey[600],
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  provider['label'],
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? const Color(0xFF125777)
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF125777),
                                  size: 24,
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),

                // Phone Number Input
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    hintText: '+237123456789',
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    if (!value.startsWith('+')) {
                      return 'Phone number must start with country code (e.g., +237)';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Message Input
                TextFormField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Message (Optional)',
                    hintText: 'God bless this project!',
                    prefixIcon: const Icon(Icons.message),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),

                const SizedBox(height: 16),

                // Anonymous Checkbox
                Container(
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CheckboxListTile(
                    value: _isAnonymous,
                    onChanged: (value) {
                      setState(() {
                        _isAnonymous = value ?? false;
                      });
                    },
                    title: const Text(
                      'Make this donation anonymous',
                      style: TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      'Your name will not be displayed publicly',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    dense: true,
                  ),
                ),

                const SizedBox(height: 24),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitDonation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF125777),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Donate Now',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
