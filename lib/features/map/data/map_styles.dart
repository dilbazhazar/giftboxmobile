/// Google Maps JSON styles tuned to the brand palette: a warm off-white map in
/// light mode and a near-black one in dark mode, both stripped of the colour
/// noise (POI pins, transit, business labels) that competes with the markers.
abstract final class MapStyles {
  static const String light = '''
[
  {"elementType":"geometry","stylers":[{"color":"#f4f4f1"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#6f6f73"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#f8f8f6"}]},
  {"featureType":"administrative","elementType":"geometry.stroke","stylers":[{"color":"#e0e0dc"}]},
  {"featureType":"administrative.land_parcel","stylers":[{"visibility":"off"}]},
  {"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#ededea"}]},
  {"featureType":"landscape.natural","elementType":"geometry","stylers":[{"color":"#f0f0ec"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#e4e9e0"},{"visibility":"on"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},
  {"featureType":"road","elementType":"labels","stylers":[{"visibility":"simplified"}]},
  {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#fbfbfa"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#f2ebe9"}]},
  {"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#e6d9d6"}]},
  {"featureType":"road.local","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#dfe3e6"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#9aa0a6"}]}
]
''';

  static const String dark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#141416"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#8a8a90"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0d0d0f"}]},
  {"featureType":"administrative","elementType":"geometry.stroke","stylers":[{"color":"#2a2a2e"}]},
  {"featureType":"administrative.land_parcel","stylers":[{"visibility":"off"}]},
  {"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#1a1a1d"}]},
  {"featureType":"landscape.natural","elementType":"geometry","stylers":[{"color":"#151518"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1b211c"},{"visibility":"on"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#232327"}]},
  {"featureType":"road","elementType":"labels","stylers":[{"visibility":"simplified"}]},
  {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#26262b"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#33272a"}]},
  {"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#452e31"}]},
  {"featureType":"road.local","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0a0a0c"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#4a4a50"}]}
]
''';
}
