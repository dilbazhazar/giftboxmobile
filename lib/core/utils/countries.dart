import 'package:flutter/foundation.dart';

/// A country entry for the phone-number picker.
///
/// Flags are emoji rather than image assets: they render natively on both
/// platforms, cost nothing to ship, and stay sharp at any size.
@immutable
class Country {
  const Country({
    required this.isoCode,
    required this.dialCode,
    required this.nameTr,
    required this.nameEn,
    this.nationalLength,
  });

  /// ISO 3166-1 alpha-2, e.g. `TR`.
  final String isoCode;

  /// Without the plus sign, e.g. `90`.
  final String dialCode;

  final String nameTr;
  final String nameEn;

  /// Expected digit count after the dial code, when the country has a single
  /// fixed mobile length. `null` means "accept a sensible range".
  final int? nationalLength;

  /// Regional-indicator pair derived from the ISO code — no asset needed.
  String get flag {
    const base = 0x1F1E6;
    final upper = isoCode.toUpperCase();
    return String.fromCharCode(base + upper.codeUnitAt(0) - 65) +
        String.fromCharCode(base + upper.codeUnitAt(1) - 65);
  }

  String name(String languageCode) => languageCode == 'tr' ? nameTr : nameEn;

  @override
  bool operator ==(Object other) =>
      other is Country && other.isoCode == isoCode;

  @override
  int get hashCode => isoCode.hashCode;
}

abstract final class Countries {
  /// Turkey first — it is the launch market — then alphabetical by Turkish
  /// name. The list covers the markets the app realistically reaches; adding
  /// more is a one-line change.
  static const List<Country> all = [
    Country(
      isoCode: 'TR',
      dialCode: '90',
      nameTr: 'Türkiye',
      nameEn: 'Turkey',
      nationalLength: 10,
    ),
    Country(
      isoCode: 'DE',
      dialCode: '49',
      nameTr: 'Almanya',
      nameEn: 'Germany',
    ),
    Country(
      isoCode: 'US',
      dialCode: '1',
      nameTr: 'Amerika Birleşik Devletleri',
      nameEn: 'United States',
      nationalLength: 10,
    ),
    Country(
      isoCode: 'AR',
      dialCode: '54',
      nameTr: 'Arjantin',
      nameEn: 'Argentina',
    ),
    Country(
      isoCode: 'AL',
      dialCode: '355',
      nameTr: 'Arnavutluk',
      nameEn: 'Albania',
    ),
    Country(
      isoCode: 'AU',
      dialCode: '61',
      nameTr: 'Avustralya',
      nameEn: 'Australia',
    ),
    Country(
      isoCode: 'AT',
      dialCode: '43',
      nameTr: 'Avusturya',
      nameEn: 'Austria',
    ),
    Country(
      isoCode: 'AZ',
      dialCode: '994',
      nameTr: 'Azerbaycan',
      nameEn: 'Azerbaijan',
    ),
    Country(
      isoCode: 'BE',
      dialCode: '32',
      nameTr: 'Belçika',
      nameEn: 'Belgium',
    ),
    Country(
      isoCode: 'AE',
      dialCode: '971',
      nameTr: 'Birleşik Arap Emirlikleri',
      nameEn: 'United Arab Emirates',
    ),
    Country(
      isoCode: 'GB',
      dialCode: '44',
      nameTr: 'Birleşik Krallık',
      nameEn: 'United Kingdom',
    ),
    Country(
      isoCode: 'BA',
      dialCode: '387',
      nameTr: 'Bosna Hersek',
      nameEn: 'Bosnia and Herzegovina',
    ),
    Country(
      isoCode: 'BR',
      dialCode: '55',
      nameTr: 'Brezilya',
      nameEn: 'Brazil',
    ),
    Country(
      isoCode: 'BG',
      dialCode: '359',
      nameTr: 'Bulgaristan',
      nameEn: 'Bulgaria',
    ),
    Country(
      isoCode: 'DZ',
      dialCode: '213',
      nameTr: 'Cezayir',
      nameEn: 'Algeria',
    ),
    Country(isoCode: 'CZ', dialCode: '420', nameTr: 'Çekya', nameEn: 'Czechia'),
    Country(isoCode: 'CN', dialCode: '86', nameTr: 'Çin', nameEn: 'China'),
    Country(
      isoCode: 'DK',
      dialCode: '45',
      nameTr: 'Danimarka',
      nameEn: 'Denmark',
    ),
    Country(
      isoCode: 'ID',
      dialCode: '62',
      nameTr: 'Endonezya',
      nameEn: 'Indonesia',
    ),
    Country(
      isoCode: 'AM',
      dialCode: '374',
      nameTr: 'Ermenistan',
      nameEn: 'Armenia',
    ),
    Country(isoCode: 'MA', dialCode: '212', nameTr: 'Fas', nameEn: 'Morocco'),
    Country(
      isoCode: 'MK',
      dialCode: '389',
      nameTr: 'Kuzey Makedonya',
      nameEn: 'North Macedonia',
    ),
    Country(
      isoCode: 'FI',
      dialCode: '358',
      nameTr: 'Finlandiya',
      nameEn: 'Finland',
    ),
    Country(isoCode: 'FR', dialCode: '33', nameTr: 'Fransa', nameEn: 'France'),
    Country(
      isoCode: 'NL',
      dialCode: '31',
      nameTr: 'Hollanda',
      nameEn: 'Netherlands',
    ),
    Country(
      isoCode: 'IN',
      dialCode: '91',
      nameTr: 'Hindistan',
      nameEn: 'India',
      nationalLength: 10,
    ),
    Country(isoCode: 'IQ', dialCode: '964', nameTr: 'Irak', nameEn: 'Iraq'),
    Country(isoCode: 'IR', dialCode: '98', nameTr: 'İran', nameEn: 'Iran'),
    Country(
      isoCode: 'IE',
      dialCode: '353',
      nameTr: 'İrlanda',
      nameEn: 'Ireland',
    ),
    Country(isoCode: 'ES', dialCode: '34', nameTr: 'İspanya', nameEn: 'Spain'),
    Country(isoCode: 'IL', dialCode: '972', nameTr: 'İsrail', nameEn: 'Israel'),
    Country(isoCode: 'SE', dialCode: '46', nameTr: 'İsveç', nameEn: 'Sweden'),
    Country(
      isoCode: 'CH',
      dialCode: '41',
      nameTr: 'İsviçre',
      nameEn: 'Switzerland',
    ),
    Country(isoCode: 'IT', dialCode: '39', nameTr: 'İtalya', nameEn: 'Italy'),
    Country(isoCode: 'JP', dialCode: '81', nameTr: 'Japonya', nameEn: 'Japan'),
    Country(
      isoCode: 'ME',
      dialCode: '382',
      nameTr: 'Karadağ',
      nameEn: 'Montenegro',
    ),
    Country(isoCode: 'QA', dialCode: '974', nameTr: 'Katar', nameEn: 'Qatar'),
    Country(
      isoCode: 'KZ',
      dialCode: '7',
      nameTr: 'Kazakistan',
      nameEn: 'Kazakhstan',
    ),
    Country(
      isoCode: 'KG',
      dialCode: '996',
      nameTr: 'Kırgızistan',
      nameEn: 'Kyrgyzstan',
    ),
    Country(
      isoCode: 'CO',
      dialCode: '57',
      nameTr: 'Kolombiya',
      nameEn: 'Colombia',
    ),
    Country(isoCode: 'XK', dialCode: '383', nameTr: 'Kosova', nameEn: 'Kosovo'),
    Country(isoCode: 'KW', dialCode: '965', nameTr: 'Kuveyt', nameEn: 'Kuwait'),
    Country(isoCode: 'CY', dialCode: '357', nameTr: 'Kıbrıs', nameEn: 'Cyprus'),
    Country(
      isoCode: 'LB',
      dialCode: '961',
      nameTr: 'Lübnan',
      nameEn: 'Lebanon',
    ),
    Country(
      isoCode: 'HU',
      dialCode: '36',
      nameTr: 'Macaristan',
      nameEn: 'Hungary',
    ),
    Country(
      isoCode: 'MY',
      dialCode: '60',
      nameTr: 'Malezya',
      nameEn: 'Malaysia',
    ),
    Country(isoCode: 'MX', dialCode: '52', nameTr: 'Meksika', nameEn: 'Mexico'),
    Country(isoCode: 'EG', dialCode: '20', nameTr: 'Mısır', nameEn: 'Egypt'),
    Country(
      isoCode: 'MD',
      dialCode: '373',
      nameTr: 'Moldova',
      nameEn: 'Moldova',
    ),
    Country(isoCode: 'NO', dialCode: '47', nameTr: 'Norveç', nameEn: 'Norway'),
    Country(
      isoCode: 'UZ',
      dialCode: '998',
      nameTr: 'Özbekistan',
      nameEn: 'Uzbekistan',
    ),
    Country(
      isoCode: 'PK',
      dialCode: '92',
      nameTr: 'Pakistan',
      nameEn: 'Pakistan',
    ),
    Country(isoCode: 'PL', dialCode: '48', nameTr: 'Polonya', nameEn: 'Poland'),
    Country(
      isoCode: 'PT',
      dialCode: '351',
      nameTr: 'Portekiz',
      nameEn: 'Portugal',
    ),
    Country(
      isoCode: 'RO',
      dialCode: '40',
      nameTr: 'Romanya',
      nameEn: 'Romania',
    ),
    Country(isoCode: 'RU', dialCode: '7', nameTr: 'Rusya', nameEn: 'Russia'),
    Country(
      isoCode: 'RS',
      dialCode: '381',
      nameTr: 'Sırbistan',
      nameEn: 'Serbia',
    ),
    Country(
      isoCode: 'SA',
      dialCode: '966',
      nameTr: 'Suudi Arabistan',
      nameEn: 'Saudi Arabia',
    ),
    Country(isoCode: 'SY', dialCode: '963', nameTr: 'Suriye', nameEn: 'Syria'),
    Country(
      isoCode: 'TJ',
      dialCode: '992',
      nameTr: 'Tacikistan',
      nameEn: 'Tajikistan',
    ),
    Country(
      isoCode: 'TH',
      dialCode: '66',
      nameTr: 'Tayland',
      nameEn: 'Thailand',
    ),
    Country(isoCode: 'TN', dialCode: '216', nameTr: 'Tunus', nameEn: 'Tunisia'),
    Country(
      isoCode: 'TM',
      dialCode: '993',
      nameTr: 'Türkmenistan',
      nameEn: 'Turkmenistan',
    ),
    Country(
      isoCode: 'UA',
      dialCode: '380',
      nameTr: 'Ukrayna',
      nameEn: 'Ukraine',
    ),
    Country(isoCode: 'JO', dialCode: '962', nameTr: 'Ürdün', nameEn: 'Jordan'),
    Country(
      isoCode: 'GR',
      dialCode: '30',
      nameTr: 'Yunanistan',
      nameEn: 'Greece',
    ),
    Country(
      isoCode: 'NZ',
      dialCode: '64',
      nameTr: 'Yeni Zelanda',
      nameEn: 'New Zealand',
    ),
    Country(
      isoCode: 'ZA',
      dialCode: '27',
      nameTr: 'Güney Afrika',
      nameEn: 'South Africa',
    ),
    Country(
      isoCode: 'KR',
      dialCode: '82',
      nameTr: 'Güney Kore',
      nameEn: 'South Korea',
    ),
    Country(
      isoCode: 'GE',
      dialCode: '995',
      nameTr: 'Gürcistan',
      nameEn: 'Georgia',
    ),
    Country(
      isoCode: 'CA',
      dialCode: '1',
      nameTr: 'Kanada',
      nameEn: 'Canada',
      nationalLength: 10,
    ),
  ];

  static const Country turkey = Country(
    isoCode: 'TR',
    dialCode: '90',
    nameTr: 'Türkiye',
    nameEn: 'Turkey',
    nationalLength: 10,
  );

  static Country byIsoCode(String isoCode) => all.firstWhere(
    (c) => c.isoCode == isoCode.toUpperCase(),
    orElse: () => turkey,
  );

  static List<Country> search(String query, String languageCode) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (c) =>
              c.name(languageCode).toLowerCase().contains(q) ||
              c.nameEn.toLowerCase().contains(q) ||
              c.isoCode.toLowerCase().contains(q) ||
              c.dialCode.contains(q),
        )
        .toList();
  }
}
