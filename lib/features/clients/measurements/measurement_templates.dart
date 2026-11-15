part of 'paris_client_measurements_page.dart';

// ============================================================================
// قوالب المقاسات — النسخة السريعة
//
// الفكرة: وانت واقف مع الزبون، بتختار الغرفة وتلاقي قوالبها جاهزة، وبلمسة
// واحدة المقاس بيتضاف بالاسم والرقم الصح (شباك صالة ١، شباك صالة ٢ ...).
// ولو مفيش قالب للغرفة، بتعمله من نفس الشاشة في ثواني.
//
// التخزين: الجهاز (كاش أوفلاين) + Firestore في
// public_config/measurement_templates — فالقوالب بتفضل معاك على أي جهاز.
// ============================================================================

class _TemplateStore {
  _TemplateStore._();

  static const String _prefsKey = 'measurement_templates_v2';
  static const String _legacyKey = 'measurement_templates_v1';
  static const String _cloudDocId = 'measurement_templates';

  /// أقصى وقت نستنى فيه السحابة. بعدها بنكمّل باللي على الجهاز.
  static const Duration _cloudWait = Duration(seconds: 2);

  static int _idCounter = 0;

  /// كل القوالب (بما فيها علامات الحذف) — علامات الحذف بتفضل هنا عشان
  /// تترفع للسحابة فمايرجعش القالب المحذوف من جهاز تاني.
  static List<_MeasurementTemplate>? _all;

  /// قالب جديد برقم فريد وآمن (بيستخدم كـ field/id في السحابة).
  static String newId() {
    final ms = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final n = (_idCounter++).toRadixString(36);
    return 't$ms$n';
  }

  static DocumentReference<Map<String, dynamic>>? get _doc {
    try {
      return FirebaseFirestore.instance
          .collection('public_config')
          .doc(_cloudDocId);
    } catch (_) {
      return null;
    }
  }

  /// القوالب الظاهرة (من غير المحذوف)، مرتبة بالغرفة وبعدها الاسم.
  static Future<List<_MeasurementTemplate>> load() async {
    _all ??= await _loadLocal();
    if (_all!.isEmpty) {
      // أول مرة: ممكن يكون فيه قوالب من النسخة القديمة (v1)
      final legacy = await _loadLegacy();
      if (legacy.isNotEmpty) {
        _all = legacy;
        await _saveLocal();
      }
    }
    if (_all!.isNotEmpty) {
      // عندنا نسخة محلية: بنظهرها فورًا والمزامنة تكمل في الخلفية (أسرع
      // بكتير وانت واقف مع الزبون).
      unawaited(_syncWithCloud());
    } else {
      // جهاز جديد: بنستنى السحابة عشان القوالب تظهر.
      await _syncWithCloud();
    }
    return visible;
  }

  static List<_MeasurementTemplate> get visible =>
      (_all ?? const <_MeasurementTemplate>[])
          .where((t) => !t.deleted)
          .toList()
        ..sort(_compare);

  static int _roomRank(String room) {
    final i = _defaultTemplateRooms.indexOf(room);
    return i < 0 ? 99 : i;
  }

  static int _compare(_MeasurementTemplate a, _MeasurementTemplate b) {
    final r = _roomRank(a.room).compareTo(_roomRank(b.room));
    if (r != 0) return r;
    final byRoom = a.room.compareTo(b.room);
    if (byRoom != 0) return byRoom;
    return a.name.compareTo(b.name);
  }

  /// إضافة قالب جديد أو تعديل موجود (بنفس الـ id).
  static Future<void> upsert(_MeasurementTemplate t) async {
    _all ??= await _loadLocal();
    _all!.removeWhere((e) => e.id == t.id);
    _all!.add(t.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch));
    await _saveLocal();
    await _push(t);
  }

  /// حذف قالب: بنسيب علامة حذف بدل ما نشيله، عشان الحذف يوصل لكل الأجهزة.
  static Future<void> delete(String id) async {
    _all ??= await _loadLocal();
    final index = _all!.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final marker = _all![index].copyWith(
      deleted: true,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _all![index] = marker;
    await _saveLocal();
    await _push(marker);
  }

  // ============================ التخزين المحلي ============================
  static Future<List<_MeasurementTemplate>> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map(_MeasurementTemplate.fromMap)
          .whereType<_MeasurementTemplate>()
          .toList();
    } catch (error) {
      debugPrint('Failed to load templates: $error');
      return [];
    }
  }

  static Future<List<_MeasurementTemplate>> _loadLegacy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_legacyKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map(_MeasurementTemplate.fromMap)
          .whereType<_MeasurementTemplate>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode((_all ?? const []).map((t) => t.toMap()).toList()),
      );
    } catch (error) {
      debugPrint('Failed to save templates: $error');
    }
  }

  // ============================ مزامنة السحابة ============================
  /// بنقرا السحابة وبنعمل دمج "الأحدث يكسب" لكل قالب، وبعدها بنكتب النسخة
  /// المدموجة. لو مفيش نت بنكمّل عادي والرفع بيستنى.
  static Future<void> _syncWithCloud() async {
    final doc = _doc;
    if (doc == null) return;

    List<_MeasurementTemplate> cloud;
    try {
      final snap = await doc.get().timeout(_cloudWait);
      if (!snap.exists) {
        // أول مرة: بنرفع اللي على الجهاز
        if ((_all ?? const []).isNotEmpty) await _writeAll();
        return;
      }
      cloud = _parseItems(snap.data()?['items']);
    } catch (error) {
      debugPrint('Templates cloud unavailable: $error');
      return;
    }

    final merged = _merge([...?_all, ...cloud]);
    final before = jsonEncode((_all ?? const []).map((t) => t.toMap()).toList());
    _all = merged;
    await _saveLocal();

    // بنكتب للسحابة بس لو فيه فرق فعلي (عشان مايحصلش لوب كتابة).
    final after = jsonEncode(merged.map((t) => t.toMap()).toList());
    if (before != after) await _writeAll();
  }

  static List<_MeasurementTemplate> _parseItems(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .map(_MeasurementTemplate.fromMap)
        .whereType<_MeasurementTemplate>()
        .toList();
  }

  /// دمج قائمتين: لكل id بناخد الأحدث (updatedAt)، والمحذوف بيفضل محذوف.
  static List<_MeasurementTemplate> _merge(List<_MeasurementTemplate> list) {
    final byId = <String, _MeasurementTemplate>{};
    for (final t in list) {
      final current = byId[t.id];
      if (current == null || t.updatedAt >= current.updatedAt) byId[t.id] = t;
    }
    return byId.values.toList();
  }

  /// رفع قالب واحد (إضافة/تعديل/حذف) — arrayUnion بتشتغل أوفلاين وبتترفع
  /// لوحدها لما النت يرجع، ومن غير ما تمسح قوالب جهاز تاني.
  static Future<void> _push(_MeasurementTemplate t) async {
    final doc = _doc;
    if (doc == null) return;

    // لو النت متاح: بنعمل دمج كامل ونكتب القائمة كلها (بتنضّف التكرار).
    if (!SyncStatus.instance.offline) {
      try {
        final snap = await doc.get().timeout(_cloudWait);
        final cloud = _parseItems(snap.data()?['items']);
        final merged = _merge([...?_all, ...cloud]);
        _all = merged;
        await _saveLocal();
        await _writeAll();
        return;
      } catch (_) {
        // نكمّل على مسار الأوفلاين
      }
    }

    try {
      await SyncStatus.instance.settle(
        doc.set({
          'items': FieldValue.arrayUnion([t.toMap()]),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to push template: $error');
    }
  }

  static Future<void> _writeAll() async {
    final doc = _doc;
    if (doc == null) return;
    try {
      await SyncStatus.instance.settle(
        doc.set({
          'items': (_all ?? const []).map((t) => t.toMap()).toList(),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
    } catch (error) {
      debugPrint('Failed to write templates: $error');
    }
  }
}

// ============================================================================
// شاشة القوالب
// ============================================================================
class _TemplateEditorResult {
  const _TemplateEditorResult({required this.template, required this.addToClient});
  final _MeasurementTemplate template;
  final bool addToClient;
}

extension _MeasurementTemplateActions on _ParisClientMeasurementsPageState {
  /// فتح شاشة القوالب. بتفضل مفتوحة عشان تضيف كذا شباك ورا بعض بسرعة.
  Future<void> _openTemplates() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _TemplatesSheet(
        currentNames: _measurements.map((m) => m.name.text.trim()).toList(),
        onAdd: _addTemplateToClient,
      ),
    );
  }

  /// اسم المقاس الجديد: "شباك صالة ٣" وهكذا — رقم بعد آخر رقم موجود.
  String _nextTemplateName(_MeasurementTemplate t) {
    var base = t.name.trim();
    // لو اسم القالب نفسه فيه رقم في الآخر (شباك صالة ١) بنشيله.
    final words = base.split(' ');
    if (words.length > 1 && _Measurement.toDouble(words.last) > 0) {
      base = words.sublist(0, words.length - 1).join(' ');
    }
    if (base.isEmpty) base = t.room;

    var max = 0;
    for (final m in _measurements) {
      final n = m.name.text.trim();
      if (n == base) {
        if (max < 1) max = 1;
        continue;
      }
      if (!n.startsWith('$base ')) continue;
      final tail = n.substring(base.length + 1).trim();
      final value = _Measurement.toDouble(tail);
      if (value > 0 && value.round() > max) max = value.round();
    }
    return '$base ${_toArabic(max + 1)}';
  }

  /// إضافة القالب للعميل فورًا. بترجع اسم المقاس اللي اتضاف.
  String _addTemplateToClient(_MeasurementTemplate t) {
    final item = _Measurement();
    t.applyTo(item);
    item.name.text = _nextTemplateName(t);
    _rebuild(() => _measurements.add(item));
    _triggerAutoSave();
    _scrollToEnd(_aptScroll);
    return item.name.text;
  }

  /// حفظ مقاس موجود كقالب (من داخل المحرر): بيختار له غرفة واسم.
  Future<void> _saveAsTemplateFlow(_Measurement item) async {
    final result = await showModalBottomSheet<_TemplateEditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _TemplatesSheet(
        currentNames: _measurements.map((m) => m.name.text.trim()).toList(),
        startWithForm: true,
        seedItem: item,
      ),
    );
    final template = result?.template;
    if (template == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم حفظ قالب «${template.name}»'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _TemplatesSheet extends StatefulWidget {
  const _TemplatesSheet({
    required this.currentNames,
    this.startWithForm = false,
    this.seedItem,
    this.onAdd,
  });

  final List<String> currentNames;
  final bool startWithForm;
  final _Measurement? seedItem;

  /// لو موجودة: الضغط على القالب بيضيفه من غير ما الشاشة تقفل.
  final String Function(_MeasurementTemplate)? onAdd;

  @override
  State<_TemplatesSheet> createState() => _TemplatesSheetState();
}

class _TemplatesSheetState extends State<_TemplatesSheet> {
  List<_MeasurementTemplate> _templates = const [];
  String? _room;
  bool _loading = true;
  bool _showForm = false;
  bool _seeded = false;
  String? _lastAdded;

  // حقول الفورم
  _MeasurementTemplate? _editing;
  late final TextEditingController _roomCtrl;
  late final TextEditingController _nameCtrl;
  double _width = 3.00;
  double _height = 2.95;
  _WorkMethod _method = _WorkMethod.wave;
  _CeilingType _ceiling = _CeilingType.kaboli;
  int _velvetSides = 2;
  int _lightLayers = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _roomCtrl = TextEditingController(text: _defaultTemplateRooms.first);
    _nameCtrl = TextEditingController(text: 'شباك صالة');
    _showForm = widget.startWithForm;
    _load();
  }

  @override
  void dispose() {
    _roomCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _TemplateStore.load();
    if (!mounted) return;
    setState(() {
      _templates = list;
      _loading = false;
    });
    if (!_seeded && widget.startWithForm && widget.seedItem != null) {
      _seeded = true;
      _prepareFormFromItem(widget.seedItem!);
    }
  }

  /// نبدأ الفورم من مقاس موجود (حفظ كقالب).
  void _prepareFormFromItem(_Measurement item) {
    _editing = null;
    _width = item.width.text.trim().isEmpty
        ? 3.00
        : _Measurement.toDouble(item.width.text);
    _height = item.height.text.trim().isEmpty
        ? 2.95
        : _Measurement.toDouble(item.height.text);
    _method = item.method;
    _ceiling = item.ceiling;
    _velvetSides = item.velvetSides;
    _lightLayers = item.lightLayers;
    final guessRoom = _guessRoomFromName(item.name.text);
    _roomCtrl.text = guessRoom;
    final base = item.name.text.trim();
    _nameCtrl.text = _stripTrailingNumber(base).isEmpty
        ? 'شباك $guessRoom'
        : _stripTrailingNumber(base);
    setState(() => _showForm = true);
  }

  static String _stripTrailingNumber(String value) {
    final parts = value.split(' ');
    if (parts.length < 2) return value;
    if (_Measurement.toDouble(parts.last) <= 0) return value;
    return parts.sublist(0, parts.length - 1).join(' ');
  }

  static String _guessRoomFromName(String name) {
    final n = name.trim();
    for (final room in _defaultTemplateRooms) {
      if (n.contains(room)) return room;
    }
    return 'أخرى';
  }

  // ------------------------------------------------------------ الفورم
  void _openForm({_MeasurementTemplate? edit}) {
    setState(() {
      _editing = edit;
      if (edit != null) {
        _roomCtrl.text = edit.room;
        _nameCtrl.text = edit.name;
        _width = edit.widthValue;
        _height = edit.heightValue;
        _method = edit.method;
        _ceiling = edit.ceiling;
        _velvetSides = edit.velvetSides;
        _lightLayers = edit.lightLayers;
      } else {
        final room = _room ?? _defaultTemplateRooms.first;
        // بنبدأ من آخر قالب لنفس الغرفة (لو موجود) — بيوفر وقت كبير.
        _MeasurementTemplate? seed;
        for (final t in _templates) {
          if (t.room == room) {
            seed = t;
            break;
          }
        }
        _roomCtrl.text = room;
        _nameCtrl.text = 'شباك $room';
        _width = seed?.widthValue ?? 3.00;
        _height = seed?.heightValue ?? 2.95;
        _method = seed?.method ?? _WorkMethod.wave;
        _ceiling = seed?.ceiling ?? _CeilingType.kaboli;
        _velvetSides = seed?.velvetSides ?? 2;
        _lightLayers = seed?.lightLayers ?? 1;
      }
      _showForm = true;
    });
  }

  Future<void> _saveForm() async {
    if (_saving) return;
    final room = _roomCtrl.text.trim().isEmpty
        ? 'أخرى'
        : _roomCtrl.text.trim();
    final name = _nameCtrl.text.trim().isEmpty
        ? 'شباك $room'
        : _nameCtrl.text.trim();

    // لو فيه قالب بنفس الاسم والغرفة: بنحدّثه بدل ما نكرره.
    _MeasurementTemplate? duplicate;
    for (final t in _templates) {
      if (t.id != _editing?.id && t.room == room && t.name == name) {
        duplicate = t;
        break;
      }
    }

    final template = _MeasurementTemplate(
      id: _editing?.id ?? duplicate?.id ?? _TemplateStore.newId(),
      room: room,
      name: name,
      width: _width.toStringAsFixed(2),
      height: _height.toStringAsFixed(2),
      method: _method,
      ceiling: _ceiling,
      velvetSides: _velvetSides,
      lightLayers: _lightLayers,
      lightSides: _velvetSides,
    );

    setState(() => _saving = true);
    await _TemplateStore.upsert(template);
    if (!mounted) return;

    if (widget.seedItem != null && _editing == null) {
      // حفظ كقالب: بنرجع القالب من غير ما نضيفه للعميل تاني
      Navigator.of(context).pop(
        _TemplateEditorResult(template: template, addToClient: false),
      );
      return;
    }

    final onAdd = widget.onAdd;
    if (onAdd != null) {
      // شاشة القوالب: بنضيف المقاس على طول ونفضل في الشاشة.
      final added = onAdd(template);
      setState(() {
        _saving = false;
        _showForm = false;
        _editing = null;
        _room = room;
        _lastAdded = added;
      });
      await _load();
      return;
    }

    if (_editing != null || duplicate != null) {
      setState(() {
        _saving = false;
        _showForm = false;
        _editing = null;
        _room = room;
      });
      await _load();
      return;
    }

    Navigator.of(context).pop(template);
  }

  Future<void> _delete(_MeasurementTemplate t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: Text('حذف القالب؟', style: TextStyle(color: AppPalette.text)),
          content: Text(
            'هيتحذف «${t.name}» من كل الأجهزة.',
            style: TextStyle(color: _muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('إلغاء', style: TextStyle(color: _muted)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('حذف', style: TextStyle(color: AppPalette.redStrong)),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _TemplateStore.delete(t.id);
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.06),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: _line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _handle(),
                if (_showForm) _formBody() else _listBody(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _handle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: _line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (_showForm)
                IconButton(
                  tooltip: 'رجوع',
                  onPressed: () => setState(() {
                    _showForm = false;
                    _editing = null;
                  }),
                  icon: Icon(Icons.arrow_forward_rounded, color: _gold),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _showForm
                          ? (_editing == null ? 'قالب جديد' : 'تعديل القالب')
                          : 'قوالب سريعة',
                      style: TextStyle(
                        color: AppPalette.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _showForm
                          ? 'حدد الغرفة والمقاس — هيتحفظ على كل الأجهزة.'
                          : 'اضغط القالب يضاف على طول بالرقم اللي بعده.',
                      style: TextStyle(color: _muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'إغلاق',
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: _muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ قائمة القوالب
  Widget _listBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }

    final rooms = <String>{
      ..._defaultTemplateRooms,
      ..._templates.map((t) => t.room),
    }.toList();
    final active = _room;
    final shown = active == null
        ? _templates
        : _templates.where((t) => t.room == active).toList();

    return Flexible(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // شرائح الغرف
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: rooms.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (_, i) {
                final isAll = i == 0;
                final room = isAll ? null : rooms[i - 1];
                final on = isAll ? active == null : active == room;
                return _chip(
                  label: isAll ? 'كل الغرف' : room!,
                  on: on,
                  onTap: () => setState(() => _room = room),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          if (_lastAdded != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 15, color: _gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'تمت إضافة «$_lastAdded»',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'اضغط تاني لعرض تاني',
                    style: TextStyle(color: _muted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          Flexible(
            child: shown.isEmpty
                ? _emptyState()
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) =>
                        _templateTile(shown[i], showRoom: active == null),
                  ),
          ),
          _footer(),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmarks_outlined, size: 34, color: _gold),
          const SizedBox(height: 8),
          Text(
            _room == null ? 'مفيش قوالب لسه' : 'مفيش قوالب لغرفة $_room',
            style: TextStyle(
              color: AppPalette.text,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'اعمل قالب مرة واحدة واستخدمه في كل شقة.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  Widget _templateTile(_MeasurementTemplate t, {required bool showRoom}) {
    return Material(
      color: AppPalette.insetAlt,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          final onAdd = widget.onAdd;
          if (onAdd != null) {
            setState(() => _lastAdded = onAdd(t));
          } else {
            Navigator.of(context).pop(t);
          }
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line.withValues(alpha: 0.9)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.add_rounded, color: _gold, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppPalette.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (showRoom) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: _gold.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.room,
                              style: TextStyle(
                                color: _gold,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.summary,
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل',
                visualDensity: VisualDensity.compact,
                onPressed: () => _openForm(edit: t),
                icon: Icon(Icons.edit_rounded, size: 18, color: _muted),
              ),
              IconButton(
                tooltip: 'حذف',
                visualDensity: VisualDensity.compact,
                onPressed: () => _delete(t),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppPalette.redStrong.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: SizedBox(
        height: 50,
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _openForm,
          style: FilledButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _bg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(
            _room == null ? 'قالب جديد' : 'قالب جديد لغرفة $_room',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ الفورم
  Widget _formBody() {
    return Flexible(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label('الغرفة'),
            const SizedBox(height: 6),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _defaultTemplateRooms.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final room = _defaultTemplateRooms[i];
                  final on = _roomCtrl.text.trim() == room;
                  return _chip(
                    label: room,
                    on: on,
                    onTap: () => setState(() {
                      _roomCtrl.text = room;
                      if (!_nameCtrl.text.trim().startsWith('شباك')) {
                        _nameCtrl.text = 'شباك $room';
                      } else {
                        _nameCtrl.text = 'شباك $room';
                      }
                    }),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            _textField(_roomCtrl, 'اسم الغرفة', onChanged: (_) => setState(() {})),
            const SizedBox(height: 12),
            _label('اسم القالب'),
            const SizedBox(height: 6),
            _textField(_nameCtrl, 'مثال: شباك صالة'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _stepper(
                    label: 'العرض',
                    value: _width,
                    onBump: (d) => setState(
                      () => _width = (_width + d).clamp(0.3, 20.0),
                    ),
                    presets: const [2.00, 2.50, 3.00, 3.50, 4.00],
                    onPreset: (v) => setState(() => _width = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _stepper(
                    label: 'الارتفاع',
                    value: _height,
                    onBump: (d) => setState(
                      () => _height = (_height + d).clamp(0.3, 20.0),
                    ),
                    presets: const [2.60, 2.80, 2.95, 3.20],
                    onPreset: (v) => setState(() => _height = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _label('طريقة التعليق'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final m in _WorkMethod.values)
                  _chip(
                    label: m.label,
                    on: _method == m,
                    onTap: () => setState(() => _method = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _label('نوع السقف'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final c in _CeilingType.values)
                  _chip(
                    label: c.label,
                    on: _ceiling == c,
                    onTap: () => setState(() => _ceiling = c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('أجناب القطيفة'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final n in const [1, 2])
                            _chip(
                              label: '${_toArabic(n)} جنب',
                              on: _velvetSides == n,
                              onTap: () => setState(() => _velvetSides = n),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('الخفيف'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final n in const [0, 1])
                            _chip(
                              label: n == 0 ? 'بدون' : 'طبقة',
                              on: _lightLayers == n,
                              onTap: () => setState(() => _lightLayers = n),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveForm,
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _bg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded, size: 20),
                label: Text(
                  widget.seedItem != null && _editing == null
                      ? 'حفظ القالب'
                      : 'حفظ وإضافة المقاس',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: TextStyle(color: _muted, fontSize: 11.5, fontWeight: FontWeight.w700),
  );

  Widget _textField(
    TextEditingController controller,
    String hint, {
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.done,
      style: TextStyle(color: AppPalette.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppPalette.insetAlt,
        hintText: hint,
        hintStyle: TextStyle(color: _muted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _gold),
        ),
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool on,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? _gold : AppPalette.insetAlt,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: on ? _gold : _line),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: on ? _bg : AppPalette.text,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepper({
    required String label,
    required double value,
    required ValueChanged<double> onBump,
    required List<double> presets,
    required ValueChanged<double> onPreset,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: AppPalette.insetAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              _stepBtn(Icons.remove_rounded, () => onBump(-0.05)),
              Expanded(
                child: Center(
                  child: Text(
                    '${_fmtAr(value)} م',
                    style: TextStyle(
                      color: _gold,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              _stepBtn(Icons.add_rounded, () => onBump(0.05)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final p in presets)
                InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => onPreset(p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _line),
                    ),
                    child: Text(
                      _fmtAr(p),
                      style: TextStyle(
                        color: AppPalette.textSoft,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: _line),
        ),
        child: Icon(icon, size: 19, color: _gold),
      ),
    );
  }
}
