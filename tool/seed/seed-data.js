// Starter data for Firestore. Keep in sync with lib/core/seed_data.dart (used by demo mode).
// Edit the bins to match where your real bins stand: lat/lng from Google Maps (long-press → copy coordinates).

export const GROUPS = [
  { id: 'green-hill', type: 'neighbourhood', name: 'Green Hill' },
  { id: 'riverside', type: 'neighbourhood', name: 'Riverside' },
  { id: 'old-town', type: 'neighbourhood', name: 'Old Town' },
  { id: 'market-district', type: 'neighbourhood', name: 'Market District' },
  { id: 'hillside-primary', type: 'school', name: 'Hillside Primary' },
  { id: 'lakeview-secondary', type: 'school', name: 'Lakeview Secondary' },
  { id: 'st-marys', type: 'school', name: "St Mary's College" },
];

export const BINS = [
  { id: 'BIN42', number: 42, name: 'Market Square bin', material: 'plastic', lat: -1.9447, lng: 30.0612, hours: 'open all day', neighbourhood: 'market-district', fill: 0.62, status: 'filling' },
  { id: 'BIN7', number: 7, name: 'Library paper bin', material: 'paper', lat: -1.9425, lng: 30.0598, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.3, status: 'ok' },
  { id: 'BIN12', number: 12, name: 'Hill Road plastic', material: 'plastic', lat: -1.9431, lng: 30.0641, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.85, status: 'full' },
  { id: 'BIN15', number: 15, name: 'Bus park paper', material: 'paper', lat: -1.9419, lng: 30.0655, hours: '6am – 10pm', neighbourhood: 'market-district', fill: 0.2, status: 'ok' },
  { id: 'BIN21', number: 21, name: 'Riverside glass', material: 'glass', lat: -1.9462, lng: 30.0660, hours: 'open all day', neighbourhood: 'riverside', fill: 0.4, status: 'ok' },
  { id: 'BIN23', number: 23, name: 'Old Town glass', material: 'glass', lat: -1.9470, lng: 30.0590, hours: '7am – 9pm', neighbourhood: 'old-town', fill: 0.1, status: 'ok' },
  { id: 'BIN30', number: 30, name: 'School gate plastic', material: 'plastic', lat: -1.9403, lng: 30.0627, hours: 'open all day', neighbourhood: 'green-hill', fill: 0.5, status: 'ok' },
];

export const REWARDS = [
  { id: 'free-coffee', title: 'Free coffee', partner: 'Corner Café', category: 'food', cost: 300, icon: 'coffee', tint: '#F6E7C8' },
  { id: 'bus-credit', title: 'Bus ride credit', partner: 'City Bus', category: 'transport', cost: 600, icon: 'bus', tint: '#DCE7FB' },
  { id: 'groceries-10', title: '10% off groceries', partner: 'Fresh Market', category: 'shops', cost: 800, icon: 'basket', tint: '#D8EEE3' },
  { id: 'free-lunch', title: 'Free lunch', partner: 'Sunday Kitchen', category: 'food', cost: 1200, icon: 'fork', tint: '#F8DCCB' },
  { id: 'bike-tuneup', title: 'Bike tune-up', partner: 'Repair Hub', category: 'shops', cost: 2000, icon: 'bike', tint: '#E6E6E1' },
  { id: 'moto-ride', title: 'Moto ride credit', partner: 'City Moto', category: 'transport', cost: 900, icon: 'bus', tint: '#DCE7FB' },
];

export const GOAL = {
  title: '10,000 drops this month and the city plants 50 trees.',
  target: 10000,
  count: 8420,
};

// Demo-mode only: other players on the leaderboard.
export const DEMO_PLAYERS = [
  { name: 'Amina Kayitesi', neighbourhood: 'green-hill', weekPoints: 420 },
  { name: 'Eric Mugabo', neighbourhood: 'riverside', weekPoints: 380 },
  { name: 'Jean Paul', neighbourhood: 'old-town', weekPoints: 355 },
  { name: 'Aline Uwase', neighbourhood: 'green-hill', weekPoints: 298 },
  { name: 'Kevin Nshuti', neighbourhood: 'riverside', weekPoints: 276 },
  { name: 'Diane Ingabire', neighbourhood: 'old-town', weekPoints: 251 },
  { name: 'Patrick Habimana', neighbourhood: 'market-district', weekPoints: 230 },
  { name: 'Olivier Niyonzima', neighbourhood: 'green-hill', weekPoints: 198 },
];
