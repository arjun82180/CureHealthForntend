import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../result/result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final Set<String> _selectedIds = {};
  bool _selectMode = false;

  // ── Delete single record ──────────────────────────────────
  Future<void> _deleteOne(BuildContext ctx, String docId) async {
    final confirm = await _confirmDialog(
      ctx,
      title: 'Delete Record?',
      message: 'This health check will be permanently deleted.',
      confirmText: 'Delete',
    );
    if (confirm != true) return;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('history')
          .doc(docId)
          .delete();
      HapticFeedback.mediumImpact();
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('Record deleted', AppColors.success));
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('Delete failed: $e', AppColors.danger));
      }
    }
  }

  // ── Delete selected records ───────────────────────────────
  Future<void> _deleteSelected(BuildContext ctx) async {
    if (_selectedIds.isEmpty) return;
    final confirm = await _confirmDialog(
      ctx,
      title: 'Delete ${_selectedIds.length} Record${_selectedIds.length > 1 ? "s" : ""}?',
      message: 'Selected health checks will be permanently deleted.',
      confirmText: 'Delete All',
    );
    if (confirm != true) return;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final batch = FirebaseFirestore.instance.batch();
      for (final id in _selectedIds) {
        final ref = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('history')
            .doc(id);
        batch.delete(ref);
      }
      await batch.commit();
      HapticFeedback.heavyImpact();
      setState(() { _selectedIds.clear(); _selectMode = false; });
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('${_selectedIds.length == 0 ? "Records" : "Records"} deleted', AppColors.success));
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('Delete failed: $e', AppColors.danger));
      }
    }
  }

  // ── Delete ALL records ────────────────────────────────────
  Future<void> _deleteAll(BuildContext ctx, List<QueryDocumentSnapshot> docs) async {
    final confirm = await _confirmDialog(
      ctx,
      title: 'Delete All History?',
      message: 'All ${docs.length} health checks will be permanently deleted. This cannot be undone.',
      confirmText: 'Delete All',
      isDangerous: true,
    );
    if (confirm != true) return;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      HapticFeedback.heavyImpact();
      setState(() { _selectedIds.clear(); _selectMode = false; });
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('All history deleted', AppColors.success));
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(_snackBar('Delete failed: $e', AppColors.danger));
      }
    }
  }

  Future<bool?> _confirmDialog(BuildContext ctx, {
    required String title,
    required String message,
    required String confirmText,
    bool isDangerous = false,
  }) => showDialog<bool>(
    context: ctx,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.bgCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(children: [
        Icon(isDangerous ? Icons.warning_rounded : Icons.delete_rounded,
            color: AppColors.danger, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(title,
            style: const TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800, fontSize: 16))),
      ]),
      content: Text(message,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(ctx, true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.danger.withOpacity(0.4)),
            ),
            child: Text(confirmText,
                style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );

  SnackBar _snackBar(String msg, Color color) => SnackBar(
    content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
    backgroundColor: color,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    duration: const Duration(seconds: 2),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: _selectMode
            ? Text('${_selectedIds.length} Selected',
            style: const TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800, fontSize: 18))
            : const Text('Health History',
            style: TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          if (_selectMode) ...[
            // Delete selected button
            if (_selectedIds.isNotEmpty)
              TextButton.icon(
                onPressed: () => _deleteSelected(context),
                icon: const Icon(Icons.delete_rounded, color: AppColors.danger, size: 18),
                label: const Text('Delete', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
              ),
            // Cancel select mode
            IconButton(
              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
              onPressed: () => setState(() { _selectMode = false; _selectedIds.clear(); }),
            ),
          ] else ...[
            // Select mode button
            IconButton(
              icon: const Icon(Icons.checklist_rounded, color: AppColors.textSecondary),
              tooltip: 'Select to delete',
              onPressed: () => setState(() => _selectMode = true),
            ),
          ],
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: AuthService.getHistory(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (snap.hasError) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 48),
              const SizedBox(height: 12),
              const Text('Error loading history',
                  style: TextStyle(color: AppColors.textWhite, fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${snap.error}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]));
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(color: AppColors.primaryGlow, shape: BoxShape.circle),
                child: const Center(child: Text('🩺', style: TextStyle(fontSize: 40))),
              ),
              const SizedBox(height: 20),
              const Text('No checks yet',
                  style: TextStyle(color: AppColors.textWhite, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Start by checking your symptoms',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ]));
          }

          return Column(children: [
            // ── Select all / Delete all bar ──────────────
            if (_selectMode)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.bgCardLight,
                  border: const Border(bottom: BorderSide(color: AppColors.bgCardBorder)),
                ),
                child: Row(children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_selectedIds.length == docs.length) {
                          _selectedIds.clear();
                        } else {
                          _selectedIds.addAll(docs.map((d) => d.id));
                        }
                      });
                    },
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 20, height: 20,
                        decoration: BoxDecoration(
                          color: _selectedIds.length == docs.length
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: _selectedIds.length == docs.length
                                ? AppColors.primary
                                : AppColors.textMuted,
                            width: 1.5,
                          ),
                        ),
                        child: _selectedIds.length == docs.length
                            ? const Icon(Icons.check_rounded, size: 13, color: AppColors.bg)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _selectedIds.length == docs.length ? 'Deselect All' : 'Select All',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                  const Spacer(),
                  // Delete all button
                  GestureDetector(
                    onTap: () => _deleteAll(context, docs),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.delete_sweep_rounded, color: AppColors.danger, size: 14),
                        SizedBox(width: 4),
                        Text('Delete All', style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ]),
              ),

            // ── Records count ────────────────────────────
            if (!_selectMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(children: [
                  Text('${docs.length} record${docs.length > 1 ? "s" : ""}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _deleteAll(context, docs),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.danger.withOpacity(0.2)),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.delete_sweep_rounded, color: AppColors.danger, size: 12),
                        SizedBox(width: 4),
                        Text('Clear All', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ]),
              ),

            // ── List ─────────────────────────────────────
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  final data = doc.data() as Map<String, dynamic>;
                  final isSelected = _selectedIds.contains(doc.id);

                  return _HistoryCard(
                    data: data,
                    docId: doc.id,
                    isSelectMode: _selectMode,
                    isSelected: isSelected,
                    onSelect: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        isSelected ? _selectedIds.remove(doc.id) : _selectedIds.add(doc.id);
                      });
                    },
                    onDelete: () => _deleteOne(context, doc.id),
                  );
                },
              ),
            ),
          ]);
        },
      ),
    );
  }
}

// ── History Card ──────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final bool isSelectMode;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  const _HistoryCard({
    required this.data,
    required this.docId,
    required this.isSelectMode,
    required this.isSelected,
    required this.onSelect,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final symptoms = List<String>.from(data['symptoms'] ?? []);
    final predictions = List<Map<String, dynamic>>.from(
      (data['predictions'] as List? ?? []).map((p) => Map<String, dynamic>.from(p)),
    );
    final severity = data['overall_severity'] ?? 'low';
    final ts = data['timestamp'];
    final date = ts is Timestamp
        ? DateFormat('dd MMM yyyy, hh:mm a').format(ts.toDate())
        : 'N/A';
    final topDisease = predictions.isNotEmpty
        ? (predictions.first['disease'] ?? 'Unknown').toString()
        : 'Unknown';
    final topProb = predictions.isNotEmpty
        ? (predictions.first['probability'] ?? 0).toString()
        : '0';
    final color = AppColors.severityColor(severity);
    final isEmergency = data['is_emergency'] == true;

    return Dismissible(
      key: Key(docId),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        HapticFeedback.mediumImpact();
        onDelete();
        return false; // let onDelete handle deletion with confirmation
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.danger.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.delete_rounded, color: AppColors.danger, size: 26),
          const SizedBox(height: 4),
          const Text('Delete', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      ),
      child: GestureDetector(
        onTap: isSelectMode
            ? onSelect
            : () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ResultScreen(symptoms: symptoms, result: data))),
        onLongPress: () {
          if (!isSelectMode) {
            HapticFeedback.mediumImpact();
            onSelect();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withOpacity(0.1) : AppColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppColors.primary : color.withOpacity(0.25),
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: [BoxShadow(
              color: (isSelected ? AppColors.primary : color).withOpacity(0.08),
              blurRadius: 10, offset: const Offset(0, 3),
            )],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Checkbox in select mode
              if (isSelectMode)
                Padding(
                  padding: const EdgeInsets.only(right: 12, top: 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.textMuted,
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check_rounded, size: 14, color: AppColors.bg)
                        : null,
                  ),
                ),

              // Content
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  // Top row
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: color.withOpacity(0.3)),
                      ),
                      child: Text(severity.toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
                    ),
                    if (isEmergency) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('🚨 URGENT',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.danger)),
                      ),
                    ],
                    const Spacer(),
                    Text(date, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ]),
                  const SizedBox(height: 10),

                  // Disease + probability
                  Text(topDisease,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textWhite)),
                  const SizedBox(height: 3),
                  Text('$topProb% probability',
                      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),

                  // Symptom chips
                  Wrap(
                    spacing: 6, runSpacing: 4,
                    children: symptoms.take(4).map((s) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.bgCardLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: Text(s, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500)),
                    )).toList(),
                  ),
                  if (symptoms.length > 4)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('+${symptoms.length - 4} more',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ),
                  const SizedBox(height: 10),

                  // Bottom row
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    // Delete button
                    if (!isSelectMode)
                      GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.danger.withOpacity(0.2)),
                          ),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 13),
                            SizedBox(width: 4),
                            Text('Delete', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ),
                    if (!isSelectMode) ...[
                      const Spacer(),
                      const Text('View Details',
                          style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 3),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 11, color: AppColors.primary),
                    ],
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}