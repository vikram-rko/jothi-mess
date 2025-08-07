import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/sale_item.dart';
import '../services/api_service.dart';

enum FilterRange { today, week, month }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<SaleItem>> _futureSales;
  FilterRange _selectedRange = FilterRange.today;

  @override
  void initState() {
    super.initState();
    _futureSales = ApiService.fetchAllSales();
  }

  DateTime get _now => DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<SaleItem> _filterSales(List<SaleItem> sales, FilterRange range) {
    final now = _now;
    return sales.where((sale) {
      final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
      switch (range) {
        case FilterRange.today:
          return _isSameDay(date, now);
        case FilterRange.week:
          return date.isAfter(now.subtract(const Duration(days: 7)));
        case FilterRange.month:
          return date.isAfter(now.subtract(const Duration(days: 30)));
      }
    }).toList();
  }

  double _totalRevenue(List<SaleItem> sales) =>
      sales.fold(0.0, (sum, s) => sum + s.price);

  List<BarChartGroupData> _buildChartData(List<SaleItem> sales) {
    final now = _now;
    final Map<int, double> daySales = {
      for (var i = 6; i >= 0; i--) i: 0.0
    };

    for (var sale in sales) {
      final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
      final diff = now.difference(date).inDays;
      if (diff >= 0 && diff < 7) {
        daySales[diff] = daySales[diff]! + sale.price;
      }
    }

    return daySales.entries.map((entry) {
      return BarChartGroupData(
        x: 6 - entry.key,
        barRods: [
          BarChartRodData(
            toY: entry.value,
            width: 14,
            borderRadius: BorderRadius.circular(4),
            color: Colors.deepOrange,
          ),
        ],
      );
    }).toList();
  }

  Widget _buildFilterChips() {
    return Wrap(
      spacing: 10,
      children: FilterRange.values.map((range) {
        return ChoiceChip(
          label: Text(range.name.toUpperCase()),
          selected: _selectedRange == range,
          onSelected: (_) => setState(() => _selectedRange = range),
        );
      }).toList(),
    );
  }

  String _compareText(double current, double previous) {
    if (previous == 0) return 'No data to compare';
    final diff = current - previous;
    final percent = (diff / previous * 100).toStringAsFixed(1);
    final symbol = diff >= 0 ? '+' : '-';
    final trend = diff >= 0 ? '↑' : '↓';
    return '$trend $symbol₹${diff.abs().toStringAsFixed(2)} ($percent%) vs previous';
  }

  List<Widget> _buildItemTrendCharts(List<SaleItem> sales) {
    final now = _now;
    final Map<String, Map<int, int>> itemDayCount = {};

    for (var sale in sales) {
      final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
      final diff = now.difference(date).inDays;
      if (diff >= 0 && diff < 7) {
        itemDayCount.putIfAbsent(sale.item, () => {for (var i = 0; i < 7; i++) i: 0});
        itemDayCount[sale.item]![diff] = itemDayCount[sale.item]![diff]! + 1;
      }
    }

    return itemDayCount.entries.map((entry) {
      final itemName = entry.key;
      final data = entry.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(itemName, style: const TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final date = now.subtract(Duration(days: 6 - value.toInt()));
                        return Text(DateFormat('EEE').format(date), style: const TextStyle(fontSize: 10));
                      },
                      reservedSize: 20,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: false),
                barGroups: data.entries.map((e) {
                  return BarChartGroupData(
                    x: 6 - e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.toDouble(),
                        width: 10,
                        color: Colors.teal,
                        borderRadius: BorderRadius.circular(4),
                      )
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      );
    }).toList();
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
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No sales found.'));
        }

        final allSales = snapshot.data!;
        final now = _now;

        final currentSales = _filterSales(allSales, _selectedRange);
        final currentTotal = _totalRevenue(currentSales);

        final previousSales = _filterSales(
          allSales,
          _selectedRange == FilterRange.today
              ? FilterRange.today
              : (_selectedRange == FilterRange.week
                  ? FilterRange.week
                  : FilterRange.month),
        ).where((sale) {
          final date = DateTime.fromMillisecondsSinceEpoch(sale.timestamp);
          final comparisonDate = _selectedRange == FilterRange.today
              ? now.subtract(const Duration(days: 1))
              : _selectedRange == FilterRange.week
                  ? now.subtract(const Duration(days: 14))
                  : now.subtract(const Duration(days: 60));
          return date.isBefore(now.subtract(const Duration(days: 7))) &&
              date.isAfter(comparisonDate);
        }).toList();

        final previousTotal = _totalRevenue(previousSales);

        final itemCounts = <String, int>{};
        for (var sale in currentSales) {
          itemCounts[sale.item] = (itemCounts[sale.item] ?? 0) + 1;
        }
        final topItems = itemCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFilterChips(),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              child: ListTile(
                title: Text(
                  'Total Revenue: ₹${currentTotal.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(_compareText(currentTotal, previousTotal)),
                leading: const Icon(Icons.analytics_outlined, size: 32),
              ),
            ),

            const SizedBox(height: 24),
            const Text('Sales in Last 7 Days', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final date = now.subtract(Duration(days: 6 - value.toInt()));
                          return Text(DateFormat('EEE').format(date), style: const TextStyle(fontSize: 11));
                        },
                        reservedSize: 28,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(show: true),
                  barGroups: _buildChartData(allSales),
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text('Top-Selling Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...topItems.take(3).map((entry) => ListTile(
              leading: const Icon(Icons.star, color: Colors.amber),
              title: Text(entry.key),
              trailing: Text('${entry.value} sold'),
            )),

            const SizedBox(height: 24),
            const Text('Item-wise Trends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ..._buildItemTrendCharts(allSales),
          ],
        );
      },
    );
  }
}
