import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/menu_item.dart';
import '../models/sale_item.dart';

class ApiService {
  static const String baseUrl = 'https://core.gateway.apiplatform.io/v1';

  static const Map<String, String> headers = {
    'apikey': 'WroK6tWEFqf6lOtO7J1qJPXCZUc8Ai24',
    'pkey': '3feee3f13ffecbc23fdcb845d0b9359a',
    'Content-Type': 'application/json',
  };

  static Future<List<MenuItem>> fetchMenuItems() async {
    final response = await http.get(
      Uri.parse('$baseUrl/testItem'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => MenuItem.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load menu items: ${response.statusCode}');
    }
  }

  static Future<void> addSale(String item, double price, String imageUrl) async {
    final body = {
      'item': item,
      'price': price.toInt(),
      'imageUrl': imageUrl,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    final response = await http.post(
      Uri.parse('$baseUrl/testItemLogs'),
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Failed to log sale: ${response.body}');
    }
  }

  static Future<List<SaleItem>> fetchSalesHistory() async {
    final response = await http.get(
      Uri.parse('$baseUrl/testItemLogs'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => SaleItem.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load sales history');
    }
  }

  static Future<List<SaleItem>> fetchAllSales() async {
    final response = await http.get(
      Uri.parse('$baseUrl/testItemLogs'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => SaleItem.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load sales');
    }
  }

  static Future<void> deleteSale(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/testItemLogs/$id'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete sale: ${response.body}');
    }
  }



}
