import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/features/discovery/data/models/discovery_models.dart';

void main() {
  test('parses a feed table with its restaurant and interests', () {
    final t = InterestTableModel.fromJson({
      'id': 'it-1',
      'name': 'Startup Mixer',
      'topic': {'id': 'tp-1', 'name': 'Entrepreneurship'},
      'imageUrl': null,
      'date': '2027-01-30',
      'time': '20:00',
      'durationMinutes': 120,
      'maxGuests': 6,
      'seatsBooked': 4,
      'seatsLeft': 2,
      'isFull': false,
      'status': 'COMING_SOON',
      'isConfirmed': false,
      'proMinglerTable': true,
      'priceFromPkr': 3200,
      'interests': [
        {'id': 'int-biz', 'name': 'Business'},
      ],
      'restaurant': {'id': 'r-near', 'name': 'Kolachi', 'area': 'Do Darya', 'city': 'Karachi', 'coverPhotoUrl': null, 'latitude': 24.78, 'longitude': 67.06},
      'distanceKm': 4.6,
    }).toEntity();
    expect(t.title, 'Startup Mixer');
    expect(t.badge, 'Entrepreneurship');
    expect(t.isComingSoon, isTrue);
    expect(t.priceFromPkr, 3200);
    expect(t.place?.name, 'Kolachi');
    expect(t.distanceKm, 4.6);
  });

  test('parses a restaurant detail page', () {
    final d = RestaurantDetailModel.fromJson({
      'id': 'r-near',
      'name': 'Kolachi',
      'cuisine': 'Pakistani',
      'area': 'Do Darya',
      'city': 'Karachi',
      'coverPhotoUrl': 'https://api/cover.jpg',
      'logoUrl': null,
      'latitude': 24.78,
      'longitude': 67.06,
      'distanceKm': null,
      'rating': null,
      'reviewCount': 0,
      'upcomingTables': 1,
      'nextTable': null,
      'description': 'Seafood by the sea',
      'address': 'Do Darya, DHA Phase 8',
      'phone': '+92 21 3525 2500',
      'website': null,
      'houseRules': null,
      'dressCode': 'Smart casual',
      'servesAlcohol': false,
      'photos': <dynamic>[],
      'amenities': [
        {'id': 'a1', 'name': 'Valet', 'iconUrl': 'car'},
      ],
      'openingHours': [
        {
          'day': 'Sunday',
          'open': true,
          'ranges': [
            {'start': '12:00', 'end': '23:00'},
          ],
        },
        {'day': 'Monday', 'open': false, 'ranges': <dynamic>[]},
      ],
      'menu': {
        'pdfUrl': null,
        'options': [
          {
            'id': 'c-1',
            'name': 'Seafood platter',
            'pricePkr': 4500,
            'courses': [
              {'course': 'Main', 'choose': 1, 'options': ['Prawns', 'Fish']},
            ],
          },
        ],
      },
      'ratingSummary': {'average': null, 'total': 0},
      'reviews': <dynamic>[],
      'tables': [
        {'id': 'it-1', 'name': 'Startup Mixer', 'status': 'PENDING', 'seatsLeft': 2},
      ],
    }).toEntity();
    expect(d.card.name, 'Kolachi');
    expect(d.photos, ['https://api/cover.jpg']);
    expect(d.openingHours.first.ranges, [('12:00', '23:00')]);
    expect(d.openingHours[1].isOpen, isFalse);
    expect(d.menuOptions.single.courses.single.$2, ['Prawns', 'Fish']);
    expect(d.card.nextTable?.id, 'it-1');
    expect(d.servesAlcohol, isFalse);
  });
}
