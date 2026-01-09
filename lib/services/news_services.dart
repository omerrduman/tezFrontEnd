import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/analyze_result.dart';
import 'firestore_service.dart';

class NewsService {

  static const String baseUrl = 'https://l98hzs81-5000.euw.devtunnels.ms';

  final FirestoreService _fs = FirestoreService();

  Future<AnalyzeResult> analyzeUrl(String url) async {
    try {
      debugPrint('📡 İSTEK GÖNDERİLİYOR: $baseUrl/analyze');
      debugPrint('📦 URL: $url');

      final response = await http.post(
        Uri.parse('$baseUrl/analyze'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'}, // UTF-8 eklendi
        body: jsonEncode({'url': url}),
      ).timeout(const Duration(seconds: 20));

      debugPrint('✅ CEVAP GELDİ: ${response.statusCode}');

      if (response.statusCode == 200) {
        // Türkçe karakterleri düzgün çözmek için
        final decodedBody = utf8.decode(response.bodyBytes);
        debugPrint('📄 HAM VERİ: $decodedBody'); // Gelen veriyi görelim

        final Map<String, dynamic> data = jsonDecode(decodedBody);

        // JSON'ı Modele Çevir
        final result = AnalyzeResult.fromJson(data);

        // --- KRİTİK DÜZELTME BURADA ---
        // Kayıt işlemi hata verirse analizi durdurma, sadece logla ve devam et.
        try {
          await _saveToFirestore(result);
          debugPrint('Firestore\'a başarıyla kaydedildi.');
        } catch (dbError) {
          debugPrint('UYARI: Sonuç gösterilecek ama Firestore\'a kaydedilemedi: $dbError');
          // Hata fırlatmıyoruz, devam ediyoruz!
        }


        return result;
      } else {
        throw Exception('Sunucu Hatası: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint(' KRİTİK HATA: $e');
      throw Exception('Bağlantı hatası: $e');
    }
  }



  Future<void> _saveToFirestore(AnalyzeResult res) async {
    print(" Veritabanı kayıt işlemi başladı...");

    final user = FirebaseAuth.instance.currentUser;

    // 1. KONTROL: Kullanıcı giriş yapmış mı?
    if (user == null) {
      debugPrint("Kullanıcı (UID) bulunamadı! Giriş yapılmamış.");
      debugPrint("   -> Bu yüzden geçmişe kaydedilemedi.");
      return;
    }

    print("👤 Kullanıcı ID: ${user.uid}");

    try {
      // 2. KONTROL: Kaydetmeyi dene
      await _fs.saveAnalysis(
        url: res.url,
        domain: res.domain,
        text: res.text,
        textScore: res.textScore,
        domainScore: res.domainScore,
        combined: res.combinedReliability,
        label: res.label,
        uid: user.uid,
      );
      debugPrint("BAŞARILI: Veri Firestore'a yazıldı!");
    } catch (e) {
      // 3. KONTROL: İzin veya bağlantı hatası var mı?
      debugPrint("VERİTABANI HATASI: $e");
    }
  }
}