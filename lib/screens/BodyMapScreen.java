import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utils/theme.dart';

// Interactive Body Map — tap body part to get symptoms
class BodyMapScreen extends StatefulWidget {
  final List<String> alreadySelected;
  const BodyMapScreen({super.key, required this.alreadySelected});

  @override
  State<BodyMapScreen> createState() => _BodyMapScreenState();
}

class _BodyMapScreenState extends State<BodyMapScreen> {
  String? _selectedPart;
  late Set<String> _selected;

  // Body part → symptoms map
  static const _bodySymptoms = <String, List<String>>{
    'Head': ['Headache', 'Dizziness', 'Migraine', 'Confusion', 'Memory Loss'],
    'Eyes': ['Eye Pain', 'Blurred Vision', 'Red Eyes', 'Watery Eyes', 'Eye Discharge'],
    'Nose': ['Runny Nose', 'Nasal Congestion', 'Sneezing', 'Loss of Smell', 'Nosebleed'],
    'Throat': ['Sore Throat', 'Difficulty Swallowing', 'Hoarseness', 'Throat Pain'],
    'Ears': ['Ear Pain', 'Hearing Loss', 'Ringing in Ears', 'Ear Discharge', 'Vertigo'],
    'Chest': ['Chest Pain', 'Shortness of Breath', 'Cough', 'Palpitations', 'Wheezing', 'Coughing Blood'],
    'Abdomen': ['Nausea', 'Vomiting', 'Abdominal Pain', 'Diarrhea', 'Constipation', 'Bloating', 'Indigestion'],
    'Back': ['Back Pain', 'Lower Back Pain', 'Stiffness', 'Muscle Spasm'],
    'Arms': ['Arm Pain', 'Weakness', 'Numbness', 'Joint Pain', 'Swelling'],
    'Legs': ['Leg Pain', 'Swollen Legs', 'Leg Cramps', 'Weakness', 'Numbness in Legs'],
    'Skin': ['Rash', 'Itching', 'Skin Lesions', 'Hives', 'Jaundice', 'Pale Skin'],
    'General': ['Fever', 'Fatigue', 'Weight Loss', 'Night Sweats', 'Loss of Appetite', 'Chills', 'Body Aches'],
  };

  static const _bodyEmojis = <String, String>{
    'Head': '🧠', 'Eyes': '👁️', 'Nose': '👃', 'Throat': '🗣️',
    'Ears': '👂', 'Chest': '🫁', 'Abdomen': '🫃', 'Back': '🦴',
    'Arms': '💪', 'Legs': '🦵', 'Skin': '🖐️', 'General': '🌡️',
  };

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.alreadySelected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textWhite),
          onPressed: () => Navigator.pop(context, _selected.toList()),
        ),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Body Map', style: TextStyle(color: AppColors.textWhite, fontSize: 16, fontWeight: FontWeight.w800)),
          Text('${_selected.length} selected', style: const TextStyle(color: AppColors.primary, fontSize: 11)),
        ]),
        actions: [
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, _selected.toList()),
              child: const Text('Done', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
        ],
      ),
      body: Column(children: [
        // Body parts grid
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const Text(
                'Tap a body part to see related symptoms',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 16),

              // Body diagram as grid
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.1,
                children: _bodySymptoms.keys.map((part) {
                  final isActive = _selectedPart == part;
                  final selectedCount = _bodySymptoms[part]!
                      .where((s) => _selected.contains(s)).length;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedPart = isActive ? null : part);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primaryGlow : AppColors.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isActive ? AppColors.primary
                              : selectedCount > 0 ? AppColors.primary.withOpacity(0.4)
                              : AppColors.bgCardBorder,
                          width: isActive ? 2 : 1,
                        ),
                        boxShadow: isActive ? [BoxShadow(color: AppColors.primaryGlow, blurRadius: 12)] : null,
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_bodyEmojis[part]!, style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 4),
                        Text(part, style: TextStyle(
                          color: isActive ? AppColors.primary : AppColors.textPrimary,
                          fontSize: 12, fontWeight: FontWeight.w700,
                        )),
                        if (selectedCount > 0) ...[
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('$selectedCount ✓',
                                style: const TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ]),
                    ),
                  );
                }).toList(),
              ),

              // Symptoms panel
              if (_selectedPart != null) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    boxShadow: [BoxShadow(color: AppColors.primaryGlow.withOpacity(0.15), blurRadius: 16)],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(_bodyEmojis[_selectedPart!]!, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text('$_selectedPart Symptoms',
                          style: const TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => _selectedPart = null),
                        child: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 18),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _bodySymptoms[_selectedPart!]!.map((symptom) {
                        final active = _selected.contains(symptom);
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (active) _selected.remove(symptom);
                              else _selected.add(symptom);
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? AppColors.primary : AppColors.bgCardLight,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: active ? AppColors.primary : AppColors.bgCardBorder,
                              ),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              if (active) ...[
                                const Icon(Icons.check_rounded, size: 14, color: AppColors.bg),
                                const SizedBox(width: 4),
                              ],
                              Text(symptom, style: TextStyle(
                                color: active ? AppColors.bg : AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              )),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
                  ]),
                ),
              ],

              const SizedBox(height: 100),
            ]),
          ),
        ),

        // Bottom bar
        if (_selected.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: AppColors.bgCard,
              border: Border(top: BorderSide(color: AppColors.bgCardBorder)),
            ),
            child: SafeArea(
              top: false,
              child: GestureDetector(
                onTap: () => Navigator.pop(context, _selected.toList()),
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF00B894)]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 15)],
                  ),
                  child: Center(child: Text(
                    'Add ${_selected.length} symptom${_selected.length != 1 ? "s" : ""} →',
                    style: const TextStyle(color: AppColors.bg, fontSize: 15, fontWeight: FontWeight.w800),
                  )),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}