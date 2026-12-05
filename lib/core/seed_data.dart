// Starter data, used by demo mode. The same data is loaded into Firestore by tool/seed (see README).
import 'game.dart';

const seedGroups = <Group>[
  Group('green-hill', 'neighbourhood', 'Green Hill'),
  Group('riverside', 'neighbourhood', 'Riverside'),
  Group('old-town', 'neighbourhood', 'Old Town'),
  Group('market-district', 'neighbourhood', 'Market District'),
  Group('hillside-primary', 'school', 'Hillside Primary'),
  Group('lakeview-secondary', 'school', 'Lakeview Secondary'),
  Group('st-marys', 'school', "St Mary's College"),
];

const seedBins = <Bin>[
  Bin(id: 'BIN42', number: 42, name: 'Market Square bin', material: 'plastic', lat: -1.9447, lng: 30.0612, hours: 'open all day', neighbourhood: 'market-district', fill: 0.62, status: 'filling', reportCount: 2),
  Bin(id: 'BIN7', number: 7, name: 'Library paper bin', material: 'paper', lat: -1.9425, lng: 30.0598, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.3),
  Bin(id: 'BIN12', number: 12, name: 'Hill Road plastic', material: 'plastic', lat: -1.9431, lng: 30.0641, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.85, status: 'full'),
  Bin(id: 'BIN15', number: 15, name: 'Bus park paper', material: 'paper', lat: -1.9419, lng: 30.0655, hours: '6am – 10pm', neighbourhood: 'market-district', fill: 0.2),
  Bin(id: 'BIN21', number: 21, name: 'Riverside glass', material: 'glass', lat: -1.9462, lng: 30.0660, hours: 'open all day', neighbourhood: 'riverside', fill: 0.4),
  Bin(id: 'BIN23', number: 23, name: 'Old Town glass', material: 'glass', lat: -1.9470, lng: 30.0590, hours: '7am – 9pm', neighbourhood: 'old-town', fill: 0.1),
  Bin(id: 'BIN30', number: 30, name: 'School gate plastic', material: 'plastic', lat: -1.9403, lng: 30.0627, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.5),
];

const seedRewards = <Reward>[
  Reward('free-coffee', 'Free coffee', 'Corner Café', 'food', 300, 'coffee', 0xFFF6E7C8),
  Reward('bus-credit', 'Bus ride credit', 'City Bus', 'transport', 600, 'bus', 0xFFDCE7FB),
  Reward('groceries-10', '10% off groceries', 'Fresh Market', 'shops', 800, 'basket', 0xFFD8EEE3),
  Reward('moto-ride', 'Moto ride credit', 'City Moto', 'transport', 900, 'bus', 0xFFDCE7FB),
  Reward('free-lunch', 'Free lunch', 'Sunday Kitchen', 'food', 1200, 'fork', 0xFFF8DCCB),
  Reward('bike-tuneup', 'Bike tune-up', 'Repair Hub', 'shops', 2000, 'bike', 0xFFE6E6E1),
];

const seedGoal = Goal('10,000 drops this month and the city plants 50 trees.', 10000, 8420);

/// Demo mode only: other players on the leaderboard.
const demoPlayers = <(String, String, int)>[
  ('Amina Kayitesi', 'green-hill', 420),
  ('Eric Mugabo', 'riverside', 380),
  ('Jean Paul', 'old-town', 355),
  ('Aline Uwase', 'green-hill', 298),
  ('Kevin Nshuti', 'riverside', 276),
  ('Diane Ingabire', 'old-town', 251),
  ('Patrick Habimana', 'market-district', 230),
  ('Olivier Niyonzima', 'green-hill', 198),
];

/// Where the map opens before it finds the user (Kigali).
const mapStartLat = -1.9441, mapStartLng = 30.0619;
