import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../services/settings_service.dart'; // <--- Добавлен импорт

class AppInfoScreen extends StatefulWidget {
  const AppInfoScreen({super.key});

  @override
  State<AppInfoScreen> createState() => _AppInfoScreenState();
}

class _AppInfoScreenState extends State<AppInfoScreen> {
  final _settingsService = SettingsService(); // <--- Сервис настроек

  String _version = '9.0.2';
  String _buildNumber = '';
  String _language = 'en'; // <--- Состояние для языка
  bool _loadingLang = true;

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
    _loadLanguage(); // <--- Загружаем язык
  }

  Future<void> _loadAppInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _version = packageInfo.version.isNotEmpty ? packageInfo.version : '9.0.2';
          _buildNumber = packageInfo.buildNumber;
        });
      }
    } catch (e) {
      print('Error loading app info: $e');
    }
  }

  // <--- Новый метод для загрузки языка
  Future<void> _loadLanguage() async {
    try {
      final lang = await _settingsService.getLanguage();
      if (mounted) {
        setState(() {
          _language = lang;
          _loadingLang = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading language: $e');
      if (mounted) setState(() => _loadingLang = false);
    }
  }

  // <--- Вспомогательный метод для отображения названия языка
  String get _languageDisplayName {
    switch (_language) {
      case 'ru': return 'Русский';
      case 'en': return 'English';
      case 'es': return 'Español';
      default: return _language.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('App information',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: Column(
        children: [
          const SizedBox(height: 32),
          const Text(
            'CaBank E-mobile Banking',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  _buildInfoRow('Date of manufacture', 'Dec 2026'),
                  const Divider(height: 1),
                  _buildInfoRow('Version', _version),
                  const Divider(height: 1),
                  // <--- ИЗМЕНЕНО: теперь язык динамический
                  _loadingLang
                      ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Language', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      ],
                    ),
                  )
                      : _buildInfoRow('Language', _languageDisplayName),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            Row(
              children: [
                Text(value,
                    style: const TextStyle(color: Color(0xFF3B2F9F), fontSize: 16, fontWeight: FontWeight.w600)),
                if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: Colors.grey[400]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}