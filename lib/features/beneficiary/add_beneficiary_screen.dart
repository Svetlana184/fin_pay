import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/beneficiary_service.dart';
import '../../models/user.dart';
import '../../services/user_service.dart';

class AddBeneficiaryScreen extends StatefulWidget {
  const AddBeneficiaryScreen({super.key});

  @override
  State<AddBeneficiaryScreen> createState() => _AddBeneficiaryScreenState();
}

class _AddBeneficiaryScreenState extends State<AddBeneficiaryScreen> {
  final _service = BeneficiaryService();
  final _userService = UserService();

  final _nameController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _bankController = TextEditingController();
  final _branchController = TextEditingController();

  User? _user;
  // На скриншоте выбрана карточка "another bank", поэтому ставим ее по умолчанию
  String _transferType = 'another_bank';
  bool _saving = false;

  static const List<Map<String, dynamic>> _transferTypes = [
    {'id': 'card_number', 'label': 'Transfer via\ncard number', 'icon': Icons.credit_card},
    {'id': 'same_bank', 'label': 'Transfer to\nthe same bank', 'icon': Icons.person},
    {'id': 'another_bank', 'label': 'Transfer to\nanother bank', 'icon': Icons.account_balance},
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final userData = await _userService.getProfile();
      if (mounted) {
        setState(() => _user = User.fromJson(userData));
      }
    } catch (_) {}
  }

  bool get _canSave {
    return _nameController.text.trim().isNotEmpty &&
        _cardNumberController.text.trim().isNotEmpty &&
        (_transferType == 'card_number' ||
            (_bankController.text.trim().isNotEmpty && _branchController.text.trim().isNotEmpty));
  }

  Future<void> _handleSave() async {
    if (!_canSave) return;
    setState(() => _saving = true);

    final result = await _service.addBeneficiary(
      name: _nameController.text.trim(),
      cardNumber: _cardNumberController.text.trim(),
      transferType: _transferType,
      bankName: _bankController.text.trim().isEmpty ? null : _bankController.text.trim(),
      branchName: _branchController.text.trim().isEmpty ? null : _branchController.text.trim(),
    );

    setState(() => _saving = false);

    if (mounted) {
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Бенефициар добавлен'), backgroundColor: Colors.green),
        );
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? 'Ошибка'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Белый фон, как на скриншоте
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text('Add new',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // 1. Аватар
            _buildAvatar(),
            const SizedBox(height: 20),

            // 2. Горизонтальный скролл с типами перевода
            _buildTransferTypeSelector(),
            const SizedBox(height: 24),

            // 3. Форма (белая карточка с тенью/обводкой)
            _buildForm(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- Аватар ---
  Widget _buildAvatar() {
    final name = _user?.fullName ?? 'Push Puttichai';
    final avatarUrl = _user?.avatarUrl;

    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.grey[200], // Светло-серый фон аватара
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null
                  ? const Icon(Icons.person, size: 50, color: Colors.white)
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFF3B2F9F), // Фиолетовый плюс
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3B2F9F)),
        ),
      ],
    );
  }

  // --- Выбор типа перевода ---
  Widget _buildTransferTypeSelector() {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // Сдвиг влево, чтобы первая карточка выглядела "обрезанной" как на скриншоте
        padding: const EdgeInsets.only(left: 0),
        itemCount: _transferTypes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final type = _transferTypes[index];
          final isSelected = _transferType == type['id'];

          // Оранжевый цвет для выбранной карточки "another_bank", серый для остальных
          Color bgColor = isSelected ? const Color(0xFFF59E0B) : Colors.grey[200]!;
          Color iconColor = isSelected ? Colors.white : Colors.grey[400]!;
          Color textColor = isSelected ? Colors.white : Colors.grey[500]!;

          return GestureDetector(
            onTap: () => setState(() => _transferType = type['id'] as String),
            child: Container(
              width: 100, // Ширина карточек
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(type['icon'] as IconData, color: iconColor, size: 28),
                  const SizedBox(height: 6),
                  Text(
                    type['label'] as String,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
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

  // --- Форма ---
  Widget _buildForm() {
    return Column(
      children: [
        // Поля с иконками "вверх/вниз" (выглядят как выпадающие списки)
        if (_transferType == 'another_bank') ...[
          _buildDropdownField('Choose bank', _bankController, 'Citibank'),
          const SizedBox(height: 16),
          _buildDropdownField('Choose branch', _branchController, 'New York'),
          const SizedBox(height: 16),
        ],

        // Обычные текстовые поля
        _buildTextField('Transaction name', _nameController, 'Push Putchai'),
        const SizedBox(height: 16),
        _buildTextField('Card number', _cardNumberController, '1235 6478 990', isNumber: true),

        const SizedBox(height: 24),

        // Кнопка "Save to directory"
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _canSave && !_saving ? _handleSave : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B2F9F),
              // Если кнопка неактивна, она становится бледно-фиолетовой
              disabledBackgroundColor: const Color(0xFF3B2F9F).withOpacity(0.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _saving
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(
              'Save to directory',
              style: TextStyle(
                // Цвет текста меняется в зависимости от состояния кнопки
                color: _canSave ? Colors.white : Colors.white.withOpacity(0.8),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Поле с иконкой "вверх/вниз" (как на скриншоте для Choose bank/branch)
  Widget _buildDropdownField(String label, TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        suffixIcon: const Icon(Icons.unfold_more, color: Colors.grey, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF3B2F9F)),
        ),
      ),
    );
  }

  // Обычное текстовое поле
  Widget _buildTextField(String label, TextEditingController ctrl, String hint, {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF3B2F9F)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cardNumberController.dispose();
    _bankController.dispose();
    _branchController.dispose();
    super.dispose();
  }
}