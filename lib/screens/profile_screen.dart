import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import 'login_screen.dart';
import 'feedback_histoy_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _fs = FirestoreService();

  // Veriler
  int totalAnalysis = 0;
  int riskyAnalysis = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      final stats = await _fs.getUserStats(uid);
      if (mounted) {
        setState(() {
          totalAnalysis = stats['total'] ?? 0;
          riskyAnalysis = stats['risky'] ?? 0;
          isLoading = false;
        });
      }
    }
  }

  // Seviye Sistemi
  String getLevelTitle(int count) {
    if (count < 5) return "Yeni Başlayan";
    if (count < 20) return "Meraklı Okur";
    if (count < 50) return "Gerçek Araştırmacı";
    return "Uzman Dedektif";
  }

  double getLevelProgress(int count) {
    return (count % 20) / 20.0;
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final String email = user?.email ?? "Kullanıcı";
    final String name = email.split('@')[0];
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : "K";

    // Renkleri burada Theme üzerinden veya sabit olarak alıyoruz
    final textColor = Colors.black87;
    final subTextColor = Colors.grey[600];
    final cardColor = Colors.white;
    final borderColor = Colors.grey[300]!;

    return Scaffold(
      backgroundColor: Colors.grey[50], // Standart açık arka plan
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Profilim",
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: textColor),
            onPressed: _fetchStats,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 1. PROFİL FOTOĞRAFI
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 2),
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: const Color(0xFF1E1E1E),
                child: Text(
                  initial,
                  style: const TextStyle(
                      fontSize: 40,
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              name,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
            ),
            Text(
              email,
              style: TextStyle(color: subTextColor),
            ),

            const SizedBox(height: 30),

            // 2. SEVİYE KARTI
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Dedektiflik Seviyesi", style: TextStyle(color: subTextColor)),
                      Text(
                        "Lvl ${(totalAnalysis ~/ 20) + 1}",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    getLevelTitle(totalAnalysis),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: getLevelProgress(totalAnalysis),
                      backgroundColor: Colors.grey[200],
                      color: Colors.blue,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Sonraki seviye için ${20 - (totalAnalysis % 20)} analiz daha yap.",
                    style: TextStyle(fontSize: 12, color: subTextColor),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3. İSTATİSTİKLER
            Row(
              children: [
                _buildStatCard(
                  icon: Icons.analytics_outlined,
                  iconColor: Colors.black,
                  title: "Toplam Analiz",
                  value: isLoading ? "..." : "$totalAnalysis",
                  cardColor: cardColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  subTextColor: subTextColor,
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.red.shade700,
                  title: "Riskli Haber",
                  value: isLoading ? "..." : "$riskyAnalysis",
                  cardColor: cardColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  subTextColor: subTextColor,
                ),
              ],
            ),

            const SizedBox(height: 30),

            // --- YENİ EKLENEN: GERİ BİLDİRİMLERİM BUTONU ---
            _buildListTile(
              icon: Icons.thumbs_up_down_outlined,
              title: "Geri Bildirimlerim",
              cardColor: cardColor,
              borderColor: borderColor,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FeedbackHistoryScreen()),
                );
              },
            ),

            // 4. ÇIKIŞ YAP BUTONU
            _buildListTile(
              icon: Icons.logout,
              title: "Çıkış Yap",
              color: Colors.red.shade700,
              cardColor: cardColor,
              borderColor: borderColor,
              onTap: () async {
                await _auth.signOut();
                if (mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                        (route) => false,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // Yardımcı: İstatistik Kartı
  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color? subTextColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 32),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor)),
            Text(title, style: TextStyle(color: subTextColor, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // Yardımcı: Menü Satırı
  Widget _buildListTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required Color cardColor,
    required Color borderColor,
    Color? color,
  }) {
    Color itemColor = color ?? Colors.black87;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: ListTile(
        leading: Icon(icon, color: itemColor),
        title: Text(title, style: TextStyle(color: itemColor, fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}