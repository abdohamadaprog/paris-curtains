part of 'paris_client_measurements_page.dart';

extension _MeasurementData on _ParisClientMeasurementsPageState {
  // ============================================================================
  // آلية الحفظ التلقائي الذكي (Auto-Save)
  // ============================================================================
  void _triggerAutoSave() {
    _userEdited = true;
    if (!_loaded || _loadFailed) return;
    _rebuild(() {
      _isAutoSaving = true;
      _savedSuccess = false;
      _savedLocalOnly = false;
    });
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 650), () {
      unawaited(_performSave(isAuto: true));
    });
  }

  // ============================================================================
  // تحميل البيانات: الكاش المحلي الأول (فوري) وبعدها تحديث هادي من السيرفر.
  // في الأوفلاين/عدم توفر السيرفر: نفتح الصفحة بحالة قابلة للتعديل (من الكاش
  // أو فارغة) بدل ما نعلّق على التحميل أو نمنع إضافة المقاسات.
  // ============================================================================
  Future<void> _loadSavedData() async {
    _loadFailed = false;

    final cached = await ClientDetailsRepository.loadCached(widget.clientId);
    if (!mounted) return;
    if (cached != null && !_userEdited) _applyDetails(cached);

    try {
      final fresh = await ClientDetailsRepository.loadServer(widget.clientId);
      if (!mounted) return;
      if (!_loaded) {
        if (!_userEdited) {
          _applyDetails(fresh);
        } else {
          // المستخدم عدّل قبل اكتمال التحميل: نحافظ على تعديله.
          _loadedSignature = fresh.signature;
          _rebuild(() {
            _loaded = true;
            _loadFailed = false;
          });
        }
      } else if (fresh.signature != _loadedSignature && !_userEdited) {
        // السيرفر عنده نسخة أحدث ومفيش تعديل شغال دلوقتي
        _applyDetails(fresh);
      }
    } catch (e) {
      debugPrint('Failed to load client data: $e');
      if (!mounted) return;
      if (!_loaded) {
        // مفيش كاش/سيرفر دلوقتي (مثلاً أوفلاين): افتح صفحة قابلة للتعديل محليًا.
        _rebuild(() {
          _loaded = true;
          _loadFailed = false;
        });
      }
    }

    // لو اتعدّل أثناء/قبل التحميل، ابدأ الحفظ بعد ما الحالة تبقى جاهزة.
    if (mounted && _loaded && !_loadFailed && _userEdited) {
      _triggerAutoSave();
    }
  }

  void _applyDetails(ClientDetails d) {
    final loadedMeasurements = <_Measurement>[];
    final loadedBalconies = <_Balcony>[];
    final loadedTrash = <_DeletedCard>[];

    for (final raw in d.measurements) {
      final m = _Measurement();
      m.name.text = (raw['name'] ?? '').toString();
      m.width.text = (raw['width'] ?? '').toString();
      m.height.text = (raw['height'] ?? '').toString();
      m.method = _WorkMethod.values.firstWhere(
        (v) => v.name == raw['method'],
        orElse: () => _WorkMethod.wave,
      );
      m.ceiling = _CeilingType.values.firstWhere(
        (v) => v.name == raw['ceiling'],
        orElse: () => _CeilingType.kaboli,
      );
      m.velvetSides = (raw['velvet_sides'] as num?)?.toInt() ?? 2;
      m.lightLayers = (raw['light_layers'] as num?)?.toInt() ?? 1;
      m.lightSides = (raw['light_sides'] as num?)?.toInt() ?? 2;
      m.wheels.text = (raw['wheels'] ?? '').toString();
      m.enabled = raw['enabled'] != false;
      // استثناءات القماش (اختيارية — القيم الغايبة = الافتراضي)
      m.heavyEnabled = raw['heavy_enabled'] != false;
      m.heavyWidthOverride = (raw['heavy_width'] as num?)?.toDouble();
      m.heavyRatioOverride = (raw['heavy_ratio'] as num?)?.toDouble();
      m.lightWidthOverride = (raw['light_width'] as num?)?.toDouble();
      m.lightRatioOverride = (raw['light_ratio'] as num?)?.toDouble();
      m.blackoutEnabled = raw['blackout_enabled'] == true;
      m.blackoutType = (raw['blackout_type'] ?? 'fabric_blackout3d').toString();
      m.blackoutWidthOverride = (raw['blackout_width'] as num?)?.toDouble();
      m.blackoutRatioOverride = (raw['blackout_ratio'] as num?)?.toDouble();
      loadedMeasurements.add(m);
    }

    for (final raw in d.deletedCards) {
      loadedTrash.add(_DeletedCard.fromMap(raw));
    }

    for (final raw in d.balconies) {
      final b = _Balcony();
      b.name.text = (raw['name'] ?? '').toString();
      b.parts.text = (raw['parts'] ?? '').toString();
      b.syncSidesFromParts();
      final h = raw['height'];
      if (h != null && h.toString().trim().isNotEmpty) {
        b.height.text = h.toString();
      }
      b.customAvez = (raw['custom_avez'] as num?)?.toInt();
      b.enabled = raw['enabled'] != false;
      // تحميل التعديلات اليدوية للتقسيم/الأفيز والرسم (يدعم الصيغة الجديدة
      // المتوافقة مع Firestore والصيغ القديمة).
      final sideSplits = _decodeSideSplits(raw['side_splits']);
      if (sideSplits != null) {
        for (
          var i = 0;
          i < sideSplits.length && i < b.sidePieceSplits.length;
          i++
        ) {
          b.sidePieceSplits[i] = sideSplits[i];
        }
      }
      final sidePieceAvez = _decodeSidePieceAvez(raw['side_piece_avez']);
      if (sidePieceAvez != null) {
        for (
          var i = 0;
          i < sidePieceAvez.length && i < b.sidePieceAvezOverrides.length;
          i++
        ) {
          b.sidePieceAvezOverrides[i] = sidePieceAvez[i];
        }
      }
      final pts = _decodeShapePoints(raw['shape_points']);
      b.shapePoints = (pts != null && pts.length == b.sideCtrls.length + 1)
          ? pts
          : null;
      loadedBalconies.add(b);
    }

    final oldMeasurements = [..._measurements];
    final oldBalconies = [..._balconies];

    _loadedSignature = d.signature;
    _rebuild(() {
      _measurements
        ..clear()
        ..addAll(loadedMeasurements);
      _balconies
        ..clear()
        ..addAll(loadedBalconies);
      _trash
        ..clear()
        ..addAll(loadedTrash);
      _loaded = true;
      _loadFailed = false;
    });

    // نتخلص من الكنترولرز القديمة بعد ما الشاشة تتبني بالجديدة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (oldMeasurements.isNotEmpty) {
        for (final m in oldMeasurements) {
          m.dispose();
        }
      }
      for (final b in oldBalconies) {
        b.dispose();
      }
    });
  }

  // ============================================================================
  // حفظ البيانات في Firestore (تلقائي أو يدوي)
  // ============================================================================
  Future<void> _performSave({bool isAuto = false}) async {
    if (!_loaded || _loadFailed) return;
    if (_saveInFlight) {
      _savePending = true;
      if (!isAuto) _savePendingManual = true;
      return;
    }

    _saveInFlight = true;
    var runIsAuto = isAuto;
    if (!runIsAuto && mounted) _rebuild(() => _saving = true);

    var rerun = false;
    var rerunManual = false;
    try {
      final measurements = _measurements.map((m) {
        final c = m.calculation;
        return <String, dynamic>{
          'id': m.id,
          'type': 'measurement',
          'name': m.name.text.trim(),
          'title': m.name.text.trim(),
          'width': _Measurement.toDouble(m.width.text),
          'height': _Measurement.toDouble(m.height.text),
          'method': m.method.name,
          'ceiling': m.ceiling.name,
          'velvet_sides': m.velvetSides,
          'light_layers': m.lightLayers,
          'light_sides': m.lightSides,
          'wheels': m.wheels.text.trim(),
          // استثناءات القماش: بتتحفظ بس لو موجودة (null = القاعدة الافتراضية)
          'heavy_enabled': m.heavyEnabled,
          'heavy_width': m.heavyWidthOverride,
          'heavy_ratio': m.heavyRatioOverride,
          'light_width': m.lightWidthOverride,
          'light_ratio': m.lightRatioOverride,
          'blackout_enabled': m.blackoutEnabled,
          'blackout_type': m.blackoutType,
          'blackout_width': m.blackoutWidthOverride,
          'blackout_ratio': m.blackoutRatioOverride,
          'heavy_meters': c.heavyMeters,
          'light_meters': c.lightMeters,
          'blackout_meters': c.blackoutMeters,
          'heavy_height': c.heavyHeight,
          'light_height': c.lightHeight,
          'blackout_height': c.blackoutHeight,
          'heavy_wheels': c.heavyWheels,
          'light_wheels': c.lightWheels,
          'heavy_tape_meters': c.heavyTapeMeters,
          'light_tape_meters': c.lightTapeMeters,
          'enabled': m.enabled,
        };
      }).toList();

      final balconies = _balconies.map((b) {
        b.syncPartsFromSides();
        return <String, dynamic>{
          'id': b.id,
          'name': b.name.text.trim(),
          'title': b.name.text.trim(),
          'parts': b.parts.text.trim(),
          'total_width': b.totalWidth,
          'height': _Measurement.toDouble(b.height.text),
          'custom_avez': b.customAvez,
          'avezCount': b.customAvez ?? b.calculatedAvez,
          'enabled': b.enabled,
          'side_splits': _encodeSideSplits(b.sidePieceSplits),
          'side_piece_avez': _encodeSidePieceAvez(b.sidePieceAvezOverrides),
          'shape_points': _encodeShapePoints(b.shapePoints),
        };
      }).toList();

      final trash = _trash.map((t) => t.toMap()).toList();

      final details = ClientDetails(
        measurements: measurements,
        balconies: balconies,
        deletedCards: trash,
      );
      final outcome = await ClientDetailsRepository.save(
        clientId: widget.clientId,
        clientFields: {
          'name': _nameController.text.trim(),
          // نوتس داخلية للشغل — مش جزء من المقاسات أو الفاتورة المشتركة.
          'notes': _notesController.text.trim(),
          'installation_date': _installationDate == null
              ? null
              : Timestamp.fromDate(_installationDate!),
          // null = معاد التخريم يتبع معاد التركيب تلقائيًا.
          'punching_date': _punchingDate == null
              ? null
              : Timestamp.fromDate(_punchingDate!),
        },
        details: details,
      );

      if (!mounted) return;
      final localOnly = outcome == WriteOutcome.queued;
      _rebuild(() {
        _isAutoSaving = _savePending;
        _savedSuccess = !_savePending;
        _savedLocalOnly = localOnly;
        _loadedSignature = details.signature;
        _userEdited = _savePending;
      });

      if (!runIsAuto) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              localOnly
                  ? 'اتحفظ على الجهاز، وهيترفع لما النت يرجع ✨'
                  : 'تم حفظ مقاسات العميل بنجاح ✨',
            ),
            backgroundColor: const Color(0xFF1E7E34),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Failed to save data: $e');
      if (mounted) {
        _rebuild(() {
          _isAutoSaving = false;
          _savedSuccess = false;
          _savedLocalOnly = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              runIsAuto
                  ? 'تعذر حفظ المقاسات تلقائيًا، هيُعاد المحاولة عند التعديل'
                  : 'تعذر حفظ المقاسات، تأكد من الاتصال وجرّب تاني',
            ),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      rerun = _savePending;
      rerunManual = _savePendingManual;
      _savePending = false;
      _savePendingManual = false;
      _saveInFlight = false;
      if (mounted && !runIsAuto) _rebuild(() => _saving = false);
      if (rerun && _loaded && !_loadFailed) {
        await _performSave(isAuto: !rerunManual);
      }
    }
  }

  // يضمن حفظ أي تعديلات معلّقة/جارية قبل إجراءات حرجة (مثل فتح الفاتورة)
  Future<void> _flushMeasurementsSave() async {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
    if (!_loaded || _loadFailed) return;

    for (var i = 0; i < 40; i++) {
      if (_saveInFlight) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        continue;
      }
      if (_savePending || _userEdited) {
        await _performSave(isAuto: true);
        continue;
      }
      return;
    }
  }

  // ============================================================================
  // إضافة وتكرار وحذف الكروت
  // ============================================================================
  // الإضافة السريعة: المقاس الجديد بياخد نفس نوع الستارة والارتفاع بتوع آخر مقاس
  // (غالبًا الشبابيك في نفس الشقة شبه بعض)، وبعدها بيفتح للتعديل على طول.
  _Measurement _buildMeasurement({_Measurement? like}) {
    final last = like ?? (_measurements.isEmpty ? null : _measurements.last);
    final item = _Measurement();
    item.name.text = 'شباك ${_toArabic(_measurements.length + 1)}';
    item.width.text = '3.00';
    item.height.text = (last != null && last.height.text.trim().isNotEmpty)
        ? last.height.text
        : '2.95';
    if (last != null) {
      item.method = last.method;
      item.ceiling = last.ceiling;
      item.velvetSides = last.velvetSides;
      item.lightLayers = last.lightLayers;
      item.lightSides = last.lightSides;
    }
    return item;
  }

  void _addMeasurement() {
    final item = _buildMeasurement();
    _rebuild(() => _measurements.add(item));
    _triggerAutoSave();
    _scrollToEnd(_aptScroll);
    _openQuickEdit(item);
  }

  // بتتنادى من المحرر: تضيف مقاس جديد بنفس إعدادات الحالي وتفضل جوه المحرر.
  _Measurement _appendMeasurementLike(_Measurement like) {
    final item = _buildMeasurement(like: like);
    _rebuild(() => _measurements.add(item));
    _triggerAutoSave();
    _scrollToEnd(_aptScroll);
    return item;
  }

  // البلكونة الجديدة بتفتح مفتوحة، وباقي البلكونات بتتطوي عشان المساحة
  Future<void> _addBalcony() async {
    final last = _balconies.isEmpty ? null : _balconies.last;
    final b = _Balcony();
    b.name.text = 'بلكونة ${_toArabic(_balconies.length + 1)}';
    if (last != null && last.height.text.trim().isNotEmpty) {
      b.height.text = last.height.text;
    }
    _rebuild(() {
      for (final other in _balconies) {
        other.isExpanded = false;
      }
      b.isExpanded = true;
      _balconies.add(b);
    });
    _triggerAutoSave();
    _scrollToEnd(_balcScroll);
    // افتح صفحة الرسم الحر عشان يحدد الشكل والمقاسات بسرعة
    final res = await Navigator.of(context).push<_BalconyDrawResult>(
      MaterialPageRoute(
        builder: (_) => _BalconyDrawPage(initialLengths: b.sideList),
      ),
    );
    if (res != null && res.sideLengths.isNotEmpty) {
      _applyBalconyLengths(b, res.sideLengths, resetOverrides: false);
      b.sidePieceSplits = List<List<double>?>.generate(
        res.sideLengths.length,
        (i) => (res.sidePieceSplits != null && i < res.sidePieceSplits!.length)
            ? res.sidePieceSplits![i]
            : null,
      );
      b.sidePieceAvezOverrides = List<List<int?>?>.generate(
        res.sideLengths.length,
        (i) => (res.sidePieceAvez != null && i < res.sidePieceAvez!.length)
            ? res.sidePieceAvez![i]
            : null,
      );
      b.shapePoints = res.shapePoints == null
          ? null
          : List<Offset>.from(res.shapePoints!);
      b.syncPartsFromSides();
      _rebuild(() {});
      _triggerAutoSave();
    }
    if (mounted) _openBalconyQuickEdit(b);
  }

  void _applyBalconyLengths(
    _Balcony b,
    List<double> lengths, {
    bool resetOverrides = true,
  }) {
    final clean = lengths.where((l) => l > 0).toList();
    if (clean.isEmpty) return;
    b.sidesCount = clean.length;
    for (var i = 0; i < clean.length && i < b.sideCtrls.length; i++) {
      b.sideCtrls[i].text = _fmt(clean[i]);
    }
    if (resetOverrides) {
      b.sidePieceSplits = List<List<double>?>.generate(
        clean.length,
        (_) => null,
      );
      b.sidePieceAvezOverrides = List<List<int?>?>.generate(
        clean.length,
        (_) => null,
      );
      b.customAvez = null;
    } else {
      while (b.sidePieceSplits.length < clean.length)
        b.sidePieceSplits.add(null);
      while (b.sidePieceAvezOverrides.length < clean.length)
        b.sidePieceAvezOverrides.add(null);
    }
    b.syncPartsFromSides();
    _rebuild(() {});
    _triggerAutoSave();
  }

  Future<void> _openBalconyDraw(_Balcony item) async {
    final res = await Navigator.of(context).push<_BalconyDrawResult>(
      MaterialPageRoute(
        builder: (_) => _BalconyDrawPage(
          initialLengths: item.sideList,
          initialSplits: List<List<double>?>.from(item.sidePieceSplits),
          initialPieceAvez: List<List<int?>?>.from(item.sidePieceAvezOverrides),
          initialShapePoints: item.shapePoints == null
              ? null
              : List<Offset>.from(item.shapePoints!),
        ),
      ),
    );
    if (res != null && res.sideLengths.isNotEmpty) {
      _applyBalconyLengths(item, res.sideLengths, resetOverrides: false);
      item.sidePieceSplits = List<List<double>?>.generate(
        res.sideLengths.length,
        (i) => (res.sidePieceSplits != null && i < res.sidePieceSplits!.length)
            ? res.sidePieceSplits![i]
            : null,
      );
      item.sidePieceAvezOverrides = List<List<int?>?>.generate(
        res.sideLengths.length,
        (i) => (res.sidePieceAvez != null && i < res.sidePieceAvez!.length)
            ? res.sidePieceAvez![i]
            : null,
      );
      item.shapePoints = res.shapePoints == null
          ? null
          : List<Offset>.from(res.shapePoints!);
      item.syncPartsFromSides();
      _rebuild(() {});
      _triggerAutoSave();
    }
  }

  void _scrollToEnd(ScrollController c) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !c.hasClients) return;
      c.animateTo(
        c.position.maxScrollExtent,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    });
  }

  void _duplicateMeasurement(_Measurement item) {
    _rebuild(() {
      final copy = _Measurement();
      copy.name.text = '${item.name.text} (نسخة)';
      copy.width.text = item.width.text;
      copy.height.text = item.height.text;
      copy.method = item.method;
      copy.ceiling = item.ceiling;
      copy.velvetSides = item.velvetSides;
      copy.lightLayers = item.lightLayers;
      copy.lightSides = item.lightSides;
      copy.wheels.text = item.wheels.text;
      copy.enabled = item.enabled;
      // التكرار بينسخ الاستثناءات كمان (نسخة مطابقة للمقاس الأصلي)
      copy.heavyEnabled = item.heavyEnabled;
      copy.heavyWidthOverride = item.heavyWidthOverride;
      copy.heavyRatioOverride = item.heavyRatioOverride;
      copy.lightWidthOverride = item.lightWidthOverride;
      copy.lightRatioOverride = item.lightRatioOverride;
      copy.blackoutEnabled = item.blackoutEnabled;
      copy.blackoutType = item.blackoutType;
      copy.blackoutWidthOverride = item.blackoutWidthOverride;
      copy.blackoutRatioOverride = item.blackoutRatioOverride;
      _measurements.add(copy);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تكرار المقاس'),
        duration: Duration(seconds: 1),
      ),
    );
    _triggerAutoSave();
  }

  void _duplicateBalcony(_Balcony item) {
    _rebuild(() {
      final copy = _Balcony();
      copy.name.text = '${item.name.text} (نسخة)';
      copy.parts.text = item.parts.text;
      copy.syncSidesFromParts();
      copy.height.text = item.height.text;
      copy.customAvez = item.customAvez;
      copy.enabled = item.enabled;
      copy.shapePoints = item.shapePoints == null
          ? null
          : List<Offset>.from(item.shapePoints!);
      copy.sidePieceSplits = item.sidePieceSplits
          .map((e) => e == null ? null : List<double>.from(e))
          .toList();
      copy.sidePieceAvezOverrides = item.sidePieceAvezOverrides
          .map((e) => e == null ? null : List<int?>.from(e))
          .toList();
      while (copy.sidePieceSplits.length < copy.sideCtrls.length) {
        copy.sidePieceSplits.add(null);
      }
      while (copy.sidePieceAvezOverrides.length < copy.sideCtrls.length) {
        copy.sidePieceAvezOverrides.add(null);
      }
      _balconies.add(copy);
    });
    _triggerAutoSave();
  }

  void _deleteMeasurement(int index) {
    _rebuild(() {
      final item = _measurements.removeAt(index);
      _trash.insert(0, _DeletedCard.measurement(item));
    });
    _triggerAutoSave();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم نقل المقاس إلى المحذوفات'),
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () {
            if (_trash.isNotEmpty) {
              _rebuild(() {
                final restored = _trash.removeAt(0);
                _measurements.insert(index, restored.toMeasurement());
              });
              _triggerAutoSave();
            }
          },
        ),
      ),
    );
  }

  void _deleteBalcony(int index) {
    _rebuild(() {
      final item = _balconies.removeAt(index);
      _trash.insert(0, _DeletedCard.balcony(item));
    });
    _triggerAutoSave();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم نقل البلكونة إلى المحذوفات'),
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () {
            if (_trash.isNotEmpty && _trash.first.isBalcony) {
              _rebuild(() {
                final restored = _trash.removeAt(0);
                _balconies.insert(
                  index.clamp(0, _balconies.length).toInt(),
                  restored.toBalcony(),
                );
              });
              _triggerAutoSave();
            }
          },
        ),
      ),
    );
  }

  // ==========================================================================
  // قوالب المقاسات — الشاشة الكاملة موجودة في measurement_templates.dart
  // ==========================================================================
  Future<void> _saveAsTemplate(_Measurement item) => _saveAsTemplateFlow(item);

  /// قراءة معاد التخريم من مستند العميل (الحقل الجديد punching_date).
  /// الغياب = معاد التخريم هو نفسه معاد التركيب.
  Future<void> _loadPunchingDate() async {
    final data = await ClientDetailsRepository.loadClientDocFast(
      widget.clientId,
    );
    final raw = data['punching_date'];
    DateTime? parsed;
    if (raw is Timestamp) {
      parsed = raw.toDate();
    } else if (raw is DateTime) {
      parsed = raw;
    } else if (raw is String) {
      parsed = DateTime.tryParse(raw);
    }
    if (!mounted || parsed == null || _userEdited || _punchingDate != null) {
      return;
    }
    _rebuild(() => _punchingDate = parsed);
  }

  Future<DateTime?> _showDateDialog(DateTime? current) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: AppPalette.isDark
              ? ColorScheme.dark(primary: _gold, surface: _panel)
              : ColorScheme.light(primary: _gold, surface: _panel),
        ),
        child: child!,
      ),
    );
  }

  Future<DateTime?> _pickInstallationDateValue() async {
    final picked = await _showDateDialog(_installationDate);
    if (picked != null) {
      _rebuild(() => _installationDate = picked);
      _triggerAutoSave();
    }
    return picked;
  }

  Future<DateTime?> _pickPunchingDateValue() async {
    final picked = await _showDateDialog(_punchingDate ?? _installationDate);
    if (picked != null) {
      // أي تاريخ تخريم مختلف بيلغي ربطه بتاريخ التركيب.
      _rebuild(() => _punchingDate = picked);
      _triggerAutoSave();
    }
    return picked;
  }

  /// يستخدمه قالب المواعيد لما المستخدم يختار «نفس معاد التركيب».
  Future<void> _setPunchSameAsInstall(bool same) async {
    _rebuild(() {
      _punchingDate = same ? null : (_punchingDate ?? _installationDate);
    });
    _triggerAutoSave();
  }
}
