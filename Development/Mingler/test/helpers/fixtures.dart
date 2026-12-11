import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';

const sara = Mingler(
  id: 'mg-1',
  fullName: 'Sara Ahmed',
  initials: 'SA',
  avatarColor: '#FF6F5A',
  phone: '+923001112233',
  interests: [InterestRef(id: 'int-1', name: 'Startups'), InterestRef(id: 'int-2', name: 'Books')],
  restrictions: ['Halal'],
  favouriteCuisines: ['Thai'],
  isProMingler: false,
  loyaltyPoints: 0,
);

const startupMixer = InterestTableCard(
  id: 'it-1',
  name: 'Startup Mixer',
  seatsLeft: 2,
  seatsBooked: 4,
  isFull: false,
  isConfirmed: false,
  status: 'PENDING',
  proMinglerTable: false,
  interests: [TopicRef(id: 'int-1', name: 'Startups')],
  date: '2027-01-30',
  time: '20:00',
  durationMinutes: 120,
  priceFromPkr: 3200,
  place: TablePlace(id: 'r-1', name: 'Kolachi', area: 'Do Darya'),
);

const kolachi = RestaurantCard(id: 'r-1', name: 'Kolachi', reviewCount: 0, upcomingTables: 1, cuisine: 'Pakistani', distanceKm: 4.2);
