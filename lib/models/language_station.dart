enum StudyLanguage {
  en('İngilizce', 'english'),
  de('Almanca', 'german'),
  fr('Fransızca', 'french'),
  es('İspanyolca', 'spanish'),
  it('İtalyanca', 'italian'),
  pt('Portekizce', 'portuguese'),
  ja('Japonca', 'japanese'),
  ko('Korece', 'korean'),
  ar('Arapça', 'arabic'),
  tr('Türkçe', 'turkish');

  final String label, directoryName;
  const StudyLanguage(this.label, this.directoryName);
  bool matches(Map<String, dynamic> row) {
    Set<String> tokens(String key) => (row[key]?.toString().toLowerCase() ?? '')
        .split(',')
        .map((v) => v.trim())
        .toSet();
    return tokens('language').contains(directoryName) ||
        tokens('languagecodes').contains(name);
  }
}

class LanguageStation {
  final String name, url, country;
  final List<String> tags;
  LanguageStation.fromJson(Map<String, dynamic> row)
    : name = row['name'].toString().trim(),
      url = row['url_resolved'].toString().trim(),
      country = row['countrycode']?.toString().toUpperCase() ?? '',
      tags = (row['tags']?.toString() ?? '')
          .toLowerCase()
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
  bool get spoken => tags.any(
    {
      'talk',
      'news',
      'speech',
      'culture',
      'information',
      'public radio',
      'current affairs',
    }.contains,
  );
}
