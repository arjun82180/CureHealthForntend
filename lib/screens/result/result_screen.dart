import 'dart:io';
import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/theme.dart';
import '../../utils/logo_asset.dart';
import '../chat/chat_screen.dart';

class ResultScreen extends StatefulWidget {
  final List<String> symptoms;
  final Map<String, dynamic> result;
  const ResultScreen({super.key, required this.symptoms, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late List<Map<String, dynamic>> predictions;
  late List<String> doctors;
  late List<String> medicines;
  late List<String> followupQuestions;
  late String topDisease;
  late List<Map<String, dynamic>> allFollowups; // [{disease, questions}, ...]

  @override
  void initState() {
    super.initState();
    predictions    = List<Map<String, dynamic>>.from(widget.result['predictions'] ?? []);
    doctors        = List<String>.from(widget.result['recommended_doctors'] ?? []);
    medicines      = List<String>.from(widget.result['recommended_medicines'] ?? []);
    followupQuestions = List<String>.from(widget.result['followup_questions'] ?? []);
    topDisease     = widget.result['top_disease'] as String? ??
        (predictions.isNotEmpty ? predictions.first['disease'] as String : '');

    // ── Severity order: low → medium → high ──
    const severityOrder = {'low': 0, 'medium': 1, 'high': 2};
    predictions.sort((a, b) {
      final aRank = severityOrder[a['severity'] ?? 'low'] ?? 0;
      final bRank = severityOrder[b['severity'] ?? 'low'] ?? 0;
      return aRank.compareTo(bRank);
    });

    // Build allFollowups from per-prediction data if all_followups not present
    final raw = widget.result['all_followups'];
    if (raw != null) {
      allFollowups = List<Map<String, dynamic>>.from(raw);
    } else {
      allFollowups = predictions
          .where((p) => (p['followup_questions'] as List?)?.isNotEmpty == true)
          .map((p) => {
        'disease': p['disease'] as String,
        'questions': List<String>.from(p['followup_questions'] ?? []),
      })
          .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final severity    = widget.result['overall_severity'] ?? 'low';
    final isEmergency = widget.result['is_emergency'] == true;
    final sevColor    = AppColors.severityColor(severity);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textWhite),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Analysis Result', style: TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primary),
            tooltip: 'Download PDF',
            onPressed: () => _generatePDF(context, predictions, doctors, medicines),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Emergency banner
          if (isEmergency) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.danger, width: 1.5),
              ),
              child: const Row(children: [
                Text('🚨', style: TextStyle(fontSize: 22)),
                SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Seek Immediate Medical Attention', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800, fontSize: 14)),
                  Text('Call 112 (India) / 911 (US) immediately', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                ])),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // Severity card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sevColor.withOpacity(0.3)),
              boxShadow: [BoxShadow(color: sevColor.withOpacity(0.1), blurRadius: 15)],
            ),
            child: Row(children: [
              Container(
                width: 54, height: 54,
                decoration: BoxDecoration(color: sevColor.withOpacity(0.15), shape: BoxShape.circle),
                child: Center(child: Text(severity == 'high' ? '🔴' : severity == 'medium' ? '🟡' : '🟢', style: const TextStyle(fontSize: 26))),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  severity == 'high' ? 'High Severity' : severity == 'medium' ? 'Moderate' : 'Low Severity',
                  style: TextStyle(color: sevColor, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                Text('${widget.symptoms.length} symptoms analyzed', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ])),
              if (severity == 'high')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.danger.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.danger.withOpacity(0.3))),
                  child: const Text('See Doctor', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
          const SizedBox(height: 16),

          // Symptoms analyzed
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.bgCardBorder)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Text('🔍', style: TextStyle(fontSize: 16)),
                SizedBox(width: 8),
                Text('Symptoms Analyzed', style: TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: widget.symptoms.map((s) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                ),
                child: Text(s, style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
              )).toList()),
            ]),
          ),
          const SizedBox(height: 16),

          // Possible conditions title
          const Text('🧬 Possible Conditions', style: TextStyle(color: AppColors.textWhite, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Based on AI analysis — not a diagnosis', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 10),

          // ── Follow-up Q&A — one per predicted disease ──
          if (allFollowups.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Text('🔍', style: TextStyle(fontSize: 18)),
                SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Smart Follow-up Questions', style: TextStyle(color: AppColors.textWhite, fontSize: 16, fontWeight: FontWeight.w800)),
                  Text('Answer to improve accuracy for each condition', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                ]),
              ]),
            ),
            ...allFollowups.map((item) {
              final disease = item['disease'] as String;
              final questions = List<String>.from(item['questions'] ?? []);
              if (questions.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _FollowUpWidget(
                  questions: questions,
                  topDisease: disease,
                  onComplete: (yesCount) {
                    setState(() {
                      final idx = predictions.indexWhere((p) => p['disease'] == disease);
                      if (idx >= 0) {
                        final bonus = (yesCount / questions.length * 18).round();
                        final current = (predictions[idx]['probability'] as num).toDouble();
                        predictions[idx]['probability'] = (current + bonus).clamp(0, 96).toDouble();
                      }
                    });
                  },
                ),
              );
            }),
            const SizedBox(height: 4),
          ],

          // Predictions
          ...predictions.take(5).map((p) => _PredictionCard(prediction: p)),
          const SizedBox(height: 16),

          // Medicines — only from top disease (Improvement 5)
          if (medicines.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.bgCardBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('💊', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Medicines', style: TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w700)),
                    if (topDisease.isNotEmpty)
                      Text('For: $topDisease', style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                  ])),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.warning.withOpacity(0.3))),
                  child: const Row(children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 14),
                    SizedBox(width: 6),
                    Expanded(child: Text('Always consult a doctor before taking any medicine.', style: TextStyle(color: AppColors.warning, fontSize: 11, fontWeight: FontWeight.w600))),
                  ]),
                ),
                const SizedBox(height: 10),
                ...medicines.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(m, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500))),
                  ]),
                )),
              ]),
            ),
            const SizedBox(height: 16),
          ],



          // Recommended doctors
          if (doctors.isNotEmpty) ...[
            const Text('👨‍⚕️ Recommended Specialists', style: TextStyle(color: AppColors.textWhite, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ...doctors.map((d) => _DoctorCard(doctorType: d)),
            const SizedBox(height: 16),
          ],

          // Prevention
          if (predictions.isNotEmpty && (predictions.first['prevention'] as List? ?? []).isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.bgCardBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Text('✅', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Text('Prevention Tips', style: TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 10),
                ...List<String>.from(predictions.first['prevention'] ?? []).map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tip, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13))),
                  ]),
                )),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Action buttons
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChatScreen(contextSymptoms: widget.symptoms, topDisease: predictions.isNotEmpty ? predictions.first['disease'] : null),
              )),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF00B894)]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 15)],
                ),
                child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.chat_bubble_rounded, color: AppColors.bg, size: 18),
                  SizedBox(width: 6),
                  Text('Ask AI Chat', style: TextStyle(color: AppColors.bg, fontWeight: FontWeight.w800, fontSize: 14)),
                ])),
              ),
            )),
            const SizedBox(width: 10),
            Expanded(child: GestureDetector(
              onTap: () => _generatePDF(context, predictions, doctors, medicines),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                ),
                child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.picture_as_pdf_rounded, color: AppColors.primary, size: 18),
                  SizedBox(width: 6),
                  Text('PDF Report', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 14)),
                ])),
              ),
            )),
          ]),
          const SizedBox(height: 16),

          // Disclaimer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.bgCardLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.bgCardBorder)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 14),
              SizedBox(width: 8),
              Expanded(child: Text(
                'DISCLAIMER: This AI analysis is for informational purposes only. It is NOT a medical diagnosis. Consult a qualified healthcare professional.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.5),
              )),
            ]),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Future<void> _generatePDF(BuildContext context, List predictions, List doctors, List medicines) async {
    try {
      final doc  = pw.Document();
      final user = FirebaseAuth.instance.currentUser;
      final now  = DateFormat('dd MMMM yyyy, hh:mm a').format(DateTime.now());
      final fileName = 'CureHealth_Report_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';

      // Logo from embedded bytes — works on all devices
      final pw.ImageProvider? logoImage = pw.MemoryImage(kLogoBytes);

      // Colors
      const teal      = PdfColor.fromInt(0xFF00D4AA);
      const darkBg    = PdfColor.fromInt(0xFF060C14);
      const cardBg    = PdfColor.fromInt(0xFF111827);
      const borderCol = PdfColor.fromInt(0xFF1E2D40);
      const textWhite = PdfColor.fromInt(0xFFFFFFFF);
      const textGrey  = PdfColor.fromInt(0xFF8B9EC7);
      const redCol    = PdfColor.fromInt(0xFFFF4757);
      const yellowCol = PdfColor.fromInt(0xFFFFB800);

      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (ctx) {
          final pageW = PdfPageFormat.a4.availableWidth;
          final pageH = PdfPageFormat.a4.availableHeight;

          return pw.Stack(children: [

            // ═══════════════════════════════════════
            //  TOP WAVE — teal swoosh top-left
            // ═══════════════════════════════════════
            pw.Positioned(
              top: 0, left: 0, right: 0,
              child: pw.CustomPaint(
                size: PdfPoint(pageW, 108),
                painter: (canvas, size) {
                  // Outer darker wave
                  canvas.setFillColor(PdfColor.fromInt(0xFF00B894));
                  canvas.moveTo(0, 0);
                  canvas.lineTo(size.x * 0.65, 0);
                  canvas.lineTo(size.x * 0.55, size.y * 0.5);
                  canvas.lineTo(size.x * 0.42, size.y * 0.75);
                  canvas.lineTo(size.x * 0.28, size.y * 0.88);
                  canvas.lineTo(0, size.y * 0.88);
                  canvas.closePath();
                  canvas.fillPath();
                  // Inner lighter wave
                  canvas.setFillColor(PdfColor.fromInt(0xFF00D4AA));
                  canvas.moveTo(0, 0);
                  canvas.lineTo(size.x * 0.52, 0);
                  canvas.lineTo(size.x * 0.43, size.y * 0.45);
                  canvas.lineTo(size.x * 0.30, size.y * 0.68);
                  canvas.lineTo(size.x * 0.18, size.y * 0.72);
                  canvas.lineTo(0, size.y * 0.72);
                  canvas.closePath();
                  canvas.fillPath();
                },
              ),
            ),

            // ═══════════════════════════════════════
            //  BOTTOM WAVE — teal swoosh bottom-right
            // ═══════════════════════════════════════
            pw.Positioned(
              bottom: 0, left: 0, right: 0,
              child: pw.CustomPaint(
                size: PdfPoint(pageW, 88),
                painter: (canvas, size) {
                  // Outer darker wave
                  canvas.setFillColor(PdfColor.fromInt(0xFF00B894));
                  canvas.moveTo(size.x * 0.38, size.y);
                  canvas.lineTo(size.x * 0.52, size.y * 0.72);
                  canvas.lineTo(size.x * 0.68, size.y * 0.40);
                  canvas.lineTo(size.x * 0.82, size.y * 0.15);
                  canvas.lineTo(size.x, 0);
                  canvas.lineTo(size.x, size.y);
                  canvas.closePath();
                  canvas.fillPath();
                  // Inner lighter wave
                  canvas.setFillColor(PdfColor.fromInt(0xFF00D4AA));
                  canvas.moveTo(size.x * 0.52, size.y);
                  canvas.lineTo(size.x * 0.64, size.y * 0.68);
                  canvas.lineTo(size.x * 0.78, size.y * 0.35);
                  canvas.lineTo(size.x * 0.90, size.y * 0.12);
                  canvas.lineTo(size.x, 0);
                  canvas.lineTo(size.x, size.y);
                  canvas.closePath();
                  canvas.fillPath();
                },
              ),
            ),

            // ═══════════════════════════════════════
            //  WATERMARK — faint logo center page
            // ═══════════════════════════════════════
            if (logoImage != null)
              pw.Positioned(
                top: pageH * 0.32,
                left: pageW * 0.28,
                child: pw.Opacity(
                  opacity: 0.06,
                  child: pw.Image(logoImage!, width: pageW * 0.44, height: pageW * 0.44, fit: pw.BoxFit.contain),
                ),
              ),

            // ═══════════════════════════════════════
            //  MAIN CONTENT
            // ═══════════════════════════════════════
            pw.Positioned(
              top: 0, left: 0, right: 0, bottom: 0,
              child: pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(32, 18, 32, 80),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [

                    // ── HEADER ROW ─────────────────────────
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        // Logo — teal circle bg to hide white PNG background
                        if (logoImage != null)
                          pw.Container(
                            width: 70, height: 70,
                            decoration: pw.BoxDecoration(
                              color: PdfColors.white,
                              shape: pw.BoxShape.circle,
                              border: pw.Border.all(color: PdfColor.fromInt(0xFF00B894), width: 2),
                            ),
                            child: pw.Padding(
                              padding: const pw.EdgeInsets.all(4),
                              child: pw.Image(logoImage!, fit: pw.BoxFit.contain),
                            ),
                          ),
                        pw.SizedBox(width: 14),
                        // App name + tagline — white text on wave
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Row(children: [
                              pw.Text('Cure', style: pw.TextStyle(
                                  color: PdfColor.fromInt(0xFF004D40),
                                  fontSize: 28, fontWeight: pw.FontWeight.bold)),
                              pw.Text('Health', style: pw.TextStyle(
                                  color: PdfColor.fromInt(0xFF00897B),
                                  fontSize: 28, fontWeight: pw.FontWeight.bold)),
                            ]),
                            pw.Text('AI-Powered Health Assistant',
                                style: pw.TextStyle(color: PdfColors.grey700, fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 2),
                            pw.Text('Powered by Groq LLaMA 3.3',
                                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 8)),
                          ],
                        ),
                        pw.Spacer(),
                        // Report badge top-right
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromInt(0xFF00B894),
                            borderRadius: pw.BorderRadius.circular(5),
                          ),
                          child: pw.Text('AI HEALTH REPORT',
                              style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 8, fontWeight: pw.FontWeight.bold, letterSpacing: 1.0)),
                        ),
                      ],
                    ),

                    pw.SizedBox(height: 14),

                    // ── PATIENT INFO BAR ───────────────────
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
                      ),
                      child: pw.Row(children: [
                        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                          pw.Text('PATIENT', style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 7, letterSpacing: 0.8)),
                          pw.SizedBox(height: 2),
                          pw.Text(user?.displayName ?? 'N/A',
                              style: pw.TextStyle(color: PdfColors.black, fontSize: 13, fontWeight: pw.FontWeight.bold)),
                        ]),
                        pw.SizedBox(width: 40),
                        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                          pw.Text('DATE & TIME', style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 7, letterSpacing: 0.8)),
                          pw.SizedBox(height: 2),
                          pw.Text(now, style: pw.TextStyle(color: PdfColors.black, fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        ]),
                      ]),
                    ),

                    pw.SizedBox(height: 16),

                    // ── SYMPTOMS ──────────────────────────
                    _pdfSectionLight(label: 'SYMPTOMS REPORTED'),
                    pw.SizedBox(height: 7),
                    pw.Wrap(
                      spacing: 6, runSpacing: 5,
                      children: widget.symptoms.map((s) => pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFE6FAF7),
                          borderRadius: pw.BorderRadius.circular(20),
                          border: pw.Border.all(color: PdfColor.fromInt(0xFF00B894), width: 1),
                        ),
                        child: pw.Text(s, style: pw.TextStyle(
                            color: PdfColor.fromInt(0xFF00875A), fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      )).toList(),
                    ),

                    pw.SizedBox(height: 14),
                    pw.Divider(color: PdfColors.grey200, thickness: 0.6),
                    pw.SizedBox(height: 12),

                    // ── CONDITIONS ────────────────────────
                    _pdfSectionLight(label: 'POSSIBLE CONDITIONS'),
                    pw.SizedBox(height: 8),
                    ...predictions.take(3).toList().asMap().entries.map((e) {
                      final i = e.key;
                      final p = e.value as Map;
                      final prob = (p['probability'] as num).toDouble();
                      final sev  = p['severity'] ?? 'low';
                      final sevColor = sev == 'high' ? PdfColors.red600
                          : sev == 'medium' ? PdfColors.orange600
                          : PdfColors.teal600;
                      return pw.Container(
                        margin: const pw.EdgeInsets.only(bottom: 7),
                        padding: const pw.EdgeInsets.all(11),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius: pw.BorderRadius.circular(6),
                          border: pw.Border.all(color: PdfColors.grey200, width: 0.8),
                          boxShadow: [pw.BoxShadow(color: PdfColors.grey200, blurRadius: 2, offset: const PdfPoint(0,1))],
                        ),
                        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                          pw.Row(children: [
                            pw.Container(
                              width: 20, height: 20,
                              decoration: pw.BoxDecoration(
                                color: i == 0 ? PdfColor.fromInt(0xFF00B894) : PdfColors.grey200,
                                shape: pw.BoxShape.circle,
                              ),
                              child: pw.Center(child: pw.Text('${i+1}',
                                  style: pw.TextStyle(
                                      color: i == 0 ? PdfColors.white : PdfColors.grey600,
                                      fontSize: 9, fontWeight: pw.FontWeight.bold))),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Expanded(child: pw.Text(_cleanText('${p['disease'] ?? ''}'),
                                style: pw.TextStyle(color: PdfColors.black, fontSize: 13, fontWeight: pw.FontWeight.bold))),
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: pw.BoxDecoration(
                                color: PdfColor(sevColor.red, sevColor.green, sevColor.blue, 0.10),
                                borderRadius: pw.BorderRadius.circular(3),
                                border: pw.Border.all(color: sevColor, width: 0.7),
                              ),
                              child: pw.Text(sev.toUpperCase(),
                                  style: pw.TextStyle(color: sevColor, fontSize: 7, fontWeight: pw.FontWeight.bold, letterSpacing: 0.7)),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Text('${prob.toStringAsFixed(1)}%',
                                style: pw.TextStyle(color: sevColor, fontSize: 14, fontWeight: pw.FontWeight.bold)),
                          ]),
                          pw.SizedBox(height: 6),
                          pw.LinearProgressIndicator(
                            value: (prob / 100).clamp(0.0, 1.0),
                            backgroundColor: PdfColors.grey200,
                            valueColor: sevColor,
                            minHeight: 4,

                          ),
                          if ((p['description'] ?? '').isNotEmpty) ...[
                            pw.SizedBox(height: 5),
                            pw.Text(_cleanText('${p['description']}'),
                                style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9)),
                          ],
                        ]),
                      );
                    }).toList(),

                    if (medicines.isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Divider(color: PdfColors.grey200, thickness: 0.6),
                      pw.SizedBox(height: 10),
                      _pdfSectionLight(label: 'COMMON MEDICINES'),
                      pw.SizedBox(height: 3),
                      pw.Text('For informational purposes only. Always consult a doctor.',
                          style: const pw.TextStyle(color: PdfColors.grey500, fontSize: 8)),
                      pw.SizedBox(height: 7),
                      pw.Wrap(
                        spacing: 5, runSpacing: 5,
                        children: medicines.map((m) => pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromInt(0xFFF5F5F5),
                            borderRadius: pw.BorderRadius.circular(4),
                            border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
                          ),
                          child: pw.Text(_cleanText('$m'),
                              style: const pw.TextStyle(color: PdfColors.grey800, fontSize: 9)),
                        )).toList(),
                      ),
                    ],

                    if (doctors.isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Divider(color: PdfColors.grey200, thickness: 0.6),
                      pw.SizedBox(height: 10),
                      _pdfSectionLight(label: 'RECOMMENDED SPECIALISTS'),
                      pw.SizedBox(height: 7),
                      pw.Wrap(
                        spacing: 6, runSpacing: 6,
                        children: doctors.map((d) => pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromInt(0xFFEEF6FF),
                            borderRadius: pw.BorderRadius.circular(5),
                            border: pw.Border.all(color: PdfColor.fromInt(0xFF4C9EFF), width: 0.7),
                          ),
                          child: pw.Text(_cleanText('$d'),
                              style: pw.TextStyle(color: PdfColor.fromInt(0xFF1A6FCC), fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        )).toList(),
                      ),
                    ],

                    pw.SizedBox(height: 16),

                    // ── DISCLAIMER ────────────────────────
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFFFFFBEB),
                        borderRadius: pw.BorderRadius.circular(5),
                        border: pw.Border.all(color: PdfColors.orange300, width: 0.7),
                      ),
                      child: pw.Text(
                        'DISCLAIMER: This AI-generated report is for informational purposes only and does not constitute a medical diagnosis. Always consult a qualified healthcare professional.',
                        style: const pw.TextStyle(color: PdfColors.orange900, fontSize: 8),
                      ),
                    ),

                  ],
                ),
              ),
            ),

            // ── FOOTER inside bottom wave ──────────────
            pw.Positioned(
              bottom: 18, left: 32, right: 32,
              child: pw.Row(children: [
                if (logoImage != null) ...[
                  pw.Container(width: 16, height: 16,
                      child: pw.Image(logoImage!, fit: pw.BoxFit.contain)),
                  pw.SizedBox(width: 6),
                ],
                pw.Text('CureHealth AI  •  AI-Powered Health Assistant',
                    style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold)),
              ]),
            ),

          ]);
        },
      ));

      final bytes = await doc.save();

      // Save to Downloads folder
      final dir = Directory('/storage/emulated/0/Download');
      if (!await dir.exists()) await dir.create(recursive: true);
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('PDF Saved!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  Text('Check Downloads folder', style: TextStyle(fontSize: 10, color: Colors.white70)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => Printing.layoutPdf(onLayout: (_) async => bytes, name: fileName),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Open', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
          ]),
          backgroundColor: AppColors.primary.withOpacity(0.95),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      }

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('PDF Error: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  // Clean special chars that PDF fonts can't render
  String _cleanText(String t) => t
      .replaceAll('®', '(R)')
      .replaceAll('™', '(TM)')
      .replaceAll('©', '(C)')
      .replaceAll('\u2019', "'")
      .replaceAll('\u2018', "'")
      .replaceAll('\u201c', '"')
      .replaceAll('\u201d', '"')
      .replaceAll(RegExp(r'[^\x00-\x7F]'), '');

  pw.Widget _pdfSection({required String label}) {
    return pw.Row(children: [
      pw.Container(width: 3, height: 14,
          decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF00D4AA),
              borderRadius: pw.BorderRadius.circular(2))),
      pw.SizedBox(width: 8),
      pw.Text(label, style: pw.TextStyle(
          color: PdfColor.fromInt(0xFF00D4AA),
          fontSize: 11, fontWeight: pw.FontWeight.bold, letterSpacing: 1.2)),
    ]);
  }

  pw.Widget _pdfSectionLight({required String label}) {
    return pw.Row(children: [
      pw.Container(width: 3, height: 14,
          decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF00B894),
              borderRadius: pw.BorderRadius.circular(2))),
      pw.SizedBox(width: 8),
      pw.Text(label, style: pw.TextStyle(
          color: PdfColor.fromInt(0xFF00B894),
          fontSize: 11, fontWeight: pw.FontWeight.bold, letterSpacing: 1.2)),
    ]);
  }
}


// ══════════════════════════════════════════════════════
//  Interactive Follow-up Q&A Widget
// ══════════════════════════════════════════════════════
class _FollowUpWidget extends StatefulWidget {
  final List<String> questions;
  final String topDisease;
  final void Function(int yesCount) onComplete;
  const _FollowUpWidget({required this.questions, required this.topDisease, required this.onComplete});

  @override
  State<_FollowUpWidget> createState() => _FollowUpWidgetState();
}

class _FollowUpWidgetState extends State<_FollowUpWidget> {
  int _current = 0;
  int _yesCount = 0;
  bool _done = false;
  final List<bool?> _answers = [];

  @override
  void initState() {
    super.initState();
    _answers.addAll(List.filled(widget.questions.length, null));
  }

  void _answer(bool yes) {
    setState(() {
      _answers[_current] = yes;
      if (yes) _yesCount++;
      if (_current < widget.questions.length - 1) {
        _current++;
      } else {
        _done = true;
        widget.onComplete(_yesCount);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return _buildSummary();

    final q = widget.questions[_current];
    final progress = (_current) / widget.questions.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withOpacity(0.35)),
        boxShadow: [BoxShadow(color: AppColors.primaryGlow.withOpacity(0.2), blurRadius: 16)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppColors.primaryGlow, borderRadius: BorderRadius.circular(20)),
            child: Text('🔍 ${widget.topDisease}', style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          Text('${_current + 1}/${widget.questions.length}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),

        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.bgCardLight,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            minHeight: 5,
          ),
        ),
        const SizedBox(height: 14),

        // Title
        const Text('Quick Follow-up', style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1)),
        const SizedBox(height: 6),

        // Question
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bgCardLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(q, style: const TextStyle(color: AppColors.textWhite, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
        ),
        const SizedBox(height: 16),

        // Yes / No buttons
        Row(children: [
          Expanded(child: GestureDetector(
            onTap: () => _answer(false),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.danger.withOpacity(0.35)),
              ),
              child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('✗', style: TextStyle(color: AppColors.danger, fontSize: 18, fontWeight: FontWeight.w900)),
                SizedBox(width: 6),
                Text('No', style: TextStyle(color: AppColors.danger, fontSize: 15, fontWeight: FontWeight.w800)),
              ])),
            ),
          )),
          const SizedBox(width: 12),
          Expanded(child: GestureDetector(
            onTap: () => _answer(true),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF00B894)]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 12)],
              ),
              child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('✓', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                SizedBox(width: 6),
                Text('Yes', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
              ])),
            ),
          )),
        ]),
      ]),
    );
  }

  Widget _buildSummary() {
    final total = widget.questions.length;
    final pct   = (_yesCount / total * 100).round();
    final likely = pct >= 60;
    final color  = likely ? AppColors.danger : AppColors.primary;
    final msg    = pct >= 75
        ? 'Strong match — consult a doctor soon'
        : pct >= 40
        ? 'Possible match — monitor symptoms'
        : 'Low match — may not be ${widget.topDisease}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(likely ? '⚠️' : '✅', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Follow-up Complete', style: TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w800)),
            Text(widget.topDisease, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.4))),
            child: Text('$_yesCount/$total Yes', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 14),

        // Score bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: _yesCount / total,
            backgroundColor: AppColors.bgCardLight,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
        const SizedBox(height: 10),
        Text(msg, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),

        // Answer review
        ...widget.questions.asMap().entries.map((e) {
          final ans = e.key < _answers.length ? _answers[e.key] : null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                ans == true ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: ans == true ? AppColors.primary : AppColors.danger,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(e.value, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.3))),
            ]),
          );
        }),
      ]),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  final Map<String, dynamic> prediction;
  const _PredictionCard({required this.prediction});

  @override
  Widget build(BuildContext context) {
    final prob = (prediction['probability'] as num).toDouble();
    final severity = prediction['severity'] ?? 'low';
    final color = AppColors.severityColor(severity);
    final disease = prediction['disease'] ?? '';
    final desc = prediction['description'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.06), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(disease, style: const TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w800))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.3))),
            child: Text(severity.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (prob / 100).clamp(0, 1),
              backgroundColor: AppColors.bgCardLight,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          )),
          const SizedBox(width: 10),
          Text('${prob.toStringAsFixed(0)}%', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800)),
        ]),
        if (desc.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(desc, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
        ],
      ]),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final String doctorType;
  const _DoctorCard({required this.doctorType});

  static const _emojis = {
    'General Physician': '👨‍⚕️', 'Neurologist': '🧠', 'Cardiologist': '❤️',
    'Gastroenterologist': '🫃', 'Dermatologist': '🔬', 'Pulmonologist': '🫁',
    'ENT Specialist': '👂', 'Orthopedist': '🦴', 'Urologist': '💧',
    'Psychiatrist': '🧘', 'Endocrinologist': '🏥', 'Haematologist': '🩸',
    'Nephrologist': '🫘', 'Rheumatologist': '🦵', 'Allergist': '🌿',
    'General Surgeon': '🔪', 'Infectious Disease Specialist': '🦠', 'Emergency Medicine': '🚑',
  };

  @override
  Widget build(BuildContext context) {
    final emoji = _emojis[doctorType] ?? '👨‍⚕️';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: AppColors.primaryGlow, shape: BoxShape.circle),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(doctorType, style: const TextStyle(color: AppColors.textWhite, fontSize: 14, fontWeight: FontWeight.w700))),
        Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primary.withOpacity(0.5)),
      ]),
    );
  }
}