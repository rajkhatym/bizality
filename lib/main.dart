import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/sales/pages/pos_page.dart';
import 'features/inventory/pages/inventory_page.dart';
import 'features/deliveries/pages/deliveries_page.dart';
import 'features/reports/pages/reports_page.dart';

void main() {
  runApp(
    const ProviderScope(
      child: BizalityApp(),
    ),
  );
}

class BizalityApp extends StatelessWidget {
  const BizalityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bizality',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF667EEA),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

// Simple Login Page
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    final phone = _phoneController.text;
    final password = _passwordController.text;

    // Simple mock authentication
    if (phone == '0712345678' && password == 'password123') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid credentials')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo/Title
              const Icon(
                Icons.business_center,
                size: 80,
                color: Color(0xFF667EEA),
              ),
              const SizedBox(height: 16),
              const Text(
                'BIZALITY',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF667EEA),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Business Management System',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 48),
              
              // Phone field
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              
              // Password field
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock),
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 24),
              
              // Login button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _login,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                  child: const Text('Sign In'),
                ),
              ),
              const SizedBox(height: 16),
              
              // Test credentials
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  children: [
                    Text(
                      'Test Credentials:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 4),
                    Text('Phone: 0712345678'),
                    Text('Password: password123'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Simple Home Page
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bizality - Dashboard'),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: [
          _buildDashboardCard(
            context,
            'Sales',
            Icons.point_of_sale,
            Colors.green,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesPage())),
          ),
          _buildDashboardCard(
            context,
            'Inventory',
            Icons.inventory_2,
            Colors.blue,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryPage())),
          ),
          _buildDashboardCard(
            context,
            'Deliveries',
            Icons.local_shipping,
            Colors.orange,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeliveriesPage())),
          ),
          _buildDashboardCard(
            context,
            'Reports',
            Icons.analytics,
            Colors.purple,
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsPage())),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}


// Sales Page redirects to POS
class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const POSPage();
  }
}

// InventoryPage now imported from features/inventory

// DeliveriesPage now imported from features/deliveries

// ReportsPage now imported from features/reports
