import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/analyze_result.dart';
import 'news_detail_screen.dart';
import '../services/news_services.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final _urlCtrl = TextEditingController();
  final _service = NewsService();

  AnalyzeResult? _result;
  bool _loading = false;
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.black87,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pasteUrl() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text?.trim();
    if (txt != null && txt.isNotEmpty) {
      setState(() => _urlCtrl.text = txt);
      _snack('Bağlantı yapıştırıldı.');
    } else {
      _snack('Panoda metin bulunamadı.', isError: true);
    }
  }

  Future<void> _analyze() async {
    FocusScope.of(context).unfocus();
    final url = _urlCtrl.text.trim();

    if (url.isEmpty) {
      _snack('Lütfen bir haber linki girin.', isError: true);
      return;
    }

    setState(() {
      _loading = true;
      _result = null;
      _animController.reset();
    });

    try {
      final res = await _service.analyzeUrl(url).timeout(const Duration(seconds: 25));
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
      _animController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      String err = e.toString();
      if (e is TimeoutException) err = "Zaman aşımı! Site geç yanıt veriyor.";
      _snack(err.replaceAll('Exception:', ''), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Doğruluk Payı', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const _HeaderSection(),
            const SizedBox(height: 32),

            // INPUT ALANI
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 4)),
                ],
              ),
              child: TextField(
                controller: _urlCtrl,
                decoration: InputDecoration(
                  hintText: 'Haber linkini yapıştır...',
                  hintStyle: TextStyle(color: Colors.grey.shade400),
                  prefixIcon: const Icon(Icons.link_rounded, color: Colors.grey),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.paste_rounded, color: Colors.blueAccent),
                    onPressed: _pasteUrl,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _analyze(),
              ),
            ),

            const SizedBox(height: 24),

            // BUTON
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _loading ? null : _analyze,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _loading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('ANALİZ ET', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 32),

            // SONUÇ KARTI
            if (_loading)
              const _SkeletonLoader()
            else if (_result != null)
              SlideTransition(
                position: _slideAnimation,
                // ESKİ GÜZEL KARTI GERİ GETİRDİM 👇
                child: _DetailedResultCard(result: _result!),
              ),
          ],
        ),
      ),
    );
  }
}

// --- TASARIM BİLEŞENLERİ ---

class _HeaderSection extends StatelessWidget {
  const _HeaderSection();
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.manage_search_rounded, size: 48, color: Colors.blueAccent),
        ),
        const SizedBox(height: 16),
        const Text(
          "Haber Doğrulama",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          "Yapay zeka ile haberleri analiz et.",
          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
        ),
      ],
    );
  }
}

class _DetailedResultCard extends StatelessWidget {
  final AnalyzeResult result;
  const _DetailedResultCard({required this.result});

  Color _getColor(double score) {
    if (score >= 70) return Colors.green;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final score = result.combinedReliability; // Örn: 72.5
    final color = _getColor(score);

    // HATA DÜZELTME: Çarpma yok, sadece yuvarlama var (72.5 -> 73)
    final scoreText = score.round();

    // Grafik için 0.0 - 1.0 arası değer (72.5 -> 0.725)
    final progressValue = score / 100;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          // 1. ÜST KISIM (Renkli Başlık Alanı)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.label, // "GÜVENİLİR" vb.
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        result.domain,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // SKOR GRAFİĞİ
                SizedBox(
                  height: 60,
                  width: 60,
                  child: Stack(
                    children: [
                      Center(
                        child: CircularProgressIndicator(
                          value: progressValue, // Düzeltilmiş değer
                          strokeWidth: 6,
                          backgroundColor: color.withOpacity(0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                      Center(
                        child: Text(
                          "%$scoreText", // Düzeltilmiş metin
                          style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),

          // 2. ALT KISIM (Özet ve Buton)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Haber Özeti", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                const SizedBox(height: 8),
                Text(
                  result.text.replaceAll('\n', ' ').substring(0, result.text.length > 150 ? 150 : result.text.length) + "...",
                  style: const TextStyle(fontSize: 15, height: 1.6, color: Colors.black87),
                ),
                const SizedBox(height: 24),

                // DETAYLI RAPOR BUTONU (Eski güzel hali)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      foregroundColor: Colors.black87, // İkon ve yazı rengi
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => NewsDetailScreen(result: result)),
                      );
                    },
                    icon: const Icon(Icons.analytics_outlined, size: 20),
                    label: const Text('Detaylı Raporu Gör', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonLoader extends StatefulWidget {
  const _SkeletonLoader();
  @override
  State<_SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<_SkeletonLoader> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    super.initState();
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_ctrl),
      child: Container(
        height: 250,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}