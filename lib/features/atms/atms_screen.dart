import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/atm_location.dart';
import '../../services/atm_service.dart';
import '../../services/location_service.dart';

class AtmsScreen extends StatefulWidget {
  const AtmsScreen({super.key});

  @override
  State<AtmsScreen> createState() => _AtmsScreenState();
}

class _AtmsScreenState extends State<AtmsScreen> {
  final _atmService = AtmService();
  final _searchController = TextEditingController();

  List<AtmLocation> _atms = [];
  List<AtmLocation> _filtered = [];
  LatLng? _userPos;
  bool _loading = true;
  String? _error;

  // Дефолтный центр карты — Москва
  static const _defaultCenter = LatLng(55.7558, 37.6173);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pos = await _getUserPosition();
      final all = await _atmService.getAtms();

      // Фильтруем только банкоматы (atm_type == 'atm')
      final atms = all.where((a) => a.atmType == 'atm').toList();
      final list = atms.isNotEmpty ? atms : all;

      if (pos != null) {
        list.sort((a, b) => LocationService.haversine(pos, LatLng(a.latitude, a.longitude))
            .compareTo(LocationService.haversine(pos, LatLng(b.latitude, b.longitude))));
      }

      if (mounted) {
        setState(() {
          _userPos = pos;
          _atms = list;
          _filtered = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  // Проверка разрешения и получение координат (как в branch_screen)
  Future<LatLng?> _getUserPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  void _onSearch(String value) {
    final q = value.toLowerCase();
    setState(() {
      _filtered = _atms.where((a) =>
      a.bankName.toLowerCase().contains(q) ||
          a.address.toLowerCase().contains(q) ||
          (a.city ?? '').toLowerCase().contains(q)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white, // Белый фон, как в отделениях
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text('ATMs', // Заголовок ATMs
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : Stack(
        children: [
          // Карта
          Positioned.fill(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _userPos ?? _defaultCenter,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.finpay.app',
                ),
                MarkerLayer(
                  markers: [
                    if (_userPos != null)
                      Marker(
                        point: _userPos!,
                        width: 30,
                        height: 30,
                        child: const Icon(Icons.navigation, color: Colors.red, size: 30),
                      ),
                    // SVG-маркеры для банкоматов
                    ..._filtered.map((a) => Marker(
                      point: LatLng(a.latitude, a.longitude),
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: SvgPicture.asset(
                        'assets/images/icons/pin.svg',
                        width: 36,
                        height: 36,
                        placeholderBuilder: (context) =>
                        const Icon(Icons.local_atm, color: Color(0xFF00BCD4), size: 36),
                      ),
                    )),
                  ],
                ),
              ],
            ),
          ),

          DraggableScrollableSheet(
            initialChildSize: 0.45,
            minChildSize: 0.25,
            maxChildSize: 0.85,
            builder: (context, scrollController) => Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 15),
                ],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearch,
                      decoration: InputDecoration(
                        hintText: 'Bank',
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () {
                            _searchController.clear();
                            _onSearch('');
                          },
                        )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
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
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _filtered.isEmpty
                        ? const Center(child: Text('Банкоматы не найдены'))
                        : ListView.separated(
                      controller: scrollController,
                      itemCount: _filtered.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: Colors.grey[200],
                      ),
                      itemBuilder: (context, i) => _atmTile(_filtered[i]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _atmTile(AtmLocation a) {
    final dist = _userPos != null
        ? LocationService.formatDistance(LocationService.haversine(
        _userPos!, LatLng(a.latitude, a.longitude)))
        : '';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: SvgPicture.asset(
        'assets/images/icons/pin.svg',
        width: 24,
        height: 24,
        placeholderBuilder: (context) => const Icon(Icons.place, color: Color(0xFF3B2F9F), size: 24),
      ),
      title: Text(
        '${a.bankName} ${a.address}',
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      // ИЗМЕНЕНО: убран subtitle (список функций/услуг)
      trailing: dist.isNotEmpty
          ? Text(dist, style: TextStyle(color: Colors.grey[600], fontSize: 13))
          : null,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}