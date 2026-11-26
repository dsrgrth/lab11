import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  runApp(const AsyncStoreApp());
}

class AsyncStoreApp extends StatelessWidget {
  const AsyncStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Лаб 11 — Асинхронне програмування',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const StoreScreen(),
    );
  }
}

class UserInfo {
  final String name;
  final String email;
  final String city;

  const UserInfo({
    required this.name,
    required this.email,
    required this.city,
  });
}

class ProductItem {
  final String title;
  final double price;

  const ProductItem({
    required this.title,
    required this.price,
  });
}

class OrderItem {
  final String id;
  final String summary;
  final double total;

  const OrderItem({
    required this.id,
    required this.summary,
    required this.total,
  });
}

class StoreApiService {
  Future<UserInfo> getUser({bool simulateError = false}) async {
    await Future.delayed(const Duration(seconds: 2));
    if (simulateError) {
      throw TimeoutException('Не вдалося отримати профіль користувача');
    }
    return const UserInfo(
      name: 'Вікторія Яцків',
      email: 'vika.store@example.com',
      city: 'Луцьк',
    );
  }

  Future<List<ProductItem>> getProducts({bool simulateError = false}) async {
    await Future.delayed(const Duration(seconds: 3));
    if (simulateError) {
      throw Exception('Сервіс каталогу товарів тимчасово недоступний');
    }
    return const [
      ProductItem(title: 'Бездротові навушники', price: 1499.0),
      ProductItem(title: 'Механічна клавіатура', price: 2350.0),
      ProductItem(title: 'USB-C хаб', price: 780.0),
    ];
  }

  Future<List<OrderItem>> getOrders({bool simulateError = false}) async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (simulateError) {
      throw Exception('Помилка завантаження історії замовлень');
    }
    return const [
      OrderItem(
        id: '#1042',
        summary: 'Бездротові навушники × 1',
        total: 1499.0,
      ),
      OrderItem(
        id: '#1019',
        summary: 'USB-C хаб × 2',
        total: 1560.0,
      ),
    ];
  }
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final StoreApiService _api = StoreApiService();

  bool _isLoading = false;
  bool _simulateError = false;
  String? _errorMessage;
  String _executionMode = '';

  UserInfo? _user;
  List<ProductItem> _products = [];
  List<OrderItem> _orders = [];

  Future<void> _loadSequential() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _executionMode = 'Послідовне завантаження (await по черзі)';
    });

    try {
      final user = await _api.getUser(simulateError: _simulateError);
      final products = await _api.getProducts(simulateError: _simulateError);
      final orders = await _api.getOrders(simulateError: _simulateError);

      if (!mounted) return;
      setState(() {
        _user = user;
        _products = products;
        _orders = orders;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadConcurrent() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _executionMode = 'Конкурентне завантаження (Future.wait)';
    });

    try {
      final results = await Future.wait<dynamic>([
        _api.getUser(simulateError: _simulateError),
        _api.getProducts(simulateError: _simulateError),
        _api.getOrders(simulateError: _simulateError),
      ]);

      if (!mounted) return;
      setState(() {
        _user = results[0] as UserInfo;
        _products = results[1] as List<ProductItem>;
        _orders = results[2] as List<OrderItem>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Магазин — Асинхронність'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              title: const Text('Імітувати помилку запиту'),
              value: _simulateError,
              onChanged: _isLoading
                  ? null
                  : (value) => setState(() => _simulateError = value),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isLoading ? null : _loadConcurrent,
              child: const Text('Завантажити конкурентно (Future.wait)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _isLoading ? null : _loadSequential,
              child: const Text('Завантажити послідовно (async/await)'),
            ),
            const SizedBox(height: 16),
            if (_executionMode.isNotEmpty)
              Text(
                'Режим: $_executionMode',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Помилка: $_errorMessage',
                    style: TextStyle(color: Colors.red.shade900),
                  ),
                ),
              )
            else ...[
                _buildUserCard(),
                const SizedBox(height: 12),
                _buildProductsCard(),
                const SizedBox(height: 12),
                _buildOrdersCard(),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    final user = _user;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Користувач',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            if (user == null)
              const Text('Дані ще не завантажено')
            else ...[
              Text('Ім’я: ${user.name}'),
              Text('Email: ${user.email}'),
              Text('Місто: ${user.city}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Товари',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            if (_products.isEmpty)
              const Text('Список товарів порожній')
            else
              ..._products.map(
                    (p) => Text('• ${p.title} — ${p.price.toStringAsFixed(0)} грн'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Історія замовлень',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            if (_orders.isEmpty)
              const Text('Замовлень ще немає')
            else
              ..._orders.map(
                    (o) => Text(
                  '• Замовлення ${o.id}: ${o.summary} (${o.total.toStringAsFixed(0)} грн)',
                ),
              ),
          ],
        ),
      ),
    );
  }
}