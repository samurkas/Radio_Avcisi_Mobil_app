const Map<String, String> _kLanguageTrMap = {
  'turkish': 'Türkçe',
  'english': 'İngilizce',
  'german': 'Almanca',
  'french': 'Fransızca',
  'spanish': 'İspanyolca',
  'italian': 'İtalyanca',
  'portuguese': 'Portekizce',
  'dutch': 'Felemenkçe',
  'swedish': 'İsveççe',
  'norwegian': 'Norveççe',
  'polish': 'Lehçe',
  'greek': 'Yunanca',
  'romanian': 'Rumence',
  'hungarian': 'Macarca',
  'serbian': 'Sırpça',
  'japanese': 'Japonca',
  'korean': 'Korece',
  'hindi': 'Hintçe',
  'indonesian': 'Endonezce',
  'thai': 'Tayca',
  'vietnamese': 'Vietnamca',
  'filipino': 'Filipince',
  'tagalog': 'Tagalogca',
  'malay': 'Malayca',
  'chinese': 'Çince',
  'mandarin': 'Mandarin',
  'kazakh': 'Kazakça',
  'russian': 'Rusça',
  'azerbaijani': 'Azerice',
  'hebrew': 'İbranice',
  'arabic': 'Arapça',
  'swahili': 'Svahili',
  'afrikaans': 'Afrikaans',
  'fijian': 'Fijice',
  'catalan': 'Katalanca',
  'irish': 'İrlandaca',
};

String localizeLanguageTr(String rawLanguage) {
  final parts = rawLanguage
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .take(2)
      .toList();
  if (parts.isEmpty) return '';

  final translated = parts.map((lang) {
    final lower = lang.toLowerCase();
    if (_kLanguageTrMap.containsKey(lower)) {
      return _kLanguageTrMap[lower]!;
    }
    if (lang.length == 1) return lang.toUpperCase();
    return '${lang[0].toUpperCase()}${lang.substring(1)}';
  });

  return translated.join(', ');
}
