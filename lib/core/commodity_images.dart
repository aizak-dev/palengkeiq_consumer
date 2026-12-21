import 'dart:ui' show Color;

import '../app/consumer_theme.dart';

const commodityImageKeys = <String>{
  'alimango',
  'alimasag',
  'anchovies',
  'bacon',
  'baguio_beans',
  'banana_leaves',
  'beef_batchoy',
  'beef_cadera_t_bone',
  'beef_cubes',
  'beef_gotohin',
  'beef_kampto',
  'beef_kasim',
  'beef_large_intestine',
  'beef_liver',
  'beef_lomo',
  'beef_pata',
  'beef_pigi',
  'beef_ribs',
  'beef_shank_bulalo',
  'beef_small_intestine',
  'bitter_gourd',
  'cabbage',
  'calamansi',
  'carrots',
  'chayote',
  'cucumber',
  'chicken_blood',
  'chicken_breast',
  'chicken_feet',
  'chicken_gizzard',
  'chicken_intestine',
  'chicken_legs_drumstick',
  'chicken_liver',
  'chicken_wings',
  'coconut_milk',
  'dalagang_bukid',
  'dinorado_rice',
  'don_pilas',
  'eggplant',
  'fern',
  'flat_tulingan',
  'footlong',
  'garlic',
  'ginger',
  'ground_beef',
  'ground_pork',
  'grouper',
  'laon_rice',
  'long_chili',
  'longganisa',
  'manamsi',
  'manitis',
  'milk_fish',
  'milkfish',
  'mixed_vegetables',
  'mung_beans',
  'muslo',
  'mussels',
  'mustard_greens',
  'okra',
  'pechay',
  'ordinary_rice',
  'pasibol',
  'pork_adobo_cut',
  'pork_batchoy',
  'pork_chop',
  'pork_kasim',
  'pork_large_intestine',
  'pork_liempo',
  'pork_liver',
  'pork_lomo',
  'pork_menudo_cut',
  'pork_pata',
  'pork_pigue',
  'pork_ribs',
  'pork_sinigang_cut',
  'pork_small_intestine',
  'pork_steak',
  'potato',
  'purak',
  'red_bell_pepper',
  'red_onion',
  'radish',
  'red_snapper',
  'round_scad',
  'round_tulingan',
  'salmon_belly',
  'salmon_head',
  'shrimp',
  'sinandomeng_rice',
  'spanish_mackerel',
  'squash',
  'squid',
  'snow_peas',
  'taro',
  'taro_leaves',
  'tiger_prawn',
  'tilapia',
  'tomato',
  'white_onion',
  'whole_chicken',
};

/// Names used by the catalog do not always match the filename used by the
/// approved commodity image. These aliases keep the image tied to the actual
/// commodity instead of falling back to a generic category image.
const commodityImageAliases = <String, String>{
  'ampalaya': 'bitter_gourd',
  'bangus': 'milkfish',
  'galunggong': 'round_scad',
  'hipon': 'shrimp',
  'bell_pepper': 'red_bell_pepper',
  'baguio_cucumber': 'cucumber',
  'banana_leaf': 'banana_leaves',
  'cabbage': 'cabbage',
  'repolyo': 'cabbage',
  'chayote': 'chayote',
  'sayote': 'chayote',
  'cucumber': 'cucumber',
  'pipino': 'cucumber',
  'pipino_baguio': 'cucumber',
  'dahon_ng_saging': 'banana_leaves',
  'dahon_ng_gabi': 'taro_leaves',
  'eggplant': 'eggplant',
  'talong': 'eggplant',
  'long_chili': 'long_chili',
  'siling_haba': 'long_chili',
  'siling_pula': 'red_bell_pepper',
  'gabi': 'taro',
  'gabi_leaves': 'taro_leaves',
  'green_beans': 'baguio_beans',
  'kalamansi': 'calamansi',
  'kalabasa': 'squash',
  'kamatis': 'tomato',
  'kamote': 'potato',
  'labanos': 'radish',
  'luya': 'ginger',
  'monggo': 'mung_beans',
  'mongo': 'mung_beans',
  'mustasa': 'mustard_greens',
  'pako': 'fern',
  'patatas': 'potato',
  'pulang_sibuyas': 'red_onion',
  'red_bell_pepper': 'red_bell_pepper',
  'red_onion': 'red_onion',
  'sibuyas_pula': 'red_onion',
  'pechay': 'pechay',
  'bok_choy': 'pechay',
  'baguio_pechay': 'pechay',
  'pechay_baguio': 'pechay',
  'sitaw': 'baguio_beans',
  'sitaw_baguio': 'baguio_beans',
  'sibuyas_puti': 'white_onion',
  'puting_sibuyas': 'white_onion',
  'sitsaro': 'snow_peas',
  'snow_peas': 'snow_peas',
  'string_beans': 'baguio_beans',
  'taro_leaf': 'taro_leaves',
  'taro_leaves': 'taro_leaves',
  'white_onion': 'white_onion',
};

String _imageSlug(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
    .replaceAll(RegExp(r'^_|_$'), '');

String? _imageKeyFor(String value) {
  final slug = _imageSlug(value);
  if (commodityImageKeys.contains(slug)) return slug;
  final alias = commodityImageAliases[slug];
  if (alias != null && commodityImageKeys.contains(alias)) return alias;
  // Match a known asset token in names such as "Taro Leaves" or
  // "Banana Leaves (Dahon ng Saging)" after exact aliases are checked.
  final tokens = slug.split('_').where((token) => token.length > 2).toSet();
  for (final key in commodityImageKeys) {
    if (tokens.contains(key) || key.split('_').every(tokens.contains)) {
      return key;
    }
  }
  return null;
}

String? commodityImageAsset(String name, String category, [String? localName]) {
  for (final value in [name, localName ?? '']) {
    final key = _imageKeyFor(value);
    if (key != null) return 'assets/commodities/$key.png';
  }
  // Do not use a category image for a different commodity. The icon fallback
  // is safer when the catalog contains a name with no matching asset.
  return null;
}

// Match the backdrop baked into each family of catalog photographs.
Color commodityBackdrop(String? asset) {
  final file = asset?.split('/').last;
  return switch (file) {
    'cabbage.png' || 'snow_peas.png' => ConsumerColors.lightOrange,
    'chayote.png' ||
    'cucumber.png' ||
    'eggplant.png' ||
    'long_chili.png' ||
    'pechay.png' ||
    'red_bell_pepper.png' ||
    'red_onion.png' ||
    'taro_leaves.png' ||
    'white_onion.png' => ConsumerColors.lightOrange,
    _ => ConsumerColors.lightOrange,
  };
}
