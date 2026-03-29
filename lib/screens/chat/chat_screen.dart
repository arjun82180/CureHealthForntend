import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../utils/theme.dart';

class ChatScreen extends StatefulWidget {
  final List<String>? contextSymptoms;
  final String? topDisease;
  const ChatScreen({super.key, this.contextSymptoms, this.topDisease});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs    = [];
  final List<Map<String, String>> _history = [];
  bool _loading = false;


  String apiKey = dotenv.env['GROQ_API_KEY'] ?? '';
  static const _groqUrl   = "https://api.groq.com/openai/v1/chat/completions";
  static const _groqModel = "llama-3.3-70b-versatile";

  // ── Voice ──────────────────────────────────────────────────
  final SpeechToText _speech = SpeechToText();
  bool _speechReady  = false;
  bool _isListening  = false;
  String _voiceWords = '';

  // ── Quick questions ────────────────────────────────────────
  static const _quickQ = [
    "What to do for fever?",
    "How to stay hydrated?",
    "When to see a doctor?",
    "Boost immunity tips",
    "Home remedies for cold",
    "Manage stress tips",
  ];

  // ── System prompt ──────────────────────────────────────────
  String get _systemPrompt => '''You are CureHealth AI — an expert medical health assistant.
- Give accurate, empathetic, evidence-based health information
- Always recommend consulting a qualified doctor for diagnosis/treatment
- For emergencies (chest pain, difficulty breathing, stroke) IMMEDIATELY advise calling 112 (India) or 911 (US)
- Keep answers concise with bullet points and emojis
- Never give definitive diagnoses — say "may indicate" or "could suggest"
- Respond in the same language user writes in (Hindi or English)

Format:
🔍 Key information
💊 Medication notes (general only — always say "consult your doctor")
✅ Actionable steps
⚠️ Warning signs${widget.contextSymptoms != null ? "\n\nPatient symptoms: ${widget.contextSymptoms!.join(', ')}" : ""}${widget.topDisease != null ? "\nAI top prediction: ${widget.topDisease}" : ""}''';

  // ───────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _initSpeech();
    final greeting = widget.contextSymptoms != null
        ? "Hello! I can see your symptoms: **${widget.contextSymptoms!.join(', ')}**"
        "${widget.topDisease != null ? '\nTop prediction: **${widget.topDisease}**' : ''}"
        "\n\nAsk me anything about your symptoms or health!"
        : "Hello! I am **CureHealth AI** 🩺\n\nAsk me anything about symptoms, medicines, nutrition, or wellness!";
    _msgs.add(_Msg(text: greeting, isUser: false));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _speech.stop();
    super.dispose();
  }

  // ── Init speech ────────────────────────────────────────────
  Future<void> _initSpeech() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) {
      final ready = await _speech.initialize(
        onError:  (_) { if (mounted) setState(() => _isListening = false); },
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _isListening = false);
            if (_voiceWords.isNotEmpty) {
              _send(_voiceWords);
              _voiceWords = '';
            }
          }
        },
      );
      if (mounted) setState(() => _speechReady = ready);
    }
  }

  // ── Toggle voice ───────────────────────────────────────────
  Future<void> _toggleVoice() async {
    HapticFeedback.mediumImpact();

    // Stop if already listening
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      if (_voiceWords.isNotEmpty) {
        _send(_voiceWords);
        _voiceWords = '';
      }
      return;
    }

    // Request permission if not granted
    PermissionStatus status = await Permission.microphone.status;
    if (!status.isGranted) {
      status = await Permission.microphone.request();
    }

    if (status.isPermanentlyDenied) {
      if (mounted) _showSnack('Enable microphone in App Settings', action: 'Open', onAction: openAppSettings);
      return;
    }
    if (!status.isGranted) {
      if (mounted) _showSnack('Microphone permission required for voice input');
      return;
    }

    // Init if not ready
    if (!_speechReady) {
      final ready = await _speech.initialize(
        onError:  (_) { if (mounted) setState(() => _isListening = false); },
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            if (mounted) setState(() => _isListening = false);
            if (_voiceWords.isNotEmpty) { _send(_voiceWords); _voiceWords = ''; }
          }
        },
      );
      if (!ready) {
        if (mounted) _showSnack('Voice input not available on this device');
        return;
      }
      if (mounted) setState(() => _speechReady = true);
    }

    // Start listening
    setState(() { _isListening = true; _voiceWords = ''; });
    _ctrl.clear();

    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          setState(() {
            _voiceWords = result.recognizedWords;
            _ctrl.text = _voiceWords;
            _ctrl.selection = TextSelection.fromPosition(
              TextPosition(offset: _ctrl.text.length),
            );
          });
        }
      },
      listenFor:      const Duration(seconds: 30),
      pauseFor:       const Duration(seconds: 3),
      partialResults: true,
      localeId:       'en_IN',
      cancelOnError:  true,
    );
  }

  void _showSnack(String msg, {String? action, VoidCallback? onAction}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: AppColors.warning,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      action: action != null
          ? SnackBarAction(label: action, textColor: AppColors.bg, onPressed: onAction ?? () {})
          : null,
    ));
  }

  // ── Send message ───────────────────────────────────────────
  Future<void> _send([String? text]) async {
    final msg = (text ?? _ctrl.text).trim();
    if (msg.isEmpty || _loading) return;
    _ctrl.clear();

    setState(() {
      _msgs.add(_Msg(text: msg, isUser: true));
      _msgs.add(_Msg(text: '', isUser: false, isLoading: true));
      _loading = true;
    });
    _scrollDown();

    try {
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': _systemPrompt},
        ..._history.take(10),
        {'role': 'user', 'content': msg},
      ];

      var _groqKey;
      final res = await http.post(
        Uri.parse(_groqUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_groqKey',
        },
        body: jsonEncode({
          'model':       _groqModel,
          'messages':    messages,
          'max_tokens':  800,
          'temperature': 0.7,
        }),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(res.body);
      String reply;

      if (res.statusCode == 200) {
        reply = data['choices']?[0]?['message']?['content'] ?? 'No response received.';
      } else if (res.statusCode == 401) {
        reply = '❌ Invalid API Key!\n\nUpdate your Groq key in chat_screen.dart\n\nGet free key: console.groq.com';
      } else {
        reply = '⚠️ Error: ${data['error']?['message'] ?? 'API error ${res.statusCode}'}';
      }

      _history.add({'role': 'user',      'content': msg});
      _history.add({'role': 'assistant', 'content': reply});

      if (mounted) {
        setState(() {
          _msgs.removeLast();
          _msgs.add(_Msg(text: reply, isUser: false));
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _msgs.removeLast();
          _msgs.add(_Msg(text: '⚠️ Connection error!\n\nCheck your internet and try again.', isUser: false, isError: true));
          _loading = false;
        });
      }
    }
    _scrollDown();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  });

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textWhite),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
              shape: BoxShape.circle,
            ),
            child: const Center(child: Text('🩺', style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Health Chat',
                style: TextStyle(color: AppColors.textWhite, fontSize: 16, fontWeight: FontWeight.w800)),
            Text('Powered by CureHealth AI',
                style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w500)),
          ]),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
            onPressed: () => setState(() {
              _msgs.clear(); _history.clear();
              _msgs.add(_Msg(text: 'Chat cleared! How can I help? 😊', isUser: false));
            }),
          ),
        ],
      ),
      body: Column(children: [

        // Context banner
        if (widget.contextSymptoms != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryGlow,
              border: Border(bottom: BorderSide(color: AppColors.primary.withOpacity(0.2))),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 14),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Context: ${widget.contextSymptoms!.take(4).join(', ')}${widget.contextSymptoms!.length > 4 ? '...' : ''}',
                  style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),

        // Messages
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: _msgs.length,
            itemBuilder: (_, i) => _BubbleWidget(msg: _msgs[i]),
          ),
        ),

        // Quick questions — always visible
        Container(
          height: 46,
          padding: const EdgeInsets.only(bottom: 4),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _quickQ.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                label: Text(_quickQ[i]),
                onPressed: () => _send(_quickQ[i]),
                backgroundColor: AppColors.bgCardLight,
                side: const BorderSide(color: AppColors.bgCardBorder),
                labelStyle: const TextStyle(
                    color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
          ),
        ),

        // Input area
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: const BoxDecoration(
            color: AppColors.bgCard,
            border: Border(top: BorderSide(color: AppColors.bgCardBorder)),
          ),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [

              // Listening indicator
              if (_isListening)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _PulsingDot(),
                    const SizedBox(width: 8),
                    const Text('Listening... tap mic to stop',
                        style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),

              Row(children: [
                // Mic button
                GestureDetector(
                  onTap: _toggleVoice,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: _isListening ? AppColors.danger.withOpacity(0.15) : AppColors.bgCardLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isListening ? AppColors.danger : AppColors.bgCardBorder,
                        width: _isListening ? 1.5 : 1,
                      ),
                      boxShadow: _isListening
                          ? [BoxShadow(color: AppColors.danger.withOpacity(0.25), blurRadius: 10)]
                          : null,
                    ),
                    child: Icon(
                      _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      color: _isListening ? AppColors.danger : AppColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Text field
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    onSubmitted: _send,
                    maxLines: 3,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    style: const TextStyle(color: AppColors.textWhite, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _isListening ? 'Listening...' : 'Ask a health question...',
                      hintStyle: TextStyle(
                        color: _isListening
                            ? AppColors.danger.withOpacity(0.5)
                            : AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.bgCardLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Send button
                GestureDetector(
                  onTap: _loading ? null : () => _send(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      gradient: _loading ? null : const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark]),
                      color: _loading ? AppColors.bgCardLight : null,
                      shape: BoxShape.circle,
                      boxShadow: _loading
                          ? null
                          : [BoxShadow(color: AppColors.primaryGlow, blurRadius: 10)],
                    ),
                    child: Center(
                      child: _loading
                          ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                          : const Icon(Icons.send_rounded, color: AppColors.bg, size: 18),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ── Message model ─────────────────────────────────────────────
class _Msg {
  final String text;
  final bool isUser, isLoading, isError;
  const _Msg({required this.text, required this.isUser, this.isLoading = false, this.isError = false});
}

// ── Chat bubble ───────────────────────────────────────────────
class _BubbleWidget extends StatelessWidget {
  final _Msg msg;
  const _BubbleWidget({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 30, height: 30,
              margin: const EdgeInsets.only(right: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                shape: BoxShape.circle,
              ),
              child: const Center(child: Text('🩺', style: TextStyle(fontSize: 14))),
            ),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: msg.isUser
                    ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
                    : null,
                color: msg.isUser
                    ? null
                    : msg.isError
                    ? AppColors.danger.withOpacity(0.1)
                    : AppColors.bgCard,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(18),
                  topRight:    const Radius.circular(18),
                  bottomLeft:  Radius.circular(msg.isUser ? 18 : 4),
                  bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                ),
                border: msg.isUser ? null : Border.all(
                  color: msg.isError
                      ? AppColors.danger.withOpacity(0.3)
                      : AppColors.bgCardBorder,
                ),
              ),
              child: msg.isLoading ? _LoadingDots() : _FormattedText(text: msg.text, isUser: msg.isUser),
            ),
          ),
          if (msg.isUser) ...[
            Container(
              width: 30, height: 30,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Center(child: Icon(Icons.person_rounded, size: 16, color: AppColors.primary)),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Loading dots ──────────────────────────────────────────────
class _LoadingDots extends StatefulWidget {
  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots> with TickerProviderStateMixin {
  late final List<AnimationController> _ctrls;
  late final List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(3, (i) =>
    AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true, period: Duration(milliseconds: 700 + i * 150)),
    );
    _anims = _ctrls.map((c) => Tween<double>(begin: 0.3, end: 1.0).animate(c)).toList();
  }

  @override
  void dispose() { for (final c in _ctrls) c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(3, (i) => AnimatedBuilder(
      animation: _anims[i],
      builder: (_, __) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        width: 7, height: 7,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(_anims[i].value),
          shape: BoxShape.circle,
        ),
      ),
    )),
  );
}

// ── Pulsing dot (voice indicator) ─────────────────────────────
class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Container(
      width: 8, height: 8,
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(_anim.value),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: AppColors.danger.withOpacity(0.4), blurRadius: 6)],
      ),
    ),
  );
}

// ── Formatted text ────────────────────────────────────────────
class _FormattedText extends StatelessWidget {
  final String text;
  final bool isUser;
  const _FormattedText({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    final baseColor = isUser ? AppColors.bg : AppColors.textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: text.split('\n').map((line) {
        if (line.startsWith('**') && line.endsWith('**')) {
          return Text(line.replaceAll('**', ''),
              style: TextStyle(
                  color: isUser ? AppColors.bg : AppColors.textWhite,
                  fontWeight: FontWeight.w800, fontSize: 13, height: 1.5));
        }
        if (line.startsWith('- ') || line.startsWith('• ')) {
          return Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('• ', style: TextStyle(color: isUser ? AppColors.bg : AppColors.primary, fontWeight: FontWeight.w700)),
              Expanded(child: Text(line.substring(2),
                  style: TextStyle(color: baseColor, fontSize: 13, height: 1.5))),
            ]),
          );
        }
        if (line.trim().isEmpty) return const SizedBox(height: 4);
        if (line.contains('**')) {
          return Text(line.replaceAll('**', ''),
              style: TextStyle(color: baseColor, fontSize: 13, height: 1.5, fontWeight: FontWeight.w600));
        }
        return Text(line, style: TextStyle(color: baseColor, fontSize: 13, height: 1.5));
      }).toList(),
    );
  }
}