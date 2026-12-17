import 'package:flutter/material.dart' hide Card;
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/card.dart';
import '../../services/card_service.dart';
import '../../services/bill_service.dart';

class BillDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> billData;
  const BillDetailsScreen({super.key, required this.billData});

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  final _cardService = CardService();
  final _billService = BillService();

  final _otpController = TextEditingController();

  List<Card> _cards = [];
  Card? _selectedCard;
  Map<String, dynamic> _bill = {};
  bool _loading = true;
  bool _loadingBill = false;
  bool _paying = false;
  bool _otpRequested = false;
  bool _showSuccess = false;

  static const String _validOtp = '123456';

  String get _billType =>
      (_bill['bill_type'] ?? widget.billData['bill_type'] ?? 'internet').toString();

  String get _title {
    switch (_billType) {
      case 'electric': return 'Electric bill';
      case 'water':    return 'Water bill';
      case 'mobile':   return 'Mobile bill';
      case 'internet': return 'Internet bill';
      default:         return 'Bill details';
    }
  }

  String get _feeLabel {
    switch (_billType) {
      case 'electric': return 'Electric fee';
      case 'water':    return 'Water fee';
      case 'mobile':   return 'Mobile fee';
      case 'internet': return 'Internet fee';
      default:         return 'Service fee';
    }
  }

  @override
  void initState() {
    super.initState();
    _bill = Map<String, dynamic>.from(widget.billData);
  }



  Future<void> _loadCards() async {
    try {
      final cards = await _cardService.getCards();
      if (!mounted) return;
      setState(() {
        _cards = cards.map((e) => Card.fromJson(e)).toList();
        if (_cards.isNotEmpty) _selectedCard = _cards.first;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleGetOTP() async {
    setState(() => _otpRequested = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('OTP код: $_validOtp'),
        backgroundColor: Color(0xFF3B2F9F),
      ),
    );
  }

  Future<void> _handlePay() async {
    if (_selectedCard == null) {
      _snack('Выберите карту', Colors.red);
      return;
    }
    final entered = _otpController.text.trim();
    if (entered.isEmpty) {
      _snack('Введите OTP код', Colors.red);
      return;
    }
    if (entered != _validOtp) {
      _snack('Неверный OTP код', Colors.red);
      return;
    }

    final billId = _bill['id']?.toString();
    if (billId == null || billId.isEmpty) {
      _snack('Счёт не найден', Colors.red);
      return;
    }
    final amount = double.tryParse(_bill['total_amount']?.toString() ?? '0') ?? 0;

    setState(() => _paying = true);
    final result = await _billService.payBill(
      billId: billId,
      accountId: _selectedCard!.id,
      amount: amount,
      otpCode: entered,
    );
    if (!mounted) return;
    setState(() => _paying = false);

    if (result['success'] == true) {
      setState(() => _showSuccess = true);
    } else {
      _snack((result['error'] ?? 'Ошибка оплаты').toString(), Colors.red);
    }
  }

  void _snack(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: color),
    );
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccess) return _buildSuccessScreen();
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _title,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Иллюстрация (SVG)
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF3B2F9F).withOpacity(0.06),
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                'assets/images/cards_security.svg',
                height: 168,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 24),

            // Карточка деталей счёта
            _buildBillCard(),
            const SizedBox(height: 20),

            // Селектор карты
            _buildCardSelector(),
            const SizedBox(height: 20),

            // OTP
            _buildOTPSection(),
            const SizedBox(height: 28),

            // Кнопка оплаты
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _paying ? null : _handlePay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B2F9F),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _paying
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Pay the bill',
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
    );
  }

  Widget _buildBillCard() {
    if (_loadingBill) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final recipientName = _bill['recipient_name'] ?? 'Jackson Maine';
    final address = _bill['recipient_address'] ?? '403 East 4th Street, Santa Ana';
    final phone = _bill['recipient_phone'] ?? '+8424599721';
    final code = _bill['bill_number'] ?? '#2343543';
    final periodFrom = _bill['period_from'] ?? '01/10/2019';
    final periodTo = _bill['period_to'] ?? '01/11/2019';
    final fee = double.tryParse(_bill['service_fee']?.toString() ?? '50') ?? 50;
    final tax = double.tryParse(_bill['tax']?.toString() ?? '10') ?? 10;
    final total = double.tryParse(_bill['total_amount']?.toString() ?? '60') ?? 60;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'All the Bills',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _row('Name', recipientName),
          _row('Address', address, multiline: true),
          _row('Phone number', phone),
          _row('Code', code),
          _row('From', periodFrom),
          _row('To', periodTo),
          const SizedBox(height: 8),
          _dashedDivider(),
          _row(
            _feeLabel,
            '\$${fee.toStringAsFixed(0)}',
            valueColor: const Color(0xFF3B2F9F),
            bold: true,
          ),
          _dashedDivider(),
          _row(
            'Tax',
            '\$${tax.toStringAsFixed(0)}',
            valueColor: const Color(0xFF3B2F9F),
            bold: true,
          ),
          _dashedDivider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '\$${total.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF4D6D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 5.0;
          const dashGap = 4.0;
          final count = (constraints.maxWidth / (dashWidth + dashGap)).floor();
          return Row(
            children: List.generate(
              count,
                  (_) => Container(
                width: dashWidth,
                height: 1,
                margin: const EdgeInsets.only(right: dashGap),
                color: Colors.grey[300],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _row(
      String label,
      String value, {
        Color? valueColor,
        bool bold = false,
        bool multiline = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment:
        multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? Colors.black87,
                fontSize: 14,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Card>(
          isExpanded: true,
          value: _selectedCard,
          hint: const Text(
            'Choose account/card',
            style: TextStyle(color: Colors.grey),
          ),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
          items: _cards
              .map((card) => DropdownMenuItem(
            value: card,
            child: Text(
              '${card.cardType} ${card.last4Digits}',
              style: const TextStyle(fontSize: 15),
            ),
          ))
              .toList(),
          onChanged: (card) => setState(() => _selectedCard = card),
        ),
      ),
    );
  }

  Widget _buildOTPSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Get OTP to verify transaction',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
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
                maxLength: 6,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: _otpRequested ? 'Введите код' : 'OTP',
                  suffixIcon: const Icon(Icons.chevron_right, color: Colors.grey),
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
                    borderSide: const BorderSide(color: Color(0xFF3B2F9F)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _handleGetOTP,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B2F9F),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Get OTP',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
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
                height: 220,
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B2F9F).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  'assets/images/withdraw.svg',
                  height: 188,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Transaction successfully!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3B2F9F),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                "You've pay your $_billType bill!",
                style: const TextStyle(fontSize: 16, color: Colors.grey),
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