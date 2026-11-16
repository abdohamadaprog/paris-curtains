part of 'clients_list_page.dart';

extension _ClientDialog on _ClientsListPageState {
  Future<void> _addClient() => _clientDialog();

  Future<void> _editClient(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
      _clientDialog(doc: doc);

  Widget _dateTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _isDark(context)
              ? const Color(0xFF1E293B).withValues(alpha: 0.7)
              : AppColors.bgCreamy,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold.withValues(alpha: 0.14)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _gold, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: _mutedText(context), fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      color: _primaryText(context),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing else Icon(Icons.chevron_left_rounded, color: _mutedText(context)),
          ],
        ),
      ),
    );
  }

  /// نافذة موحّدة لإضافة عميل جديد أو تعديل بياناته (بما فيها العملاء القدام).
  Future<void> _clientDialog({
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  }) async {
    final isEdit = doc != null;
    final data = doc?.data() ?? <String, dynamic>{};
    final nameController = TextEditingController(
      text: (data['name'] ?? '').toString(),
    );
    final phoneController = TextEditingController(
      text: (data['phone'] ?? '').toString(),
    );
    final addressController = TextEditingController(
      text: (data['address'] ?? '').toString(),
    );
    final notesController = TextEditingController(
      text: (data['notes'] ?? '').toString(),
    );
    DateTime? installationDate = _dateFrom(data['installation_date']);
    DateTime? registrationDate = _dateFrom(data['created_at']);
    final oldStage = _stageOf(data);
    var stage = oldStage;
    final formKey = GlobalKey<FormState>();
    final fmt = DateFormat('yyyy-MM-dd');

    Future<DateTime?> pick(BuildContext ctx, DateTime? initial) =>
        showDatePicker(
          context: ctx,
          initialDate: initial ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2100),
        );

    final save = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          child: Container(
            decoration: BoxDecoration(
              color: _dialogColor(context),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
                BoxShadow(
                  color: _gold.withValues(alpha: 0.10),
                  blurRadius: 20,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          _gold.withValues(alpha: 0.22),
                          _gold.withValues(alpha: 0.06),
                        ],
                      ),
                      border: Border(
                        bottom: BorderSide(color: _gold.withValues(alpha: 0.18)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE8C977), _gold],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            isEdit ? Icons.edit_rounded : Icons.person_add_alt_1_rounded,
                            color: Colors.black,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEdit ? 'تعديل بيانات العميل' : 'عميل جديد',
                                style: TextStyle(
                                  color: _primaryText(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                isEdit ? 'حدّث البيانات واحفظها فورًا' : 'سجّل بيانات العميل وابدأ الشغل',
                                style: TextStyle(color: _mutedText(context), fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          icon: Icon(Icons.close_rounded, color: _mutedText(context)),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Form(
                        key: formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextFormField(
                              controller: nameController,
                              autofocus: !isEdit,
                              textInputAction: TextInputAction.next,
                              style: TextStyle(color: _primaryText(context), fontWeight: FontWeight.w600),
                              decoration: _inputDecoration('اسم العميل').copyWith(
                                prefixIcon: Icon(Icons.person_rounded, color: _gold.withValues(alpha: 0.9)),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'اكتب اسم العميل'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              style: TextStyle(color: _primaryText(context)),
                              decoration: _inputDecoration('رقم الهاتف').copyWith(
                                prefixIcon: Icon(Icons.phone_rounded, color: _gold.withValues(alpha: 0.9)),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: addressController,
                              textInputAction: TextInputAction.next,
                              style: TextStyle(color: _primaryText(context)),
                              decoration: _inputDecoration('العنوان').copyWith(
                                prefixIcon: Icon(Icons.place_rounded, color: _gold.withValues(alpha: 0.9)),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: notesController,
                              style: TextStyle(color: _primaryText(context)),
                              decoration: _inputDecoration('ملاحظات').copyWith(
                                prefixIcon: Icon(Icons.notes_rounded, color: _gold.withValues(alpha: 0.9)),
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 10),
                            _dateTile(
                              context: context,
                              icon: Icons.event_note_outlined,
                              title: 'تاريخ التسجيل',
                              value: registrationDate == null
                                  ? 'النهارده (تلقائي)'
                                  : fmt.format(registrationDate!),
                              onTap: () async {
                                final picked = await pick(context, registrationDate);
                                if (picked != null) {
                                  setDialogState(() => registrationDate = picked);
                                }
                              },
                              trailing: (!isEdit && registrationDate != null)
                                  ? IconButton(
                                      tooltip: 'رجوع للتاريخ التلقائي',
                                      icon: const Icon(Icons.clear, color: _gold, size: 18),
                                      onPressed: () => setDialogState(() => registrationDate = null),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            _dateTile(
                              context: context,
                              icon: Icons.calendar_month_rounded,
                              title: 'تاريخ التركيب',
                              value: installationDate == null
                                  ? 'غير محدد'
                                  : fmt.format(installationDate!),
                              onTap: () async {
                                final picked = await pick(context, installationDate);
                                if (picked != null) {
                                  setDialogState(() => installationDate = picked);
                                }
                              },
                              trailing: installationDate == null
                                  ? null
                                  : IconButton(
                                      tooltip: 'مسح التاريخ',
                                      icon: const Icon(Icons.clear, color: _gold, size: 18),
                                      onPressed: () => setDialogState(() => installationDate = null),
                                    ),
                            ),
                            const SizedBox(height: 14),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                'مرحلة الشغل',
                                style: TextStyle(
                                  color: _mutedText(context),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final s in WorkStage.all)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => setDialogState(() => stage = s),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      curve: Curves.easeOut,
                                      width: 72,
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                                      decoration: BoxDecoration(
                                        color: _stageColors[s]!.withValues(
                                          alpha: stage == s ? 0.22 : 0.06,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: stage == s
                                              ? _stageColors[s]!
                                              : _stageColors[s]!.withValues(alpha: 0.3),
                                          width: stage == s ? 1.6 : 1,
                                        ),
                                        boxShadow: stage == s
                                            ? [
                                                BoxShadow(
                                                  color: _stageColors[s]!.withValues(alpha: 0.35),
                                                  blurRadius: 10,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      alignment: Alignment.center,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          stageMark(s, _stageColors[s]!),
                                          const SizedBox(height: 4),
                                          Text(
                                            WorkStage.shortLabels[s] ?? WorkStage.labels[s] ?? '',
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: stage == s ? _stageColors[s] : _mutedText(context),
                                              fontSize: 9.5,
                                              height: 1.15,
                                              fontWeight: stage == s ? FontWeight.w800 : FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Text(
                                stageMenuLabel(stage),
                                key: ValueKey(stage),
                                style: TextStyle(
                                  color: _stageColors[stage],
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _mutedText(context),
                              side: BorderSide(color: _mutedText(context).withValues(alpha: 0.25)),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text('إلغاء', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _gold,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                Navigator.pop(dialogContext, true);
                              }
                            },
                            icon: Icon(isEdit ? Icons.save_rounded : Icons.check_rounded, size: 20),
                            label: Text(
                              isEdit ? 'حفظ التعديل' : 'حفظ العميل',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();
    final notes = notesController.text.trim();

    // مهم: بنأجّل التخلص من الكونترولرز لحد ما نافذة الحفظ تخلّص حركة
    // الخروج. لو اتشالوا فورًا، الـ TextField لسه بيتعرض في الأنيميشن
    // وبيحاول يقرأ منهم → "used after being disposed" → شاشة حمرا.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      nameController.dispose();
      phoneController.dispose();
      addressController.dispose();
      notesController.dispose();
    });

    if (save != true || !mounted) return;

    // تنبيه لو الرقم مسجّل لعميل تاني
    final owner = phone.isEmpty
        ? null
        : _duplicatePhoneOwner(phone, excludeId: doc?.id);
    if (owner != null) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _dialogColor(ctx),
          title: Text(
            'الرقم متسجّل قبل كده',
            style: TextStyle(color: _primaryText(ctx)),
          ),
          content: Text(
            'الرقم ده مسجّل باسم "$owner". تكمّل الحفظ؟',
            style: TextStyle(color: _primaryText(ctx)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('لا'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('كمّل'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    // تأكيد الإلغاء (بس لو المرحلة اتغيّرت لملغي دلوقتي)
    if (WorkStage.isCancelled(stage) && stage != oldStage) {
      final ok = await confirmCancelWork(context, clientName: name);
      if (!ok || !mounted) return;
    }

    try {
      final fields = <String, dynamic>{
        'name': name,
        'phone': phone,
        'address': address,
        'notes': notes,
        'installation_date': installationDate == null
            ? null
            : Timestamp.fromDate(installationDate!),
      };
      if (!isEdit || stage != oldStage) {
        fields.addAll(WorkStage.updateFields(stage, forCreate: !isEdit));
        if (stage == WorkStage.done && installationDate != null) {
          fields['installation_done_at'] = Timestamp.fromDate(
            installationDate!,
          );
        }
      }
      if (isEdit) {
        if (registrationDate != null) {
          fields['created_at'] = Timestamp.fromDate(registrationDate!);
        }
        final outcome = await SyncStatus.instance.settle(
          doc.reference.update(fields),
        );
        if (mounted) {
          _message(
            outcome == WriteOutcome.queued
                ? 'اتحفظ على الجهاز، وهيترفع لما النت يرجع'
                : 'تم تعديل بيانات العميل',
          );
        }
      } else {
        fields['created_at'] = registrationDate == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(registrationDate!);
        final outcome = await SyncStatus.instance.settle(
          FirebaseFirestore.instance.collection('clients').add(fields),
        );
        if (mounted) {
          _message(
            outcome == WriteOutcome.queued
                ? 'اتضاف على الجهاز، وهيترفع لما النت يرجع'
                : 'تم إضافة العميل بنجاح',
          );
        }
      }
    } catch (e) {
      if (mounted) _message('تعذر حفظ العميل: $e');
    }
  }

  Future<void> _deleteClient(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _dialogColor(context),
        title: Text(
          'حذف العميل؟',
          style: TextStyle(color: _primaryText(context)),
        ),
        content: Text(
          'هل تريد حذف "$name"؟ مش هيتمسح نهائيًا: هينتقل بمقاساته وفاتورته '
          'للأرشيف (لوحة الإدارة ← النسخ الاحتياطي والأرشيف) وتقدر ترجّعه.',
          style: TextStyle(color: _mutedText(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'نقل للأرشيف',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      // مفيش حذف نهائي: بننسخ العميل ومقاساته لـ clients_archive الأول،
      // وبعدين نشيله من القائمة، كله في عملية واحدة (batch). القواعد
      // (firestore.rules) بترفض حذف أي عميل من غير نسخة أرشيف معاه.
      final db = FirebaseFirestore.instance;
      final clientRef = db.collection('clients').doc(id);
      final detailsRef = clientRef.collection('details').doc('main');
      final archiveRef = db.collection('clients_archive').doc(id);

      final clientSnap = await clientRef.get();
      final detailsSnap = await detailsRef.get();
      final clientData = clientSnap.data();
      if (!clientSnap.exists || clientData == null) {
        if (mounted) _message('العميل مش موجود');
        return;
      }

      final batch = db.batch();
      batch.set(archiveRef, {
        'name': name,
        'original_id': id,
        'data': clientData,
        'deleted_at': FieldValue.serverTimestamp(),
      });
      batch.set(archiveRef.collection('details').doc('main'), {
        ...?detailsSnap.data(),
        'archived_at': FieldValue.serverTimestamp(),
      });
      batch.delete(detailsRef);
      batch.delete(clientRef);
      final outcome = await SyncStatus.instance.settle(batch.commit());
      if (mounted) {
        _message(
          outcome == WriteOutcome.queued
              ? 'اتنقل للأرشيف على الجهاز، وهيترفع لما النت يرجع'
              : 'تم نقل العميل للأرشيف',
        );
      }
    } catch (e) {
      if (mounted) _message('تعذر نقل العميل للأرشيف: $e');
    }
  }
}
