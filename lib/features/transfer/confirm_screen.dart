import 'package:flutter/material.dart' hide Card;
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import '../../models/card.dart';
import '../../services/transfer_service.dart';

class ConfirmScreen extends StatefulWidget {
  final Card fromCard;
  final String recipientName;
  final String cardNumber;
  final String? beneficiaryBank;
  final double amount;
  final String content;
  final bool saveBeneficiary;

  const ConfirmScreen({
    super.key,
    required this.fromCard,
    required this.recipientName,
    required this.cardNumber,
    this.beneficiaryBank,
    required this.amount,
    required this.content,
    required this.saveBeneficiary,
  });

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  final _transferService = TransferService();

  // Временный OTP-код (как при смене пароля)
  static const String _validOtp = '123456';

  final _otpController = TextEditingController();

  bool _otpSent = false;
  bool _otpVerified = false;
  bool _sendingOtp = false;
  bool _loading = false;
  bool _showSuccess = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  double get _transactionFee => widget.amount * 0.01;

  /// Имитация отправки OTP на телефон
  Future<void> _sendOtp() async {
    if (_sendingOtp) return;
    setState(() => _sendingOtp = true);

    // Имитация задержки сети
    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;
    setState(() {
      _sendingOtp = false;
      _otpSent = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Код подтверждения отправлен (тестовый код: 123456)'),
        backgroundColor: Color(0xFF3B2F9F),
      ),
    );
  }

  /// Проверка введённого OTP
  void _verifyOtp() {
    final entered = _otpController.text.trim();

    if (entered.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите 6-значный код'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (entered == _validOtp) {
      setState(() => _otpVerified = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Код подтверждён'),
          backgroundColor: Color(0xFF3B2F9F),
        ),
      );
    } else {
      setState(() => _otpVerified = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Неверный код подтверждения'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleConfirm() async {
    if (!_otpVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала подтвердите операцию кодом'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    final result = await _transferService.transfer(
      fromCardId: widget.fromCard.id,
      toAccount: widget.cardNumber,
      amount: widget.amount,
      recipientName: widget.recipientName,
      description: widget.content,
      saveBeneficiary: widget.saveBeneficiary,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      setState(() => _showSuccess = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['error'] ?? 'Ошибка перевода'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccess) return _buildSuccessScreen();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Confirm',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confirm transaction information',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 20),

            _buildField('From', '**** **** ${widget.fromCard.last4Digits}'),
            const SizedBox(height: 16),
            _buildField('To', widget.recipientName),
            const SizedBox(height: 16),

            if (widget.beneficiaryBank != null &&
                widget.beneficiaryBank!.isNotEmpty) ...[
              _buildField('Beneficiary bank', widget.beneficiaryBank!),
              const SizedBox(height: 16),
            ],

            _buildField('Card number', widget.cardNumber),
            const SizedBox(height: 16),
            _buildField(
              'Transaction fee',
              '\$${_transactionFee.toStringAsFixed(0)}',
            ),
            const SizedBox(height: 16),
            _buildField('Content', widget.content.isEmpty ? '—' : widget.content),
            const SizedBox(height: 16),
            _buildField('Amount', '\$${widget.amount.toStringAsFixed(0)}'),
            const SizedBox(height: 24),

            // ---- OTP-блок ----
            const Text(
              'Get OTP to verify transaction',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    enabled: _otpSent && !_otpVerified,
                    decoration: InputDecoration(
                      hintText: 'Код из 6 цифр',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF3B2F9F),
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      // Сбрасываем подтверждение, если пользователь меняет код
                      if (_otpVerified) setState(() => _otpVerified = false);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: (_sendingOtp || _otpVerified) ? null : _sendOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B2F9F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _sendingOtp
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      'Get OTP',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),

            // Кнопка проверки кода (появляется после отправки)
            if (_otpSent && !_otpVerified) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _verifyOtp,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3B2F9F),
                    side: const BorderSide(color: Color(0xFF3B2F9F)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Подтвердить код',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],

            if (_otpVerified) ...[
              const SizedBox(height: 12),
              const Row(
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF3B2F9F), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Verified',
                    style: TextStyle(
                      color: Color(0xFF3B2F9F),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 32),

            // Кнопка Confirm
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: (_otpVerified && !_loading) ? _handleConfirm : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _otpVerified
                      ? const Color(0xFF3B2F9F)
                      : const Color(0xFF3B2F9F).withOpacity(0.2),
                  foregroundColor: _otpVerified ? Colors.white : Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Confirm',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Text(value, style: const TextStyle(fontSize: 16)),
        ),
      ],
    );
  }

  Widget _buildSuccessScreen() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 240,
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B2F9F).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  'assets/images/payment_success.svg',
                  height: 200,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Transaction successfully!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3B2F9F),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'You have successfully transferred money!',
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B2F9F),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Confirm',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}