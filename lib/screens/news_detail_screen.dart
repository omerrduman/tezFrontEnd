import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/analyze_result.dart';

class NewsDetailScreen extends StatefulWidget {
  final AnalyzeResult result;
  const NewsDetailScreen({super.key, required this.result});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  late final WebViewController _webCtrl;
  int _progress = 0;
  bool _saving = false;
  bool _feedbackGiven = false;

  @override
  void initState() {
    super.initState();
    final uri = Uri.tryParse(widget.result.url);

    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final u = Uri.tryParse(req.url);
            final ok = u != null && (u.scheme == 'http' || u.scheme == 'https');
            return ok ? NavigationDecision.navigate : NavigationDecision.prevent;
          },
          onPageStarted: (_) => setState(() => _progress = 0),
          onProgress: (p) => setState(() => _progress = p),
          onPageFinished: (_) => setState(() => _progress = 100),
          onWebResourceError: (_) {},
        ),
      )
      ..loadRequest(
        (uri != null && (uri.scheme == 'http' || uri.scheme == 'https'))
            ? uri
            : Uri.parse('about:blank'),
      );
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

  Future<void> _saveFeedback(bool isPositive) async {
    if (_saving || _feedbackGiven) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _snack('Geri bildirim için giriş yapmalısınız.', isError: true);
      return;
    }

    setState(() => _saving = true);

    final feedbackType = isPositive ? 'dogru' : 'yanlis';

    try {
      await FirebaseFirestore.instance.collection('feedbacks').add({
        'uid': uid,
        'url': widget.result.url,
        'system_label': widget.result.label,
        'user_feedback': feedbackType,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() => _feedbackGiven = true);
      _snack(isPositive ? 'Geri bildiriminiz için teşekkürler!' : 'Geri bildiriminizi not aldık.');

    } catch (e) {
      _snack('Hata oluştu: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Haber Kaynağı", style: TextStyle(fontSize: 12, color: Colors.grey)),
            Text(r.domain, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        bottom: _progress < 100
            ? PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: LinearProgressIndicator(value: _progress / 100.0, minHeight: 2),
        )
            : null,
      ),
      body: Column(
        children: [
          // 1. ÜST PANEL: İki kutulu analiz (Yapay Zeka + Google)
          _AnalysisDashboard(
            result: r,
            onFeedback: _saveFeedback,
            isFeedbackGiven: _feedbackGiven,
            isSaving: _saving,
          ),

          const Divider(height: 1, thickness: 1, color: Colors.black12),

          // 2. WEBVIEW
          Expanded(
            child: Stack(
              children: [
                WebViewWidget(controller: _webCtrl),
                if (_progress < 100)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text("Haber Yükleniyor...", style: TextStyle(color: Colors.white)),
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

class _AnalysisDashboard extends StatelessWidget {
  final AnalyzeResult result;
  final Function(bool) onFeedback;
  final bool isFeedbackGiven;
  final bool isSaving;

  const _AnalysisDashboard({
    required this.result,
    required this.onFeedback,
    required this.isFeedbackGiven,
    required this.isSaving,
  });

  Color _getColor(double score) {
    if (score >= 70) return Colors.green;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // --- BURASI DEĞİŞTİ: ARTIK 2 KUTU VAR ---
          Row(
            children: [
              // 1. KUTU: YAPAY ZEKA (METİN)
              Expanded(
                child: _ScoreCard(
                  title: "Yapay Zeka",
                  score: result.textScore,
                  icon: Icons.psychology_rounded, // Beyin ikonu
                  color: _getColor(result.textScore),
                ),
              ),
              const SizedBox(width: 12),

              // 2. KUTU: GOOGLE ARAMA SONUCU
              Expanded(
                child: _ScoreCard(
                  title: "Google Teyit",
                  score: result.domainScore, // Python'dan gelen Google puanı burada
                  icon: Icons.travel_explore, // Arama/Dünya ikonu
                  color: _getColor(result.domainScore),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // GERİ BİLDİRİM KISMI (AYNI KALDI)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Sizce bu analiz doğru mu?",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54),
                ),
                if (isSaving)
                  const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                else if (isFeedbackGiven)
                  const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 20),
                      SizedBox(width: 6),
                      Text("Kaydedildi", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  )
                else
                  Row(
                    children: [
                      _FeedbackButton(
                        icon: Icons.thumb_up_rounded,
                        color: Colors.green,
                        onTap: () => onFeedback(true),
                      ),
                      const SizedBox(width: 12),
                      _FeedbackButton(
                        icon: Icons.thumb_down_rounded,
                        color: Colors.red,
                        onTap: () => onFeedback(false),
                      ),
                    ],
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final String title;
  final double score;
  final IconData icon;
  final Color color;

  const _ScoreCard({
    required this.title,
    required this.score,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // API 0-100 arası gönderiyor
    final percent = score.toInt();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          SizedBox(
            height: 44,
            width: 44,
            child: Stack(
              children: [
                Center(
                  child: CircularProgressIndicator(
                    // Grafik 0.0-1.0 arası ister, o yüzden 100'e bölüyoruz
                    value: score / 100,
                    strokeWidth: 4,
                    backgroundColor: color.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                Center(
                  child: Icon(icon, size: 20, color: color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1, // Yazı taşarsa ... koy
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
                Text(
                  "%$percent",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FeedbackButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}