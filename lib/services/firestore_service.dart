import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // 1. ANALİZ KAYDETME
  Future<void> saveAnalysis({
    required String url,
    required String domain,
    required String text,
    required double textScore,
    required double domainScore,
    required double combined,
    required String label,
    String? uid,
  }) async {
    try {
      await _db.collection('analyses').add({
        'uid': uid,
        'url': url,
        'domain': domain.toLowerCase(),
        'text': text,
        'textScore': textScore,
        'domainScore': domainScore,
        'combined': combined,
        'label': label,
        'analyzedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Firestore Kayıt Hatası: $e');
    }
  }

  // 2. KULLANICININ TÜM GEÇMİŞİNİ SİL (Sağ üstteki buton için)
  Future<void> clearUserHistory(String uid) async {
    final batch = _db.batch();
    final snapshots = await _db
        .collection('analyses')
        .where('uid', isEqualTo: uid)
        .get();

    for (var doc in snapshots.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // 3. TEK BİR KAYDI SİL
  Future<void> deleteAnalysis(String docId) async {
    await _db.collection('analyses').doc(docId).delete();
  }

  // 4. GEÇMİŞİ GETİR (Stream kullanıyoruz ki anlık güncellensin)
  Stream<QuerySnapshot> getUserHistoryStream(String uid) {
    return _db
        .collection('analyses')
        .where('uid', isEqualTo: uid)
        .orderBy('analyzedAt', descending: true)
        .limit(50)
        .snapshots();
  }
  Future<Map<String, int>> getUserStats(String uid) async {
    try {
      // 1. Tüm analizleri çek
      final allDocs = await _db
          .collection('analyses')
          .where('uid', isEqualTo: uid)
          .get();

      int totalCount = allDocs.docs.length;
      int riskyCount = 0;

      // 2. Riskli olanları say (Label'ı GÜVENİLMEZ olanlar)
      for (var doc in allDocs.docs) {
        final data = doc.data();
        if (data['label'] == 'GÜVENİLMEZ' || data['label'] == 'ŞÜPHELİ') {
          riskyCount++;
        }
      }

      return {
        'total': totalCount,
        'risky': riskyCount,
      };
    } catch (e) {
      print("İstatistik Hatası: $e");
      return {'total': 0, 'risky': 0};
    }
  }
}