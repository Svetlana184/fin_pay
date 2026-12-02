import 'package:flutter/material.dart' hide Card;
import 'package:go_router/go_router.dart';
import '../../models/card.dart';
import '../../models/transaction.dart';
import '../../models/user.dart';
import '../../services/card_service.dart';
import '../../services/transaction_service.dart';
import '../../services/user_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _cardService = CardService();
  final _userService = UserService();
  final _transactionService = TransactionService();

  User? _user;
  List<Card> _cards = [];
  List<Transaction> _transactions = [];
  final int _unreadNotifications = 3;
  bool _loading = true;

  final _pageController = PageController(viewportFraction: 0.92);
  int _currentCard = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _userService.getProfile(),
        _cardService.getCards(),
        _transactionService.getTransactions(limit: 5),
      ]);
      if (mounted) {
        setState(() {
          _user = User.fromJson(results[0] as Map<String, dynamic>);
          _cards = (results[1] as List<Map<String, dynamic>>)
              .map((e) => Card.fromJson(e))
              .toList();
          _transactions = results[2] as List<Transaction>;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('HomeScreen load error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openComingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label: раздел в разработке')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3B2F9F),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildCardsStack()),
                    SliverToBoxAdapter(child: _buildActionsGrid()),
                    SliverToBoxAdapter(child: _buildRecentTransactions()),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- HEADER ----------
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go('/setting'),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white,
                    backgroundImage: _user?.avatarUrl != null
                        ? NetworkImage(_user!.avatarUrl!)
                        : null,
                    child: _user?.avatarUrl == null
                        ? const Icon(Icons.person, color: Color(0xFF3B2F9F))
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Hi, ${_user?.fullName ?? 'User'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.white, size: 28),
                onPressed: () => context.go('/mail'),
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$_unreadNotifications',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- СТОПКА КАРТ ----------
  Widget _buildCardsStack() {
    if (_cards.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: Text('Нет карт')),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: SizedBox(
        height: 260,
        child: PageView.builder(
          controller: _pageController,
          itemCount: _cards.length,
          onPageChanged: (i) => setState(() => _currentCard = i),
          padEnds: false,
          itemBuilder: (context, index) {
            final card = _cards[index];
            final isCurrent = index == _currentCard;
            return AnimatedScale(
              scale: isCurrent ? 1.0 : 0.92,
              duration: const Duration(milliseconds: 250),
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 16 : 4,
                  right: 8,
                  top: isCurrent ? 0 : 12,
                  bottom: isCurrent ? 0 : 12,
                ),
                child: _FlipCard(
                  card: card,
                  userName: _user?.fullName ?? 'User',
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------- ДЕЙСТВИЯ ----------
  Widget _buildActionsGrid() {
    final actions = [
      {'icon': Icons.credit_card, 'label': 'Account\nand Card', 'color': const Color(0xFF3B2F9F), 'route': '/home/account'},
      {'icon': Icons.compare_arrows, 'label': 'Transfer', 'color': const Color(0xFFE91E63), 'route': '/home/transfer'},
      {'icon': Icons.account_balance, 'label': 'Withdraw', 'color': const Color(0xFF00BCD4), 'route': '/home/withdraw'},
      {'icon': Icons.phone_android, 'label': 'Mobile\nprepaid', 'color': const Color(0xFFFF9800), 'route': '/home/mobile-prepaid'},
      {'icon': Icons.receipt_long, 'label': 'Pay the\nbill', 'color': const Color(0xFF4CAF50), 'route': '/home/pay-bill'},
      {'icon': Icons.savings, 'label': 'Save\nonline', 'color': const Color(0xFF9C27B0), 'route': '/home/save-online'},
      {'icon': Icons.credit_card, 'label': 'Credit\ncard', 'color': const Color(0xFFFF5722), 'route': '/home/credit-card'},
      {'icon': Icons.analytics, 'label': 'Transaction\nreport', 'color': const Color(0xFF3F51B5), 'route': '/home/transaction-report'},
      {'icon': Icons.people, 'label': 'Beneficiary', 'color': const Color(0xFFE91E63), 'route': '/home/beneficiary'},
    ];

    const knownRoutes = {
      '/home/account',
      '/home/transfer',
      '/home/withdraw',
      '/home/mobile-prepaid',
      '/home/pay-bill',
      '/home/save-online',
      '/home/credit-card',
      '/home/transaction-report',
      '/home/beneficiary',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemCount: actions.length,
            itemBuilder: (context, index) {
              final action = actions[index];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final route = action['route'] as String;
                  if (knownRoutes.contains(route)) {
                    context.push(route);
                  } else {
                    _openComingSoon((action['label'] as String).replaceAll('\n', ' '));
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(action['icon'] as IconData, color: action['color'] as Color, size: 32),
                      const SizedBox(height: 8),
                      Text(
                        action['label'] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------- ПОСЛЕДНИЕ ОПЕРАЦИИ ----------
  Widget _buildRecentTransactions() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () => _openComingSoon('История операций'),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_transactions.isEmpty)
            const Center(child: Text('No transactions yet'))
          else
            ..._transactions.take(5).map((tx) => _buildTransactionTile(tx)),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(Transaction tx) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openComingSoon('История операций'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tx.isIncome ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(tx.isIncome ? Icons.arrow_downward : Icons.arrow_upward, color: tx.isIncome ? Colors.green : Colors.red),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.counterpartyName ?? tx.categoryName ?? 'Transaction', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(tx.categoryName ?? 'General', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  tx.formattedAmount,
                  style: TextStyle(fontWeight: FontWeight.bold, color: tx.isIncome ? Colors.green : Colors.red),
                ),
                Text(_formatDate(DateTime.parse(tx.createdAt)), style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

// ===================================================================
// КАРТА С ПЕРЕВОРОТОМ, всеми полями из БД и подгрузкой card_number
// ===================================================================
class _FlipCard extends StatefulWidget {
  final Card card;
  final String userName;
  const _FlipCard({required this.card, required this.userName});

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> with SingleTickerProviderStateMixin {
  final _cardService = CardService();

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _animation = Tween<double>(begin: 0, end: 1).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
  );

  bool _showFullNumber = false;
  bool _isFront = true;

  // Полный номер, подгруженный с сервера (если в списке его нет)
  String? _fullNumber;
  bool _loadingNumber = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (_controller.isAnimating) return;
    if (_isFront) {
      _controller.forward();
      _isFront = false;
    } else {
      _controller.reverse();
      _isFront = true;
    }
  }

  // ИЗМЕНЕНО: подгружаем полный номер при первом тапе на «глаз»
  Future<void> _toggleFullNumber() async {
    // Уже загружен — просто переключаем
    if (_fullNumber != null) {
      setState(() => _showFullNumber = !_showFullNumber);
      return;
    }

    // Уже показан из _cards.cardNumber (например, если пришёл в списке)
    if (widget.card.cardNumber != null && widget.card.cardNumber!.isNotEmpty) {
      setState(() => _showFullNumber = !_showFullNumber);
      return;
    }

    // Загружаем с сервера
    setState(() => _loadingNumber = true);
    try {
      final data = await _cardService.getCardDetails(widget.card.id);
      final number = data['card_number'] as String?;
      if (mounted && number != null && number.isNotEmpty) {
        setState(() {
          _fullNumber = number;
          _showFullNumber = true;
          _loadingNumber = false;
        });
      } else if (mounted) {
        setState(() => _loadingNumber = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Номер карты недоступен')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingNumber = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          final angle = _animation.value * 3.1415926;
          final isFront = angle < 3.1415926 / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isFront
                ? _buildFront()
                : Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(3.1415926),
              child: _buildBack(),
            ),
          );
        },
      ),
    );
  }

  // ---------- ЛИЦЕВАЯ СТОРОНА ----------
  Widget _buildFront() {
    final card = widget.card;

    // Все данные — из card
    final holder = (card.holderName != null && card.holderName!.isNotEmpty)
        ? card.holderName!
        : widget.userName;

    final typeLabel = card.cardType; // Visa / Mastercard / Mir
    final brandLabel = card.cardType.toUpperCase();

    // Маскированный номер: maskedNumber → «••••» + last4Digits → fallback
    final masked = card.maskedNumber ??
        (card.last4Digits != null && card.last4Digits!.isNotEmpty
            ? '•••• •••• •••• ${card.last4Digits}'
            : '•••• •••• •••• ••••');

    // Отображаемый номер
    String display;
    if (_showFullNumber) {
      final full = _fullNumber ?? card.cardNumber;
      display = (full != null && full.isNotEmpty) ? _formatFull(full) : masked;
    } else {
      display = masked;
    }

    final balance = '\$${card.balance.toStringAsFixed(2)}';

    return _cardShell(
      gradient: _gradientFor(card.cardType),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holder,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  typeLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                // Тап на «глаз» — грузим полный номер
                GestureDetector(
                  onTap: _loadingNumber ? null : _toggleFullNumber,
                  child: Row(
                    children: [
                      if (_loadingNumber)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white70),
                          ),
                        )
                      else
                        Text(
                          display,
                          style: const TextStyle(color: Colors.white, fontSize: 17, letterSpacing: 2),
                        ),
                      const SizedBox(width: 8),
                      Icon(
                        _showFullNumber ? Icons.visibility_off : Icons.visibility,
                        color: Colors.white70,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  balance,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                Text(
                  brandLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------- ОБРАТНАЯ СТОРОНА ----------
  Widget _buildBack() {
    final card = widget.card;
    final cvv = _cvvOf(card);

    return _cardShell(
      gradient: _gradientFor(card.cardType),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(height: 36, margin: const EdgeInsets.only(top: 4), color: Colors.black),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    color: Colors.white,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: const Text('Authorized signature',
                        style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 40,
                  width: 60,
                  color: Colors.white,
                  alignment: Alignment.center,
                  child: Text(
                    cvv,
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Customer service: 1900 8989',
                style: TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  // ---------- ОБЩАЯ ОБОЛОЧКА ----------
  Widget _cardShell({required List<Color> gradient, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: gradient[0].withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)),
            ),
          ),
          child,
        ],
      ),
    );
  }

  // ---------- ГРАДИЕНТ ПО ТИПУ КАРТЫ ----------
  List<Color> _gradientFor(String type) {
    final t = type.toLowerCase();
    if (t.contains('master')) {
      return const [Color(0xFFF6B23D), Color(0xFFF59E0B)];
    }
    if (t.contains('mir') || t.contains('мир')) {
      return const [Color(0xFF4CAF50), Color(0xFF8BC34A)];
    }
    // Visa и всё остальное
    return const [Color(0xFF1A1A4E), Color(0xFF2F7CF6)];
  }

  String _formatFull(String raw) {
    final clean = raw.replaceAll(' ', '');
    final chunks = <String>[];
    for (var i = 0; i < clean.length; i += 4) {
      chunks.add(clean.substring(i, (i + 4 > clean.length) ? clean.length : i + 4));
    }
    return chunks.join(' ');
  }

  String _cvvOf(Card card) {
    final number = _fullNumber ?? card.cardNumber;
    if (number != null && number.length >= 3) {
      return number.substring(number.length - 3);
    }
    return '***';
  }
}