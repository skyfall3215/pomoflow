import 'dart:math';

/// Generates LocalSend-style friendly two-word Turkish device aliases
/// (`"<Adjective> <Noun>"`) from curated nature and animal word lists.
class DeviceNameGenerator {
  DeviceNameGenerator._();

  static const List<String> adjectives = [
    'Sakin',
    'Kızıl',
    'Mavi',
    'Hızlı',
    'Parlak',
    'Sessiz',
    'Derin',
    'Gümüş',
    'Altın',
    'Kuzey',
    'Güney',
    'Yeşil',
    'Berrak',
    'Serin',
    'Ilık',
    'Duru',
    'Yüce',
    'Çevik',
    'Özgür',
    'Dingin',
    'Taze',
    'Keskin',
    'Zümrüt',
    'Kehribar',
    'Sedef',
    'Sisli',
    'Yıldızlı',
    'Uzak',
    'Dinç',
    'Şafak',
    'Durgun',
    'Işıltılı',
    'Gür',
    'Bilge',
    'Atik',
    'Ak',
  ];

  static const List<String> nouns = [
    'Tilki',
    'Baykuş',
    'Kartal',
    'Kirpi',
    'Vaşak',
    'Sedir',
    'Porsuk',
    'Geyik',
    'Atmaca',
    'Çınar',
    'Kurt',
    'Şahin',
    'Turna',
    'Balina',
    'Yunus',
    'Ardıç',
    'Ladin',
    'Meşe',
    'Kavak',
    'Kumru',
    'Martı',
    'Sığırcık',
    'Sincap',
    'Kunduz',
    'Ceylan',
    'Karaca',
    'Pars',
    'Leylek',
    'Kuğu',
    'Doruk',
    'Vadi',
    'Nehir',
    'Fırtına',
    'Rüzgar',
    'Pınar',
    'Kaya',
  ];

  static String generate([Random? random]) {
    final rng = random ?? Random();
    final adj = adjectives[rng.nextInt(adjectives.length)];
    final noun = nouns[rng.nextInt(nouns.length)];
    return '$adj $noun';
  }
}
