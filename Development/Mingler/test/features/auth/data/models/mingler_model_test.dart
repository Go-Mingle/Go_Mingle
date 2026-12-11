import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/auth_models.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';

void main() {
  test('parses the API profile, ignoring fields the app does not use', () {
    final m = MinglerModel.fromJson({
      'id': 'mg-1',
      'fullName': 'Sara Ahmed',
      'initials': 'SA',
      'avatarColor': '#6E5BD6',
      'photoUrl': null,
      'email': null,
      'phone': '+923001112233',
      'dateOfBirth': '1998-04-12',
      'gender': 'FEMALE',
      'interestIds': ['i1'],
      'interests': [
        {'id': 'i1', 'name': 'Startups'},
      ],
      'restrictions': ['Halal'],
      'favouriteCuisines': ['Thai'],
      'about': <String, dynamic>{},
      'preferences': <String, dynamic>{},
      'isProMingler': false,
      'loyaltyPoints': 40,
      'joinedAt': '2027-01-25T10:00:00.000Z',
    }).toEntity();
    expect(m.firstName, 'Sara');
    expect(m.interestIds, ['i1']);
    expect(m.loyaltyPoints, 40);
    expect(m.email, isNull);
  });

  test('parses a code delivery', () {
    final d = CodeDeliveryModel.fromJson({
      'sentTo': {'phone': '+92 300 •••• 233', 'email': null},
      'expiresInSeconds': 600,
      'resendAfterSeconds': 30,
    }).toEntity();
    expect(d.maskedPhone, '+92 300 •••• 233');
    expect(d.maskedEmail, isNull);
    expect(d.resendAfterSeconds, 30);
  });
}
