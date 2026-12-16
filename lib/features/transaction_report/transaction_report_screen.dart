import 'package:flutter/material.dart' hide Card;
import 'package:fl_chart/fl_chart.dart';
import '../../models/card.dart';
import '../../models/transaction.dart';
import '../../services/card_service.dart';
import '../../services/transaction_service.dart';
import '../../services/stats_service.dart';

class TransactionReportScreen extends StatefulWidget {
  const TransactionReportScreen({super.key});

  @override
  State<TransactionReportScreen> createState() => _TransactionReportScreenState();
}

class _TransactionReportScreenState extends State<TransactionReportScreen> {
  final _cardService = CardService();
  final _txService = TransactionService();
  final _statsService = StatsService();

  List<Card> _cards = [];
  Map<String, List<Transaction>> _transactionsByCard = {};
  Map<String, List<Map<String, dynamic>>> _statsByCard = {};

  bool _loading = true;
  int _currentCardIndex = 0;
  int _selectedMonth = DateTime.now().month - 1; // 0-based индекс

  static const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _cardService.getCards(),
        _txService.getTransactions(limit: 200), // Увеличил лимит, чтобы захватить историю
      ]);
      if (mounted) {
        setState(() {
          _cards = (results[0] as List<Map<String, dynamic>>)
              .map((e) => Card.fromJson(e))
              .toList();
          final allTx = results[1] as List<Transaction>;

          _transactionsByCard.clear();
          for (final card in _cards) {
            _transactionsByCard[card.id] = allTx
                .where((t) => t.accountId == card.id)
                .toList();
          }
          _loading = false;
        });

        if (_cards.isNotEmpty) {
          _loadStatsForCard(_cards.first);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadStatsForCard(Card card) async {
    if (_statsByCard.containsKey(card.id)) return;
    try {
      final stats = await _statsService.getMonthlyStats(cardId: card.id);
      if (mounted) {
        setState(() {
          _statsByCard[card.id] = stats;
        });
      }
    } catch (e) {
      debugPrint('Stats load error for ${card.id}: $e');
    }
  }

  Card? get _currentCard => _cards.isNotEmpty && _currentCardIndex < _cards.length
      ? _cards[_currentCardIndex]
      : null;

  List<Transaction> get _currentTransactions => _currentCard != null
      ? _transactionsByCard[_currentCard!.id] ?? []
      : [];

  List<Map<String, dynamic>> get _currentStats => _currentCard != null
      ? _statsByCard[_currentCard!.id] ?? []
      : [];

  double get _totalBalance {
    if (_currentStats.isEmpty) return 0;
    return _currentStats.fold<double>(
      0,
          (sum, m) => sum + (m['income'] as num) - (m['expense'] as num),
    );
  }

  // === Транзакции выбранного месяца ===
  List<Transaction> get _selectedMonthTransactions {
    return _currentTransactions.where((t) {
      try {
        final date = DateTime.parse(t.createdAt);
        // _selectedMonth — 0-based, DateTime.month — 1-based
        return date.month == _selectedMonth + 1;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B2F9F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Transaction report',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
          ? const Center(child: Text('Нет карт'))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildCardsStack(),
            const SizedBox(height: 24),
            _buildBalanceChart(),
            const SizedBox(height: 24),
            _buildTransactionsList(),
          ],
        ),
      ),
    );
  }

  // === Стопка карт ===
  Widget _buildCardsStack() {
    return SizedBox(
      height: 200,
      child: PageView.builder(
        itemCount: _cards.length,
        onPageChanged: (i) {
          setState(() {
            _currentCardIndex = i;
            _selectedMonth = DateTime.now().month - 1; // Сбрасываем на текущий месяц
          });
          _loadStatsForCard(_cards[i]);
        },
        padEnds: false,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _buildCard(_cards[index]),
          );
        },
      ),
    );
  }

  Widget _buildCard(Card card) {
    final colors = _gradientFor(card.cardType);
    final holder = card.holderName ?? 'Card Holder';
    final brand = card.cardType.toUpperCase();
    final number = card.maskedNumber ??
        '4756 •••• •••• ${card.last4Digits ?? '9018'}';

    return Container(
      height: 200,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: colors[0].withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30, top: -30,
            child: Container(
              width: 160, height: 160,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.25)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(holder, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(card.cardType, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    const SizedBox(height: 16),
                    Text(number, style: const TextStyle(color: Colors.white, fontSize: 17, letterSpacing: 2)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('\$${card.balance.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    _buildBrandLogo(brand),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _gradientFor(String type) {
    final t = type.toLowerCase();
    if (t.contains('master')) {
      return const [Color(0xFFF6B23D), Color(0xFFF59E0B)];
    }
    if (t.contains('mir') || t.contains('мир')) {
      return const [Color(0xFF4CAF50), Color(0xFF8BC34A)];
    }
    return const [Color(0xFF1A1A4E), Color(0xFF2F7CF6)];
  }

  Widget _buildBrandLogo(String brand) {
    final b = brand.toLowerCase();
    if (b.contains('master')) {
      return Stack(
        children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.6)),
            ),
          ),
        ],
      );
    }
    return Text(brand, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic));
  }

  // === График баланса ===
  Widget _buildBalanceChart() {
    if (_currentStats.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Нет статистики')));
    }

    double maxY = 0;
    for (final m in _currentStats) {
      final income = (m['income'] as num).toDouble();
      final expense = (m['expense'] as num).toDouble();
      if (income > maxY) maxY = income;
      if (expense > maxY) maxY = expense;
    }
    maxY = maxY > 0 ? maxY * 1.2 : 100;

    // Выбранный месяц для отображения суммы
    final selectedMonthStats = _currentStats[_selectedMonth];
    final monthIncome = (selectedMonthStats['income'] as num).toDouble();
    final monthExpense = (selectedMonthStats['expense'] as num).toDouble();
    final monthBalance = monthIncome - monthExpense;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_monthNames[_selectedMonth],
                  style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              children: [
                TextSpan(
                  text: monthBalance.toStringAsFixed(0),
                  style: TextStyle(
                    color: monthBalance >= 0 ? const Color(0xFF3B2F9F) : Colors.pink,
                  ),
                ),
                const TextSpan(text: ' USD', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _buildLegendItem('Income', monthIncome, const Color(0xFF3B2F9F)),
              const SizedBox(width: 16),
              _buildLegendItem('Expense', monthExpense, Colors.pink),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                minY: -maxY / 2,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    // Тап по столбцу — выбираем месяц
                    if (event is FlTapUpEvent && response?.spot != null) {
                      final idx = response!.spot!.touchedBarGroupIndex;
                      if (idx >= 0 && idx < 12) {
                        setState(() => _selectedMonth = idx);
                      }
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final isIncome = rodIndex == 0;
                      return BarTooltipItem(
                        '${isIncome ? 'Income' : 'Expense'}: \$${rod.toY.abs().toStringAsFixed(0)}',
                        TextStyle(color: isIncome ? Colors.white : Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),
                barGroups: _currentStats.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final m = entry.value;
                  final isSelected = idx == _selectedMonth;
                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: (m['income'] as num).toDouble(),
                        color: isSelected ? const Color(0xFF3B2F9F) : const Color(0xFF3B2F9F).withOpacity(0.4),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: -(m['expense'] as num).toDouble(),
                        color: isSelected ? Colors.pink : Colors.pink.withOpacity(0.4),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= _monthNames.length) return const SizedBox.shrink();
                        final isSelected = idx == _selectedMonth;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedMonth = idx),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(_monthNames[idx],
                                style: TextStyle(
                                  color: isSelected ? const Color(0xFF3B2F9F) : Colors.grey,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 12,
                                )),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey[200]!, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, double value, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('$label: \$${value.toStringAsFixed(0)}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  // === Список транзакций выбранного месяца ===
  Widget _buildTransactionsList() {
    final monthlyTx = _selectedMonthTransactions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_monthNames[_selectedMonth]} transactions (${monthlyTx.length})',
          style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (monthlyTx.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('No transactions for this month')))
        else
          ...monthlyTx.map((t) => _buildTransactionTile(t)),
      ],
    );
  }

  Widget _buildTransactionTile(Transaction tx) {
    final isIncome = tx.isIncome;
    final color = _colorForCategory(tx.categoryName ?? '');
    final icon = _iconForCategory(tx.categoryName ?? tx.counterpartyName ?? '');
    final statusText = tx.status == 'completed' ? 'Successfully' : 'Unsuccessfully';

    // Формат даты: "05 Apr"
    String formattedDate = '';
    try {
      final date = DateTime.parse(tx.createdAt);
      formattedDate = '${date.day.toString().padLeft(2, '0')} ${_monthNames[date.month - 1]}';
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[200]!, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.counterpartyName ?? tx.categoryName ?? 'Transaction',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('$statusText · $formattedDate', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'}\$${tx.amount.abs().toStringAsFixed(0)}',
            style: TextStyle(
              color: isIncome ? const Color(0xFF3B2F9F) : Colors.pink,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('water')) return const Color(0xFF3B2F9F);
    if (lower.contains('electric')) return const Color(0xFF2196F3);
    if (lower.contains('internet')) return const Color(0xFF4DB6AC);
    if (lower.contains('income') || lower.contains('salary')) return const Color(0xFFE91E63);
    if (lower.contains('jane')) return const Color(0xFFFF9800);
    return const Color(0xFF9C27B0);
  }

  IconData _iconForCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('water')) return Icons.water_drop;
    if (lower.contains('electric')) return Icons.bolt;
    if (lower.contains('internet')) return Icons.wifi;
    if (lower.contains('income') || lower.contains('salary')) return Icons.attach_money;
    if (lower.contains('jane') || lower.contains('transfer')) return Icons.swap_horiz;
    return Icons.receipt_long;
  }
}