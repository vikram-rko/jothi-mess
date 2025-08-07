import 'package:flutter/material.dart';
import '../models/sale_item.dart';
import '../services/api_service.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  late Future<List<SaleItem>> _futureSales;
  List<SaleItem> _allSales = [];
  List<SaleItem> _filteredSales = [];

  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Today', 'Last 7 Days', 'This Month', 'Custom Range'];

  DateTime? _customStartDate;
  DateTime? _customEndDate;

  @override
  void initState() {
    super.initState();
    _futureSales = _loadSales();
  }

  Future<List<SaleItem>> _loadSales() async {
    final sales = await ApiService.fetchSalesHistory();
    sales.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _allSales = sales;
    _applyFilter(_selectedFilter);
    return sales;
  }

  void _applyFilter(String filter) async {
    final now = DateTime.now();
    _selectedFilter = filter;

    if (filter == 'Custom Range') {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: DateTime.now(),
      );

      if (picked == null) {
        setState(() {
          _selectedFilter = 'All';
          _filteredSales = [..._allSales];
        });
        return;
      }

      _customStartDate = picked.start;
      _customEndDate = picked.end;

      setState(() {
        _filteredSales = _allSales.where((sale) {
          final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
          return date.isAfter(_customStartDate!.subtract(const Duration(days: 1))) &&
                 date.isBefore(_customEndDate!.add(const Duration(days: 1)));
        }).toList();
      });
    } else {
      setState(() {
        if (filter == 'Today') {
          _filteredSales = _allSales.where((sale) {
            final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
            return date.year == now.year && date.month == now.month && date.day == now.day;
          }).toList();
        } else if (filter == 'Last 7 Days') {
          final weekAgo = now.subtract(const Duration(days: 7));
          _filteredSales = _allSales.where((sale) {
            final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
            return date.isAfter(weekAgo);
          }).toList();
        } else if (filter == 'This Month') {
          _filteredSales = _allSales.where((sale) {
            final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
            return date.year == now.year && date.month == now.month;
          }).toList();
        } else {
          _filteredSales = [..._allSales];
        }
      });
    }
  }

  Future<void> _deleteSale(int id, int index) async {
    try {
      await ApiService.deleteSale(id);
      setState(() {
        _allSales.removeWhere((sale) => sale.id == id);
        _applyFilter(_selectedFilter);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sale deleted')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SaleItem>>(
      future: _futureSales,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (_filteredSales.isEmpty) {
          return Column(
            children: [
              _buildFilterChips(),
              const Expanded(child: Center(child: Text('No sales found.')))
            ],
          );
        }

        double totalAmount = _filteredSales.fold(
            0, (sum, sale) => sum + sale.price);

        return Column(
          children: [
            _buildFilterChips(),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: Text(
                  'Total Sales: ₹ ${totalAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _filteredSales.length,
                itemBuilder: (context, index) {
                  final sale = _filteredSales[index];
                  return Dismissible(
                    key: Key(sale.id.toString()),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      padding: const EdgeInsets.only(left: 20),
                      alignment: Alignment.centerLeft,
                      color: Colors.red,
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _deleteSale(sale.id, index),
                    child: Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            sale.imageUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (context, _, __) =>
                                const Icon(Icons.image_not_supported),
                          ),
                        ),
                        title: Text(sale.item),
                        subtitle: Text(sale.formattedDate),
                        trailing: Text(
                          '₹ ${sale.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: _filters.map((filter) {
          final isSelected = filter == _selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (_) => _applyFilter(filter),
              selectedColor: Theme.of(context).colorScheme.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
