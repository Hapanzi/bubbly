import 'package:cloud_firestore/cloud_firestore.dart';

// Reads ad config from Firestore: config/ads
// Falls back to hardcoded defaults if Firebase is not configured or offline.
//
// Firestore document structure (create manually in Firebase Console):
//   Collection: config  Document: ads
//   Fields:
//     shares_before_rewarded: 4   (int)
//     ad_pause_minutes:       20  (int)
class FirestoreService {
  static const _defaultSharesBeforeRewarded = 4;
  static const _defaultPauseMinutes = 20;

  Future<Map<String, int>> fetchAdConfig() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('ads')
          .get()
          .timeout(const Duration(seconds: 5));
      final data = doc.data();
      return {
        'shares_before_rewarded':
            (data?['shares_before_rewarded'] as int?) ?? _defaultSharesBeforeRewarded,
        'ad_pause_minutes':
            (data?['ad_pause_minutes'] as int?) ?? _defaultPauseMinutes,
      };
    } catch (_) {
      return {
        'shares_before_rewarded': _defaultSharesBeforeRewarded,
        'ad_pause_minutes': _defaultPauseMinutes,
      };
    }
  }
}
