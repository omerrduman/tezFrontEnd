import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../models/analyze_result.dart';
import 'news_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  HistoryScreen({super.key});

  final FirestoreService _fs = FirestoreService();
  final String? uid = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text("Geçmişi görmek için giriş yapmalısınız.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarama Geçmişi'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _showDeleteDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _fs.getUserHistoryStream(uid!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Hata: ${snapshot.error}"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text("Henüz geçmiş yok.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (c, i) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              // Veriyi modele çevir
              final result = AnalyzeResult.fromJson(data);

              // Kart tasarımını çağır
              return _buildHistoryCard(context, result);
            },
          );
        },
      ),
    );
  }

  // 👇 İŞTE SİHİRLİ DOKUNUŞ BURADA 👇
  Widget _buildHistoryCard(BuildContext context, AnalyzeResult result) {

    // 1. Backend'den gelen "REAL/FAKE" bilgisini Türkçeye ve Renge çeviriyoruz
    Color statusColor;
    IconData statusIcon;
    String statusText;

    // Backend: "REAL", "FAKE", "SUSPICIOUS" gönderiyor
    if (result.label == "REAL") {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
      statusText = "GERÇEK";
    } else if (result.label == "FAKE") {
      statusColor = Colors.red;
      statusIcon = Icons.cancel;
      statusText = "YALAN";
    } else {
      // SUSPICIOUS veya BELIRSIZ gelirse
      statusColor = Colors.orange;
      statusIcon = Icons.warning_amber_rounded;
      statusText = "ŞÜPHELİ";
    }

    return Card(
      elevation: 3,
      shadowColor: statusColor.withOpacity(0.4), // Hafif renkli gölge havalı durur
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withOpacity(0.3), width: 1), // İnce çerçeve
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.15),
          child: Icon(statusIcon, color: statusColor),
        ),
        title: Text(
          // Metin yoksa Domaini göster, o da yoksa URL
          result.text.isNotEmpty ? result.text : (result.domain.isNotEmpty ? result.domain : result.url),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Row(
          children: [
            // Durum Etiketi (GERÇEK / YALAN)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Güven Skoru
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                // Backend zaten 0-100 arası gönderiyor, çarpmaya gerek yok!
                "Güven: %${result.combinedReliability.toStringAsFixed(1)}",
                style: TextStyle(color: Colors.grey[700], fontSize: 12),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NewsDetailScreen(result: result),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Geçmişi Temizle"),
        content: const Text("Tüm geçmiş silinecek. Emin misiniz?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          TextButton(
            onPressed: () {
              if (uid != null) _fs.clearUserHistory(uid!);
              Navigator.pop(ctx);
            },
            child: const Text("Sil", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}