import 'package:flutter/material.dart';
import '../../utils/theme.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});
  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  int _selected = 1;

  @override
  Widget build(BuildContext context) {
    final plans = [
      {'label': 'Monthly', 'price': 'Rs.199', 'sub': 'per month', 'save': ''},
      {'label': 'Yearly', 'price': 'Rs.999', 'sub': 'per year', 'save': 'Save 58%'},
      {'label': 'Lifetime', 'price': 'Rs.1,999', 'sub': 'one time', 'save': 'Best Value'},
    ];
    final features = [
      ['Unlimited Symptom Checks', 'No daily limits', '0x1F50D'],
      ['Advanced AI Analysis', 'Powered by Gemini', '0x1F916'],
      ['Detailed Health Reports', 'PDF export included', '0x1F4CA'],
      ['Priority AI Chat', 'Faster smarter responses', '0x1F4AC'],
      ['Health Trends', 'Track over time', '0x1F4C8'],
      ['Health Reminders', 'Medication alerts', '0x1F514'],
      ['Doctor Connect', 'Book appointments', '0x1F468'],
      ['Priority Support', '24/7 customer care', '0x1F6E1'],
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded), onPressed: () => Navigator.pop(context)),
        title: const Text('CureHealth Premium'),
        backgroundColor: AppColors.bg,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Hero
          Container(
            width: double.infinity, padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A1040), Color(0xFF0D1B2A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFB800).withOpacity(0.3)),
              boxShadow: [BoxShadow(color: const Color(0xFFFFB800).withOpacity(0.1), blurRadius: 20)],
            ),
            child: const Column(children: [
              Icon(Icons.workspace_premium, color: Color(0xFFFFB800), size: 48),
              SizedBox(height: 12),
              Text('Unlock Full Power', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Get unlimited AI health analysis', style: TextStyle(color: Color(0xFFFFB800), fontSize: 14)),
            ]),
          ),
          const SizedBox(height: 24),
          const Text('Choose Plan', style: TextStyle(color: AppColors.textWhite, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(children: List.generate(3, (i) {
            final plan = plans[i];
            final active = _selected == i;
            return Expanded(child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
              child: GestureDetector(
                onTap: () => setState(() => _selected = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF1A1040) : AppColors.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: active ? const Color(0xFFFFB800) : AppColors.bgCardBorder, width: active ? 2 : 1),
                  ),
                  child: Column(children: [
                    if (plan['save']!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFFB800), borderRadius: BorderRadius.circular(6)),
                        child: Text(plan['save']!, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Colors.black)),
                      )
                    else const SizedBox(height: 12),
                    const SizedBox(height: 4),
                    Text(plan['price']!, style: TextStyle(color: active ? const Color(0xFFFFB800) : AppColors.textWhite, fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(plan['label']!, style: TextStyle(color: active ? AppColors.textPrimary : AppColors.textMuted, fontSize: 11)),
                  ]),
                ),
              ),
            ));
          })),
          const SizedBox(height: 24),
          const Text('Everything Included', style: TextStyle(color: AppColors.textWhite, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...features.map((f) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.bgCardBorder)),
            child: Row(children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFFFB800).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Center(child: Icon(Icons.star, color: Color(0xFFFFB800), size: 18))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f[0], style: const TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w700, fontSize: 13)),
                Text(f[1], style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ])),
              const Icon(Icons.check_circle_rounded, color: Color(0xFFFFB800), size: 16),
            ]),
          )),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment coming soon!'), backgroundColor: AppColors.primary, behavior: SnackBarBehavior.floating)),
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFB800), Color(0xFFFF6B00)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: const Color(0xFFFFB800).withOpacity(0.4), blurRadius: 20)],
              ),
              child: Center(child: Text('Get ${plans[_selected]['label']!} Plan', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16))),
            ),
          ),
          const SizedBox(height: 10),
          const Center(child: Text('Cancel anytime - Secure payment', style: TextStyle(color: AppColors.textMuted, fontSize: 11))),
          const SizedBox(height: 30),
        ]),
      ),
    );
  }
}
