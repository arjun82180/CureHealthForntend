import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../bodymapscreen.dart';
import '../result/result_screen.dart';

class SymptomCheckerScreen extends StatefulWidget {
  const SymptomCheckerScreen({super.key});
  @override
  State<SymptomCheckerScreen> createState() => _SymptomCheckerScreenState();
}

class _SymptomCheckerScreenState extends State<SymptomCheckerScreen>
    with TickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  List<Map<String, dynamic>> _allSymptoms = [];
  List<Map<String, dynamic>> _filtered    = [];
  final Set<String> _selected = {};
  String _activeCategory  = 'all';
  bool _loadingSymptoms   = true;
  bool _listening         = false;
  bool _analyzing         = false;

  // ── Animations ──────────────────────────────────────────────
  late final AnimationController _headerCtrl;
  late final AnimationController _scanCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _analyzeCtrl;
  late final AnimationController _gridCtrl;

  late final Animation<double> _headerFade;
  late final Animation<double> _headerSlide;
  late final Animation<double> _glowPulse;
  late final Animation<double> _analyzePulse;

  static const _quickCombos = [
    {'label': 'Fever & Cough',  'symptoms': ['Fever', 'Cough', 'Fatigue'],           'icon': '🤒', 'color': 0xFFFF6B6B},
    {'label': 'Headache',       'symptoms': ['Headache', 'Fever'],                    'icon': '🤕', 'color': 0xFFB06EFF},
    {'label': 'Stomach',        'symptoms': ['Stomach Pain', 'Nausea'],               'icon': '🤢', 'color': 0xFF00C896},
    {'label': 'Skin Rash',      'symptoms': ['Rash', 'Itching'],                      'icon': '🔴', 'color': 0xFFF5A623},
    {'label': 'Joint Pain',     'symptoms': ['Joint Stiffness', 'Swelling'],          'icon': '🦵', 'color': 0xFF4C9EFF},
    {'label': 'Sore Throat',    'symptoms': ['Sore Throat', 'Fever'],                 'icon': '🤧', 'color': 0xFFFF6B9D},
    {'label': 'Chest Pain',     'symptoms': ['Chest Pain', 'Shortness of Breath'],   'icon': '💗', 'color': 0xFFFF4757},
    {'label': 'Dizziness',      'symptoms': ['Dizziness', 'Nausea'],                 'icon': '😵', 'color': 0xFF9B6FFF},
  ];

  static const _categories = [
    'all', 'general', 'respiratory', 'digestive',
    'neuro', 'cardiac', 'skin', 'urinary', 'mental',
  ];
  static const _catLabels = {
    'all': '✦ All',        'general': '🌡 General',    'respiratory': '🫁 Lung',
    'digestive': '🫃 Gut', 'neuro': '🧠 Neuro',        'cardiac': '❤️ Heart',
    'skin': '🧴 Skin',     'urinary': '💧 Urinary',    'mental': '🧘 Mental',
  };
  static const _catColors = {
    'all':         AppColors.primary,
    'general':     AppColors.primary,
    'respiratory': Color(0xFF4C9EFF),
    'digestive':   Color(0xFF00C896),
    'neuro':       Color(0xFF9B6FFF),
    'cardiac':     Color(0xFFFF4757),
    'skin':        Color(0xFFF5A623),
    'urinary':     Color(0xFF00D4FF),
    'mental':      Color(0xFFFF6B9D),
  };

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadSymptoms();
  }

  void _initAnimations() {
    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _headerFade  = CurvedAnimation(parent: _headerCtrl, curve: const Interval(0, 0.6));
    _headerSlide = Tween<double>(begin: -24.0, end: 0.0).animate(
        CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOutCubic));

    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))..repeat();

    _glowCtrl  = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _glowPulse = Tween<double>(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    _analyzeCtrl  = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _analyzePulse = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _analyzeCtrl, curve: Curves.easeInOut));

    _gridCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    _scanCtrl.dispose();
    _glowCtrl.dispose();
    _analyzeCtrl.dispose();
    _gridCtrl.dispose();
    _searchCtrl.dispose();
    _speech.stop();
    _speech.cancel();
    super.dispose();
  }

  Future<void> _loadSymptoms() async {
    final data = await ApiService.getSymptoms();
    setState(() {
      _allSymptoms     = List<Map<String, dynamic>>.from(data['symptoms'] ?? []);
      _filtered        = _allSymptoms;
      _loadingSymptoms = false;
    });
    _gridCtrl.forward();
  }

  void _filterSymptoms(String query) {
    setState(() {
      _filtered = _allSymptoms.where((s) {
        final matchQ = s['name'].toString().toLowerCase().contains(query.toLowerCase());
        final matchC = _activeCategory == 'all' || s['category'] == _activeCategory;
        return matchQ && matchC;
      }).toList();
    });
  }

  void _setCategory(String cat) {
    setState(() => _activeCategory = cat);
    _filterSymptoms(_searchCtrl.text);
    HapticFeedback.selectionClick();
    _gridCtrl.reset();
    _gridCtrl.forward();
  }

  void _toggleSymptom(String name) {
    HapticFeedback.lightImpact();
    setState(() => _selected.contains(name) ? _selected.remove(name) : _selected.add(name));
  }

  void _applyCombo(List<dynamic> symptoms) {
    HapticFeedback.mediumImpact();
    final syms = symptoms.map((s) => s as String).toList();
    // Agar sab already selected hain to unselect, warna sab select karo
    final allSelected = syms.every((s) => _selected.contains(s));
    setState(() {
      if (allSelected) {
        for (final s in syms) _selected.remove(s);
      } else {
        for (final s in syms) _selected.add(s);
      }
    });
  }

  bool _speechInitialized = false;

  Future<bool> _initSpeech() async {
    if (_speechInitialized) return true;
    _speechInitialized = await _speech.initialize(
      onStatus: (status) {
        debugPrint('Speech status: $status');
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (error) {
        debugPrint('Speech error: ${error.errorMsg}');
        if (mounted) setState(() => _listening = false);
        // Permission ya unavailable error pe user ko batao
        if (error.errorMsg.contains('permission') || error.errorMsg.contains('not_available')) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('🎤 Mic permission required — Settings se allow karo'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ));
        }
      },
    );
    return _speechInitialized;
  }

  Future<void> _stopVoice() async {
    await _speech.stop();
    if (mounted) setState(() => _listening = false);
  }

  Future<void> _startVoice() async {
    if (!await _initSpeech()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('🎤 Speech recognition available nahi hai'),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    if (!mounted) return;
    setState(() => _listening = true);

    // en_IN = Indian English — English + Hinglish dono kaam karta hai
    // Hindi (Devanagari) words alias map se match honge
    await _speech.listen(
      localeId: 'en_IN',
      listenFor: const Duration(seconds: 10),
      pauseFor:  const Duration(seconds: 3),
      partialResults: true,
      onResult: (result) {
        if (!mounted) return;
        final words = result.recognizedWords.toLowerCase().trim();
        if (words.isEmpty) return;

        debugPrint('Voice heard: "$words"');

        // Naye selected symptoms track karo (already selected wale count nahi)
        final newlyFound = <String>[];

        // Spoken words ko individual tokens mein tod do
        final spokenTokens = words
            .replaceAll(RegExp(r'[,\.!?]'), ' ')
            .split(' ')
            .where((t) => t.length > 1)
            .toList();

        for (final s in _allSymptoms) {
          final name  = s['name'].toString().toLowerCase();
          final hindi = (s['hindi'] as String? ?? '').toLowerCase();

          // Already selected hai to skip
          if (_selected.contains(s['name'] as String)) continue;

          bool matched = false;

          // 1. Exact name match — "fever" bola to "fever" milega
          if (words.contains(name)) matched = true;

          // 2. Each spoken token se match — "fever cough" → both match
          if (!matched) {
            matched = spokenTokens.any((token) => name == token || name.contains(token) && token.length > 3);
          }

          // 3. Hindi field match (backend se)
          if (!matched && hindi.isNotEmpty && words.contains(hindi)) matched = true;

          // 4. Multi-word symptom — koi bhi meaningful word match karo
          if (!matched) {
            final nameWords = name.split(' ');
            if (nameWords.length > 1) {
              matched = nameWords.any((w) => w.length > 4 && spokenTokens.contains(w));
            }
          }

          // 5. Hindi-Devanagari + Roman aliases
          if (!matched) {
            matched = _matchHindiAlias(words, name);
          }

          if (matched) {
            newlyFound.add(s['name'] as String);
          }
        }

        if (newlyFound.isNotEmpty) {
          setState(() {
            for (final s in newlyFound) _selected.add(s);
          });
        }

        if (result.finalResult) {
          setState(() => _listening = false);
          final total = newlyFound.length;
          if (total > 0) {
            HapticFeedback.mediumImpact();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('🎤 $total symptom${total > 1 ? "s" : ""} detect hua: ${newlyFound.join(", ")}'),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              duration: const Duration(seconds: 3),
            ));
          }
        }
      },
    );
  }

  // Hindi-English alias map — Roman + Devanagari dono
  bool _matchHindiAlias(String spokenWords, String symptomName) {
    const aliases = <String, List<String>>{
      'fever':              ['bukhar', 'bukhaar', 'buxar', 'tap', 'garmi',
        'बुखार', 'बुखर', 'तेज बुखार', 'ताप'],
      'cough':              ['khansi', 'khaansi', 'khasi', 'khaasi',
        'खांसी', 'खासी', 'खांसी है'],
      'headache':           ['sir dard', 'sardard', 'sar dard', 'sir me dard',
        'सिर दर्द', 'सर दर्द', 'सिरदर्द'],
      'cold':               ['nazla', 'sardi', 'naak band', 'jukam', 'jukham',
        'जुकाम', 'सर्दी', 'नाक बंद', 'नजला'],
      'runny nose':         ['naak behna', 'naak se paani', 'nazla',
        'नाक बहना', 'नाक से पानी', 'बहती नाक'],
      'sore throat':        ['gale me dard', 'gala kharab', 'gale me kharash', 'khich khich',
        'गले में दर्द', 'गला खराब', 'गले में खराश'],
      'body ache':          ['badan dard', 'ang dard', 'dard', 'takaan',
        'बदन दर्द', 'शरीर दर्द', 'अंग दर्द'],
      'body aches':         ['badan dard', 'ang dard',
        'बदन दर्द', 'शरीर दर्द'],
      'fatigue':            ['thakan', 'kamzori', 'takaan', 'thakaan',
        'थकान', 'थकावट', 'कमजोरी', 'थका हुआ'],
      'weakness':           ['kamzori', 'shakti nahi',
        'कमजोरी', 'ताकत नहीं', 'शक्ति नहीं'],
      'nausea':             ['ulti aana', 'ji machalna', 'matli',
        'मतली', 'उल्टी आना', 'जी मचलना'],
      'vomiting':           ['ulti', 'vomit', 'qay',
        'उल्टी', 'वमन', 'कय'],
      'diarrhea':           ['dast', 'loose motion', 'pait kharab',
        'दस्त', 'लूज मोशन', 'पेट खराब'],
      'stomach pain':       ['pait dard', 'pet dard', 'pet me dard',
        'पेट दर्द', 'पेट में दर्द', 'पेट दर्द है'],
      'abdominal pain':     ['pait dard', 'pet dard',
        'पेट दर्द', 'उदर दर्द'],
      'chest pain':         ['seene me dard', 'sina dard', 'chat dard',
        'सीने में दर्द', 'छाती में दर्द', 'सीना दर्द'],
      'shortness of breath':['sans lena mushkil', 'dam ghutna', 'sans ki takleef',
        'सांस लेना मुश्किल', 'दम घुटना', 'सांस की तकलीफ'],
      'dizziness':          ['chakkar', 'chakker', 'sir ghoomna',
        'चक्कर', 'चक्कर आना', 'सिर घूमना'],
      'back pain':          ['kamar dard', 'peet dard', 'peeth dard',
        'कमर दर्द', 'पीठ दर्द', 'कमर में दर्द'],
      'joint pain':         ['jod dard', 'ghutne dard', 'haath dard',
        'जोड़ों में दर्द', 'घुटने दर्द', 'जोड़ दर्द'],
      'joint stiffness':    ['akad', 'jod akadna',
        'अकड़न', 'जोड़ अकड़ना'],
      'rash':               ['daane', 'laal daane', 'chamdi par daane',
        'दाने', 'लाल दाने', 'चर्म रोग'],
      'itching':            ['khujli', 'khaarish', 'jalan',
        'खुजली', 'खारिश', 'जलन'],
      'swelling':           ['sujan', 'sooja', 'phulna',
        'सूजन', 'सूजा हुआ', 'फूलना'],
      'loss of appetite':   ['bhook nahi', 'khaana nahi',
        'भूख नहीं', 'खाना नहीं', 'भूख न लगना'],
      'weight loss':        ['wajan kam', 'vajan ghata',
        'वजन कम', 'वजन घटना'],
      'night sweats':       ['raat ko paseena', 'raat paseena',
        'रात को पसीना', 'रात में पसीना'],
      'sweating':           ['paseena', 'pasina',
        'पसीना', 'पसीना आना'],
      'chills':             ['kapkapi', 'thithurana', 'thand lagna',
        'कंपकंपी', 'ठिठुरना', 'ठंड लगना'],
      'anxiety':            ['ghabrahat', 'tension', 'chinta',
        'घबराहट', 'चिंता', 'बेचैनी'],
      'insomnia':           ['neend nahi', 'neend na aana',
        'नींद नहीं', 'नींद न आना'],
      'depression':         ['udaasi', 'dil bujha', 'nirasha',
        'उदासी', 'निराशा', 'दिल बुझा'],
      'sneezing':           ['chheenk', 'achhi',
        'छींक', 'छींकना', 'आछी'],
      'ear pain':           ['kaan dard', 'kaan me dard',
        'कान दर्द', 'कान में दर्द'],
      'eye pain':           ['aankh dard', 'aankh me dard',
        'आंख दर्द', 'आंख में दर्द'],
      'blurred vision':     ['dhundhla dikhna', 'aankh se kam',
        'धुंधला दिखना', 'कम दिखना'],
      'high blood pressure':['bp high', 'blood pressure',
        'बीपी हाई', 'रक्तचाप'],
      'diabetes':           ['sugar', 'madhumeh',
        'शुगर', 'मधुमेह'],
    };

    for (final entry in aliases.entries) {
      if (symptomName.contains(entry.key)) {
        if (entry.value.any((alias) => spokenWords.contains(alias))) {
          return true;
        }
      }
    }
    return false;
  }

  Future<void> _analyze() async {
    if (_selected.isEmpty) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Row(children: [
          Icon(Icons.warning_rounded, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text('Select at least 1 symptom'),
        ]),
        backgroundColor: AppColors.warning,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }
    setState(() => _analyzing = true);
    try {
      final result = await ApiService.predictDisease(symptoms: _selected.toList());
      await AuthService.saveHealthCheck({
        'symptoms':              _selected.toList(),
        'predictions':           result['predictions'],
        'overall_severity':      result['overall_severity'],
        'recommended_doctors':   result['recommended_doctors'],
        'recommended_medicines': result['recommended_medicines'],
        'is_emergency':          result['is_emergency'],
        'timestamp':             result['timestamp'],
        'all_followups':         result['all_followups'],
      });
      if (mounted) {
        setState(() => _analyzing = false);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ResultScreen(symptoms: _selected.toList(), result: result),
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Analysis failed: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  // ── BUILD ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedBuilder(
        animation: Listenable.merge([_headerCtrl, _scanCtrl, _glowCtrl, _analyzeCtrl, _gridCtrl]),
        builder: (_, __) => Stack(children: [

          // ── Ambient top glow ──────────────────────────────
          Positioned(
            top: -60, left: 0, right: 0,
            child: Container(
              height: 260,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.08 * _glowPulse.value),
                    Colors.transparent,
                  ],
                  radius: 0.8,
                ),
              ),
            ),
          ),

          Column(children: [
            _buildHeader(),
            _buildSearchBar(),
            const SizedBox(height: 6),
            _buildQuickCombos(),
            const SizedBox(height: 4),
            _buildCategoryTabs(),
            const SizedBox(height: 6),
            Expanded(child: _buildSymptomGrid()),
          ]),

          // ── Floating selected pill bar ─────────────────────
          if (_selected.isNotEmpty)
            Positioned(
              bottom: 86, left: 16, right: 16,
              child: _SelectedBar(
                selected: _selected,
                onClear: () => setState(() => _selected.clear()),
              ),
            ),

          // ── Analyze button ─────────────────────────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _buildAnalyzeButton(),
          ),
        ]),
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader() {
    return Transform.translate(
      offset: Offset(0, _headerSlide.value),
      child: Opacity(
        opacity: _headerFade.value,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            border: Border(bottom: BorderSide(color: AppColors.primary.withOpacity(0.1))),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(children: [
                // Back button
                GestureDetector(
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.bgCardLight,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppColors.bgCardBorder),
                    ),
                    child: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textWhite, size: 16),
                  ),
                ),
                const SizedBox(width: 14),

                // Title + pulse dot
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Symptom Checker',
                        style: TextStyle(color: AppColors.textWhite, fontSize: 18,
                            fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                    Row(children: [
                      Container(
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withOpacity(0.5 + 0.5 * _glowPulse.value),
                          boxShadow: [BoxShadow(
                            color: AppColors.primary.withOpacity(0.4 * _glowPulse.value),
                            blurRadius: 6,
                          )],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _selected.isEmpty
                            ? 'Select your symptoms'
                            : '${_selected.length} symptom${_selected.length > 1 ? "s" : ""} selected',
                        style: TextStyle(
                          color: _selected.isEmpty ? AppColors.textMuted : AppColors.primary,
                          fontSize: 11, fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
                  ]),
                ),

                // Body Map button
                GestureDetector(
                  onTap: () async {
                    final result = await Navigator.push<List<String>>(
                      context,
                      MaterialPageRoute(builder: (_) => BodyMapScreen(alreadySelected: _selected.toList())),
                    );
                    if (result != null && result.isNotEmpty) {
                      setState(() {
                        for (final s in result) {
                          final match = _allSymptoms.firstWhere(
                                (sym) => sym['name'].toString().toLowerCase() == s.toLowerCase(),
                            orElse: () => <String, dynamic>{},
                          );
                          if (match.isNotEmpty) _selected.add(match['name'] as String);
                          else _selected.add(s);
                        }
                        _filterSymptoms(_searchCtrl.text);
                      });
                    }
                  },
                  child: Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppColors.secondary.withOpacity(0.35)),
                    ),
                    child: const Center(child: Text('🫀', style: TextStyle(fontSize: 17))),
                  ),
                ),
                const SizedBox(width: 8),

                // Voice button
                GestureDetector(
                  onTap: _listening ? _stopVoice : _startVoice,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: _listening ? AppColors.danger.withOpacity(0.15) : AppColors.bgCardLight,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _listening ? AppColors.danger : AppColors.bgCardBorder,
                        width: _listening ? 1.5 : 1,
                      ),
                      boxShadow: _listening
                          ? [BoxShadow(color: AppColors.danger.withOpacity(0.3), blurRadius: 10)]
                          : null,
                    ),
                    child: Icon(
                      _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      color: _listening ? AppColors.danger : AppColors.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Clear all
                if (_selected.isNotEmpty)
                  GestureDetector(
                    onTap: () { HapticFeedback.lightImpact(); setState(() => _selected.clear()); },
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                      ),
                      child: const Icon(Icons.close_rounded, color: AppColors.danger, size: 18),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ── SEARCH BAR with live ECG ──────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.bgCardBorder),
        ),
        child: Row(children: [
          const SizedBox(width: 14),
          const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filterSymptoms,
              style: const TextStyle(color: AppColors.textWhite, fontSize: 13, fontWeight: FontWeight.w500),
              decoration: const InputDecoration(
                hintText: 'Search symptoms...',
                hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          // Live ECG animation
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: AnimatedBuilder(
              animation: _scanCtrl,
              builder: (_, __) => CustomPaint(
                size: const Size(36, 22),
                painter: _EcgPainter(t: _scanCtrl.value, color: AppColors.primary),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ── QUICK COMBOS ─────────────────────────────────────────────
  Widget _buildQuickCombos() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        itemCount: _quickCombos.length,
        itemBuilder: (_, i) {
          final combo    = _quickCombos[i];
          final symptoms = List<String>.from(combo['symptoms'] as List);
          final allSel   = symptoms.every((s) => _selected.contains(s));
          final color    = Color(combo['color'] as int);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _applyCombo(combo['symptoms'] as List),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: allSel ? color.withOpacity(0.15) : AppColors.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: allSel ? color : AppColors.bgCardBorder, width: allSel ? 1.5 : 1),
                  boxShadow: allSel ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 8)] : null,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(combo['icon'] as String, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 5),
                  Text(combo['label'] as String,
                      style: TextStyle(
                        color: allSel ? color : AppColors.textSecondary,
                        fontSize: 11, fontWeight: FontWeight.w600,
                      )),
                  if (allSel) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.check_rounded, color: color, size: 12),
                  ],
                ]),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── CATEGORY TABS ────────────────────────────────────────────
  Widget _buildCategoryTabs() {
    return SizedBox(
      height: 42,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        itemCount: _categories.length,
        itemBuilder: (_, i) {
          final cat    = _categories[i];
          final active = _activeCategory == cat;
          final color  = _catColors[cat] ?? AppColors.primary;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => _setCategory(cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                decoration: BoxDecoration(
                  color: active ? color.withOpacity(0.15) : AppColors.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: active ? color : AppColors.bgCardBorder, width: active ? 1.5 : 1),
                  boxShadow: active ? [BoxShadow(color: color.withOpacity(0.15), blurRadius: 8)] : null,
                ),
                child: Text(_catLabels[cat] ?? cat,
                    style: TextStyle(
                      color: active ? color : AppColors.textMuted,
                      fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    )),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── SYMPTOM GRID with stagger ─────────────────────────────────
  Widget _buildSymptomGrid() {
    if (_loadingSymptoms) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 40, height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 2, color: AppColors.primary,
            backgroundColor: AppColors.primary.withOpacity(0.1),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Loading symptoms...', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
      ]));
    }

    if (_filtered.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 60, height: 60,
          decoration: BoxDecoration(color: AppColors.bgCard, shape: BoxShape.circle,
              border: Border.all(color: AppColors.bgCardBorder)),
          child: const Center(child: Text('🔍', style: TextStyle(fontSize: 28))),
        ),
        const SizedBox(height: 12),
        Text('No results for "${_searchCtrl.text}"',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w500)),
      ]));
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 180),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, childAspectRatio: 0.95,
        crossAxisSpacing: 8, mainAxisSpacing: 8,
      ),
      itemCount: _filtered.length,
      itemBuilder: (_, i) {
        final delay    = (i * 0.025).clamp(0.0, 0.7);
        final endVal   = (delay + 0.3).clamp(0.0, 1.0);
        final itemAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: _gridCtrl, curve: Interval(delay, endVal, curve: Curves.easeOut)));
        final slideAnim = Tween<double>(begin: 16.0, end: 0.0).animate(
            CurvedAnimation(parent: _gridCtrl, curve: Interval(delay, endVal, curve: Curves.easeOutCubic)));

        final s        = _filtered[i];
        final name     = s['name'] as String;
        final selected = _selected.contains(name);
        final cat      = s['category'] as String? ?? 'general';
        final color    = _catColors[cat] ?? AppColors.catColor(cat);

        return AnimatedBuilder(
          animation: _gridCtrl,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, slideAnim.value),
            child: Opacity(
              opacity: itemAnim.value,
              child: _SymptomTile(
                name: name, icon: s['icon'] as String? ?? '💊',
                color: color, selected: selected,
                onTap: () => _toggleSymptom(name),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── ANALYZE BUTTON with glow pulse ───────────────────────────
  Widget _buildAnalyzeButton() {
    final hasSelected = _selected.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard.withOpacity(0.97),
        border: Border(top: BorderSide(color: AppColors.primary.withOpacity(0.1))),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: GestureDetector(
            onTap: _analyzing ? null : _analyze,
            child: AnimatedBuilder(
              animation: _analyzeCtrl,
              builder: (_, __) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 54,
                decoration: BoxDecoration(
                  gradient: hasSelected
                      ? const LinearGradient(colors: [AppColors.primary, Color(0xFF00A882)])
                      : null,
                  color: hasSelected ? null : AppColors.bgCardLight,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: hasSelected
                      ? [BoxShadow(
                      color: AppColors.primary.withOpacity(0.35 * _analyzePulse.value),
                      blurRadius: 24 * _analyzePulse.value, spreadRadius: 1)]
                      : null,
                ),
                child: Center(
                  child: _analyzing
                      ? const Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF020810))),
                    SizedBox(width: 10),
                    Text('Analyzing with AI...',
                        style: TextStyle(color: Color(0xFF020810), fontWeight: FontWeight.w800, fontSize: 15)),
                  ])
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                      hasSelected ? Icons.biotech_rounded : Icons.touch_app_rounded,
                      color: hasSelected ? const Color(0xFF020810) : AppColors.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasSelected
                          ? 'Analyze ${_selected.length} Symptom${_selected.length > 1 ? "s" : ""}'
                          : 'Select symptoms to analyze',
                      style: TextStyle(
                        color: hasSelected ? const Color(0xFF020810) : AppColors.textMuted,
                        fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: -0.2,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SYMPTOM TILE — press scale + color glow + check badge
// ═══════════════════════════════════════════════════════════════
class _SymptomTile extends StatefulWidget {
  final String name, icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _SymptomTile({required this.name, required this.icon,
    required this.color, required this.selected, required this.onTap});

  @override
  State<_SymptomTile> createState() => _SymptomTileState();
}

class _SymptomTileState extends State<_SymptomTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp:   (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: ()  => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.91 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: widget.selected ? widget.color.withOpacity(0.13) : AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.selected ? widget.color.withOpacity(0.7) : AppColors.bgCardBorder,
              width: widget.selected ? 1.5 : 1,
            ),
            boxShadow: widget.selected
                ? [BoxShadow(color: widget.color.withOpacity(0.22), blurRadius: 12, spreadRadius: 1)]
                : null,
          ),
          child: Stack(children: [
            // Check badge
            if (widget.selected)
              Positioned(
                top: 6, right: 6,
                child: Container(
                  width: 16, height: 16,
                  decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 10),
                ),
              ),
            // Content
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: widget.selected ? 38 : 34,
                    height: widget.selected ? 38 : 34,
                    decoration: BoxDecoration(
                      color: widget.selected ? widget.color.withOpacity(0.18) : AppColors.bgCardLight,
                      shape: BoxShape.circle,
                      border: widget.selected ? Border.all(color: widget.color.withOpacity(0.4)) : null,
                    ),
                    child: Center(
                      child: Text(widget.icon,
                          style: TextStyle(fontSize: widget.selected ? 18 : 16)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(widget.name,
                      textAlign: TextAlign.center, maxLines: 2,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
                        color: widget.selected ? widget.color : AppColors.textSecondary,
                        height: 1.2,
                      )),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING SELECTED BAR
// ═══════════════════════════════════════════════════════════════
class _SelectedBar extends StatelessWidget {
  final Set<String> selected;
  final VoidCallback onClear;
  const _SelectedBar({required this.selected, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF071A14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 20, spreadRadius: 2),
          const BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.15), shape: BoxShape.circle),
          child: Center(child: Text('${selected.length}',
              style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w900))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            selected.take(3).join(', ') + (selected.length > 3 ? ' +${selected.length - 3} more' : ''),
            style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        GestureDetector(
          onTap: onClear,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.danger.withOpacity(0.3)),
            ),
            child: const Text('Clear', style: TextStyle(color: AppColors.danger, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  LIVE ECG PAINTER — animates in search bar
// ═══════════════════════════════════════════════════════════════
class _EcgPainter extends CustomPainter {
  final double t;
  final Color color;
  const _EcgPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final w   = size.width;
    final h   = size.height;
    final mid = h * 0.5;
    final off = t * w;

    path.moveTo(-off % w, mid);
    for (double x = -(off % w); x < w + 20; x += w * 0.6) {
      path.lineTo(x + w * 0.06, mid);
      path.lineTo(x + w * 0.11, mid - h * 0.38);
      path.lineTo(x + w * 0.16, mid + h * 0.42);
      path.lineTo(x + w * 0.22, mid - h * 0.68);
      path.lineTo(x + w * 0.27, mid + h * 0.55);
      path.lineTo(x + w * 0.33, mid);
      path.lineTo(x + w * 0.60, mid);
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EcgPainter o) => o.t != t;
}