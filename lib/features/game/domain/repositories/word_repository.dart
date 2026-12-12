abstract interface class WordRepository {
  Future<List<String>> loadWords(String languageCode);
}
