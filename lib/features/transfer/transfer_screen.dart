import 'package:flutter/material.dart' hide Card;
import 'package:go_router/go_router.dart';
import '../../models/card.dart';
import '../../models/beneficiary.dart';
import '../../services/card_service.dart';
import '../../services/beneficiary_service.dart';
import '../../services/transfer_service.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _cardService = CardService();
  final _beneficiaryService = BeneficiaryService();
  final _transferService = TransferService();

  final _nameController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _amountController = TextEditingController();
  final _contentController = TextEditingController();

  List<Card> _cards = [];
  List<Beneficiary> _beneficiaries = [];
  Card? _selectedCard;
  Beneficiary? _selectedBeneficiary;
  String _transferType = 'card_number';
  bool _saveBeneficiary = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cardNumberController.dispose();
    _amountController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _cardService.getCards(),
        _beneficiaryService.getBeneficiaries(),
      ]);
      if (mounted) {
        setState(() {
          _cards = (results[0] as List<Map<String, dynamic>>)
              .map((e) => Card.fromJson(e))
              .toList();
          _beneficiaries = results[1] as List<Beneficiary>;
          if (_cards.isNotEmpty && _selectedCard == null) {
            _selectedCard = _cards.first;
          }
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Transfer load error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _amount {
    return double.tryParse(_amountController.text.replaceAll('\$', '').replaceAll(',', '')) ?? 0;
  }

  String get _amountInWords {
    if (_amount == 0) return '';
    return _transferService.amountToWords(_amount);
  }

  bool get _canConfirm {
    return _selectedCard != null &&
        _nameController.text.trim().isNotEmpty &&
        _cardNumberController.text.trim().isNotEmpty &&
        _amount > 0;
  }

  void _onRecipientSelected(Beneficiary? b) {
    setState(() {
      _selectedBeneficiary = b;
      if (b != null) {
        _nameController.text = b.name;
        _cardNumberController.text = b.cardNumber;
      }
    });
  }

  void _onConfirm() {
    if (!_canConfirm) return;

    context.push('/home/transfer/confirm', extra: {
      'fromCard': _selectedCard,
      'recipientName': _nameController.text.trim(),
      'cardNumber': _cardNumberController.text.trim(),
      'amount': _amount,
      'content': _contentController.text.trim(),
      'saveBeneficiary': _saveBeneficiary,
    });
  }

  Future<void> _showCardPicker() async {
    if (_cards.isEmpty) return;
    final picked = await showModalBottomSheet<Card>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CardPickerSheet(
        cards: _cards,
        selected: _selectedCard,
        onPick: (c) => Navigator.pop(ctx, c),
      ),
    );
    if (picked != null) setState(() => _selectedCard = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text('Transfer',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCardSelector(),
            if (_selectedCard != null) ...[
              const SizedBox(height: 8),
              Text(
                'Available balance : \$${_selectedCard!.balance.toStringAsFixed(0)}',
                style: const TextStyle(
                    color: Color(0xFF3B2F9F),
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ],
            const SizedBox(height: 24),

            // Тип транзакции
            const Text('Choose transaction',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildTransactionTypes(),
            const SizedBox(height: 24),

            // Бенефициары
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Choose beneficiary',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () async {
                    await context.push('/home/beneficiary');
                    _loadData(); // обновить список после возврата
                  },
                  child: const Text('Find beneficiary',
                      style: TextStyle(color: Color(0xFF3B2F9F))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildBeneficiaries(),
            const SizedBox(height: 24),

            // Форма перевода
            _buildTransferForm(),
          ],
        ),
      ),
    );
  }

  // === Выбор карты (из БД) ===
  Widget _buildCardSelector() {
    return GestureDetector(
      onTap: _showCardPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedCard != null
                  ? '${_selectedCard!.cardType} **** **** **** ${_selectedCard!.last4Digits}'
                  : 'Choose account / card',
              style: TextStyle(
                  color: _selectedCard != null ? Colors.black87 : Colors.grey[500],
                  fontSize: 15),
            ),
            Icon(Icons.unfold_more, color: Colors.grey[600]),
          ],
        ),
      ),
    );
  }

  // === Типы транзакций — БЕЗ overflow ===
  Widget _buildTransactionTypes() {
    final types = [
      {'id': 'card_number', 'label': 'Transfer via\ncard number', 'icon': Icons.credit_card},
      {'id': 'same_bank', 'label': 'Transfer to\nthe same bank', 'icon': Icons.person},
      {'id': 'another_bank', 'label': 'Transfer to\nanother bank', 'icon': Icons.account_balance},
    ];

    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: types.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final type = types[index];
          final isSelected = _transferType == type['id'];
          return GestureDetector(
            onTap: () => setState(() => _transferType = type['id'] as String),
            child: Container(
              width: 120,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF3B2F9F) : Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    type['icon'] as IconData,
                    color: isSelected ? Colors.white : Colors.grey[600],
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: Text(
                      type['label'] as String,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[700],
                        fontSize: 11,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // === Бенефициары из БД ===
  Widget _buildBeneficiaries() {
    return SizedBox(
      height: 140,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          // Кнопка «+»
          GestureDetector(
            onTap: () => _onRecipientSelected(null),
            child: Container(
              width: 90,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF3B2F9F).withOpacity(0.1),
                  ),
                  child: const Icon(Icons.add, color: Color(0xFF3B2F9F), size: 26),
                ),
              ),
            ),
          ),
          // Список бенефициаров
          ..._beneficiaries.map((b) {
            final isSelected = _selectedBeneficiary?.id == b.id;
            return GestureDetector(
              onTap: () => _onRecipientSelected(b),
              child: Container(
                width: 90,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF3B2F9F) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF3B2F9F) : Colors.grey[300]!,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: b.avatarUrl != null
                          ? NetworkImage(b.avatarUrl!)
                          : null,
                      child: b.avatarUrl == null
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        b.name.split(' ').first,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // === Форма перевода ===
  Widget _buildTransferForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      child: Column(
        children: [
          _buildTextField('Name', _nameController),
          const SizedBox(height: 12),
          _buildTextField('Card number', _cardNumberController, keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          _buildTextField('Amount', _amountController, keyboardType: TextInputType.number),
          if (_amountInWords.isNotEmpty) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(_amountInWords,
                  style: const TextStyle(
                      color: Color(0xFF3B2F9F), fontSize: 12, fontWeight: FontWeight.w500)),
            ),
          ],
          const SizedBox(height: 12),
          _buildTextField('Content', _contentController),
          const SizedBox(height: 16),
          Row(
            children: [
              Checkbox(
                value: _saveBeneficiary,
                onChanged: (v) => setState(() => _saveBeneficiary = v ?? false),
                activeColor: const Color(0xFF3B2F9F),
              ),
              const Expanded(child: Text('Save to directory of beneficiary')),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _canConfirm ? _onConfirm : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _canConfirm
                    ? const Color(0xFF3B2F9F)
                    : const Color(0xFF3B2F9F).withOpacity(0.3),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Confirm',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[500]),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3B2F9F)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

// === Bottom sheet выбора карты ===
class _CardPickerSheet extends StatelessWidget {
  final List<Card> cards;
  final Card? selected;
  final ValueChanged<Card> onPick;

  const _CardPickerSheet({required this.cards, required this.selected, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('Choose account:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: cards.map((card) {
                  final isSelected = selected?.id == card.id;
                  return ListTile(
                    title: Text(
                      '${card.cardType} **** **** **** ${card.last4Digits}',
                      style: TextStyle(
                          color: isSelected ? const Color(0xFF3B2F9F) : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                    ),
                    subtitle: Text('Balance: ${card.balance.toStringAsFixed(2)} ${card.currency}'),
                    trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF3B2F9F)) : null,
                    onTap: () => onPick(card),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}