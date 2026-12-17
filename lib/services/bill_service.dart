import 'dart:convert';

import 'package:fin_pay/models/bill_provider.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';
import '../models/tax_bill.dart';
import '../models/bill_profile.dart';

class BillService {
  final _client = ApiClient();

  /// Получить профили плательщика
  Future<List<BillProfile>> getProfiles() async {
    final res = await _client.get('/api/bills/profiles');
    final List<dynamic> items = res['data'] ?? [];
    return items.map((json) => BillProfile.fromJson(json)).toList();
  }

  /// GET /api/bills/find?code=...&provider_id=...
  Future<Map<String, dynamic>> findBillByCode({
    required String code,
    required String providerId,
  }) async {
    final res = await _client.get('/api/bills/find', query: {
      'code': code,
      'provider_id': providerId,
    });
    return Map<String, dynamic>.from(res['data']);
  }

  /// GET /api/bills/payments-history?type=electric
  Future<List<Map<String, dynamic>>> getPaymentHistory({String? type}) async {
    final query = <String, String>{};
    if (type != null) query['type'] = type;

    final res = await _client.get('/api/bills/payments-history', query: query);
    final List<dynamic> items = res['data'] ?? [];
    return items.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Оплатить счёт
  Future<Map<String, dynamic>> payBill({
    required String billId,
    required String accountId,
    required double amount,
    required String otpCode,
  }) async {
    try {
      final res = await _client.post('/api/bills/pay', body: {
        'bill_id': billId,
        'account_id': accountId,
        'amount': amount,
        'otp_code': otpCode,
      });
      return {'success': true, 'data': res['data']};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Оплатить налог
  Future<Map<String, dynamic>> payTax({
    required String taxBillId,
    required String accountId,
    required double amount,
    required String otpCode,
  }) async {
    try {
      final res = await _client.post('/api/bills/pay', body: {
        'tax_bill_id': taxBillId,
        'account_id': accountId,
        'amount': amount,
        'otp_code': otpCode,
      });
      return {'success': true, 'data': res['data']};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Получить список налоговых счетов пользователя
  Future<List<TaxBill>> getTaxBills() async {
    try {
      final res = await _client.get('/api/tax-bills');
      final List<dynamic> items = res['data'] ?? [];
      return items.map((json) => TaxBill.fromJson(json)).toList();
    } catch (e) {
      return _getDemoTaxBills();
    }
  }

  /// GET /api/bill-providers?type=electric|water|internet|tax
  Future<List<BillProvider>> getProviders(String type) async {
    final res = await _client.get('/api/bill-providers', query: {'type': type});
    final List<dynamic> items = res['data'] ?? [];
    return items.map((json) => BillProvider.fromJson(json)).toList();
  }

  List<TaxBill> _getDemoTaxBills() {
    return [
      TaxBill(
        id: 'tax1',
        userId: 'user1',
        taxType: 'property',
        taxAuthority: 'ИФНС № 5 по г. Москве',
        userTaxId: '771234567890',
        assessmentYear: 2025,
        objectDescription: 'Квартира 65м²',
        assessedAmount: 12500,
        penalty: 0,
        discount: 0,
        totalAmount: 12500,
        currency: 'RUB',
        status: 'pending',
        issueDate: '2026-09-01',
        dueDate: '2026-12-01',
        createdAt: '2026-09-01',
      ),
    ];
  }
}