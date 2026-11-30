import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Validation rule for a parameter.
class ValidationRule {
  final String type;
  final bool required;
  final num? min;
  final num? max;
  final int? minLength;
  final int? maxLength;
  final String? format;
  final List<String>? enumValues;

  const ValidationRule({
    required this.type,
    required this.required,
    this.min,
    this.max,
    this.minLength,
    this.maxLength,
    this.format,
    this.enumValues,
  });
}

/// Exception thrown when parameter validation fails.
class PurchasingpowerValidationException implements Exception {
  final List<String> errors;

  PurchasingpowerValidationException(this.errors);

  @override
  String toString() => 'PurchasingpowerValidationException: ${errors.join("; ")}';
}

/// Format validation patterns.
final _formatPatterns = {
  'email': RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$'),
  'url': RegExp(r'^https?://.+'),
  'ip': RegExp(r'^(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$|^([0-9a-fA-F]{1,4}:){7}[0-9a-fA-F]{1,4}$'),
  'date': RegExp(r'^\d{4}-\d{2}-\d{2}$'),
  'hexColor': RegExp(r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$'),
};

/// Purchasing Power API client.
///
/// For more information, visit: https://apiverve.com/marketplace/purchasingpower?utm_source=dart&utm_medium=referral&utm_content=readme
///
/// Parameters:
/// * [amount] (required) - The dollar amount to convert (0 to 1,000,000,000,000) [min: 0, max: 1000000000000]
/// * [from] (required) - Starting period: a year (YYYY, priced at January of that year) or a month (YYYY-MM). Data available from 1913-01 [minLength: 4, maxLength: 7]
/// * [to] - Ending period: a year (YYYY, priced at January) or a month (YYYY-MM). Omit for the latest published month [minLength: 4, maxLength: 7]
class PurchasingpowerClient {
  final String apiKey;
  final String baseUrl;
  final http.Client _httpClient;

  /// Validation rules for parameters.
  static final Map<String, ValidationRule> _validationRules = <String, ValidationRule>{
    'amount': ValidationRule(type: 'number', required: true, min: 0, max: 1000000000000),
    'from': ValidationRule(type: 'string', required: true, minLength: 4, maxLength: 7),
    'to': ValidationRule(type: 'string', required: false, minLength: 4, maxLength: 7),
  };

  PurchasingpowerClient(this.apiKey, {
    this.baseUrl = 'https://api.apiverve.com/v1/purchasingpower',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Validates parameters against defined rules.
  /// Throws [PurchasingpowerValidationException] if validation fails.
  void _validateParams(Map<String, dynamic> params) {
    final errors = <String>[];

    for (final entry in _validationRules.entries) {
      final paramName = entry.key;
      final rule = entry.value;
      final value = params[paramName];

      // Check required
      if (rule.required && (value == null || (value is String && value.isEmpty))) {
        errors.add('Required parameter [$paramName] is missing');
        continue;
      }

      if (value == null) continue;

      // Type-specific validation
      if (rule.type == 'integer' || rule.type == 'number') {
        final numValue = value is num ? value : num.tryParse(value.toString());
        if (numValue == null) {
          errors.add('Parameter [$paramName] must be a valid ${rule.type}');
          continue;
        }
        if (rule.min != null && numValue < rule.min!) {
          errors.add('Parameter [$paramName] must be at least ${rule.min}');
        }
        if (rule.max != null && numValue > rule.max!) {
          errors.add('Parameter [$paramName] must be at most ${rule.max}');
        }
      } else if (rule.type == 'string' && value is String) {
        if (rule.minLength != null && value.length < rule.minLength!) {
          errors.add('Parameter [$paramName] must be at least ${rule.minLength} characters');
        }
        if (rule.maxLength != null && value.length > rule.maxLength!) {
          errors.add('Parameter [$paramName] must be at most ${rule.maxLength} characters');
        }
        if (rule.format != null && _formatPatterns.containsKey(rule.format)) {
          if (!_formatPatterns[rule.format]!.hasMatch(value)) {
            errors.add('Parameter [$paramName] must be a valid ${rule.format}');
          }
        }
      }

      // Enum validation
      if (rule.enumValues != null && rule.enumValues!.isNotEmpty) {
        if (!rule.enumValues!.contains(value.toString())) {
          errors.add('Parameter [$paramName] must be one of: ${rule.enumValues!.join(", ")}');
        }
      }
    }

    if (errors.isNotEmpty) {
      throw PurchasingpowerValidationException(errors);
    }
  }

  /// Execute a request to the Purchasing Power API.
  ///
  /// Parameters are validated before sending the request.
  Future<PurchasingpowerResponse> execute(Map<String, dynamic> params) async {
    // Validate parameters
    _validateParams(params);
    if (apiKey.isEmpty) {
      throw PurchasingpowerException('API key is required. Get your API key at: https://apiverve.com');
    }

    try {
      final uri = Uri.parse(baseUrl).replace(
        queryParameters: params.map((key, value) => MapEntry(key, value.toString())),
      );

      final response = await _httpClient.get(
        uri,
        headers: {
          'x-api-key': apiKey,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return PurchasingpowerResponse.fromJson(json);
      } else if (response.statusCode == 401) {
        throw PurchasingpowerException('Invalid API key');
      } else if (response.statusCode == 404) {
        throw PurchasingpowerException('Resource not found');
      } else {
        throw PurchasingpowerException('API error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is PurchasingpowerException) rethrow;
      throw PurchasingpowerException('Request failed: $e');
    }
  }


  /// Close the HTTP client.
  void close() {
    _httpClient.close();
  }
}

/// Exception thrown by the Purchasing Power API client.
class PurchasingpowerException implements Exception {
  final String message;

  PurchasingpowerException(this.message);

  @override
  String toString() => 'PurchasingpowerException: $message';
}
