import 'dart:convert';
import 'package:flutter/services.dart';

import '../../domain/repositories/word_repository.dart';

class AssetWordRepository implements WordRepository {
  const AssetWordRepository();

  @override
  Future<List<String>> loadWords(String languageCode) async {
    final asset = languageCode == 'ar'
        ? 'assets/words/ar.json'
        : 'assets/words/en.json';
    try {
      final decoded = jsonDecode(await rootBundle.loadString(asset));
      if (decoded is! Map<String, dynamic> ||
          decoded['words'] is! List<dynamic>) {
        throw const FormatException('Invalid word database format.');
      }
      final seen = <String>{};
      final words = <String>[];
      for (final raw in decoded['words'] as List<dynamic>) {
        if (raw is! String) continue;
        final word = raw.trim();
        if (word.isEmpty || word.length > 32 || RegExp(r'\s').hasMatch(word))
          continue;
        if (seen.add(word.toLowerCase())) words.add(word);
      }
      if (words.length < 25)
        throw const FormatException('Not enough valid words.');
      return List.unmodifiable(words);
    } catch (_) {
      return languageCode == 'ar' ? _arabicFallback : _englishFallback;
    }
  }

  static const _englishFallback = <String>[
    'Apple',
    'Bridge',
    'Candle',
    'Desert',
    'Eagle',
    'Forest',
    'Garden',
    'Harbor',
    'Island',
    'Jasmine',
    'Key',
    'Lantern',
    'Mountain',
    'Night',
    'Olive',
    'Palace',
    'Queen',
    'River',
    'Shadow',
    'Temple',
    'Umbrella',
    'Valley',
    'Window',
    'Clock',
    'Book',
  ];
  static const _arabicFallback = <String>[
    'تفاحة',
    'جسر',
    'شمعة',
    'صحراء',
    'نسر',
    'غابة',
    'حديقة',
    'ميناء',
    'جزيرة',
    'ياسمين',
    'مفتاح',
    'فانوس',
    'جبل',
    'ليل',
    'زيتون',
    'قصر',
    'ملكة',
    'نهر',
    'ظل',
    'معبد',
    'مظلة',
    'وادي',
    'نافذة',
    'ساعة',
    'كتاب',
  ];
}
