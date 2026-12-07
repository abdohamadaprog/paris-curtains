import 'package:flutter/material.dart';
import '../theme/admin_lux.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:fl_chart/fl_chart.dart'; // ✅ مكتبة الرسوم
import '../../../core/constants/work_stage.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/responsive.dart';

// نفس ألوان الفاتورة والمقاسات والعملاء
Color get _bg => AdminLux.bg;
Color get _panel => AdminLux.panel;
Color get _line => AdminLux.line;
Color get _gold => AdminLux.gold;
Color get _muted => AdminLux.muted;

const Map<int, Color> _stageColors = WorkStage.colors;

String _ar(Object? n) => toArabicDigits(n);

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  // متغيرات لحفظ الأرقام
  int _totalClients = 0;
  int _activeJobs = 0;
  int _archivedJobs = 0;

  // عدد العملاء في كل مرحلة شغل (١ أحمر • ٢ أصفر • ٣ أزرق • ٤ أخضر)
  final Map<int, int> _stageCounts = {for (final s in WorkStage.all) s: 0};

  // إحصائيات الأنواع
  final Map<String, int> _categoryCounts = {
    "ويفي": 0,
    "بلتكانة": 0,
    "مواسير": 0,
    "حلقات كبس": 0,
    "إكسسوارات": 0,
  };

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _calculateStats();
  }

  Future<void> _calculateStats() async {
    try {
      // 1. حساب العملاء (حالي وأرشيف + المراحل)
      var clientSnap = await FirebaseFirestore.instance
          .collection('clients')
          .get();
      _totalClients = clientSnap.docs.length;

      DateTime today = DateTime.now();
      today = DateTime(today.year, today.month, today.day); // تصفير الوقت

      for (var doc in clientSnap.docs) {
        var data = doc.data();

        final stage = WorkStage.fromData(data);
        _stageCounts[stage] = (_stageCounts[stage] ?? 0) + 1;

        final done = data['installation_done'] == true;
        // الملغي مش شغل شغال ولا شغل خلص: بنعدّه في مراحل الشغل بس
        if (WorkStage.isCancelled(stage)) continue;
        if (done) {
          _archivedJobs++;
        } else if (data['installation_date'] != null) {
          DateTime installDate = (data['installation_date'] as Timestamp)
              .toDate();
          if (installDate.isBefore(today)) {
            _archivedJobs++;
          } else {
            _activeJobs++;
          }
        } else {
          _activeJobs++;
        }
      }

      // 2. حساب أنواع الصور: count() لكل نوع (قراءة رخيصة) بدل تحميل كل المعرض
      final gallery = FirebaseFirestore.instance.collection('gallery_images');
      final categories = _categoryCounts.keys.toList();
      final counts = await Future.wait([
        for (final cat in categories)
          gallery.where('category', isEqualTo: cat).count().get(),
        // تسمية قديمة كانت بتتوحّد مع "بلتكانة"
        gallery.where('category', isEqualTo: 'بلتكانات').count().get(),
      ]);
      for (var i = 0; i < categories.length; i++) {
        _categoryCounts[categories[i]] = counts[i].count ?? 0;
      }
      _categoryCounts['بلتكانة'] =
          (_categoryCounts['بلتكانة'] ?? 0) + (counts.last.count ?? 0);

      if (!mounted) return;
      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Error calculating stats: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          "تحليل البيانات",
          style: TextStyle(fontWeight: FontWeight.w900, color: AdminLux.text),
        ),
        backgroundColor: _panel,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AdminLux.text,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Responsive.center(
        _isLoading
            ? Center(child: CircularProgressIndicator(color: _gold))
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. كروت الملخص
                    Row(
                      children: [
                        _buildStatCard(
                          "إجمالي العملاء",
                          _ar(_totalClients),
                          _gold,
                          Icons.groups_rounded,
                        ),
                        const SizedBox(width: 10),
                        _buildStatCard(
                          "شغل جاري",
                          _ar(_activeJobs),
                          AdminLux.sky,
                          Icons.engineering_rounded,
                        ),
                        const SizedBox(width: 10),
                        _buildStatCard(
                          "الأرشيف",
                          _ar(_archivedJobs),
                          _muted,
                          Icons.inventory_2_rounded,
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // 2. مراحل الشغل
                    _sectionTitle(
                      "مراحل الشغل",
                      Icons.local_fire_department_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildStageBar(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final s in WorkStage.all)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: s == WorkStage.cancelled ? 0 : 6,
                              ),
                              child: _buildStageCard(s),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // 3. توزيع أنواع الشغل
                    _sectionTitle(
                      "توزيع أنواع الشغل (المعرض)",
                      Icons.donut_large_rounded,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _line),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 220,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 4, // مسافة بين القطع
                                centerSpaceRadius: 42, // خرم في النص (Donut)
                                sections: _getSections(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 16,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: _categoryCounts.entries.map((entry) {
                              return _buildLegendItem(
                                '${entry.key} (${_ar(entry.value)})',
                                _getColorForCategory(entry.key),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // --- Widgets ---

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Icon(icon, size: 18, color: _gold),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            color: AdminLux.text,
            fontSize: 15.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // كارت الرقم
  Widget _buildStatCard(
    String title,
    String count,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              count,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: AdminLux.text,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(title, style: TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
      ),
    );
  }

  // شريط واحد بنسب المراحل
  Widget _buildStageBar() {
    final total = _stageCounts.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            for (final s in WorkStage.all)
              if ((_stageCounts[s] ?? 0) > 0)
                Expanded(
                  flex: _stageCounts[s]!,
                  child: Container(color: _stageColors[s]),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageCard(int stage) {
    final color = _stageColors[stage]!;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.10), _panel),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.65), width: 1.3),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.28), blurRadius: 12),
        ],
      ),
      child: Column(
        children: [
          Text(
            _ar(_stageCounts[stage]),
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            WorkStage.shortLabels[stage] ?? '',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AdminLux.textSoft,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // مفتاح الألوان
  Widget _buildLegendItem(String title, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(title, style: TextStyle(color: AdminLux.text, fontSize: 12.5)),
      ],
    );
  }

  // تجهيز داتا الرسمة
  List<PieChartSectionData> _getSections() {
    return _categoryCounts.entries
        .map((entry) {
          // لو مفيش داتا خالص منعملش قسم فاضي
          if (entry.value == 0) return null;

          return PieChartSectionData(
            color: _getColorForCategory(entry.key),
            value: entry.value.toDouble(),
            title: _ar(entry.value), // الرقم يظهر جوه
            radius: 52,
            titleStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _bg,
            ),
          );
        })
        .whereType<PieChartSectionData>()
        .toList(); // تصفية الـ null
  }

  // ألوان الأقسام (ألوان واضحة على الخلفية الغامقة)
  Color _getColorForCategory(String key) {
    switch (key) {
      case "ويفي":
        return _gold;
      case "بلتكانة":
        return AdminLux.sky;
      case "مواسير":
        return AdminLux.violet;
      case "حلقات كبس":
        return const Color(0xFFFB7185);
      case "إكسسوارات":
        return AdminLux.green;
      default:
        return _muted;
    }
  }
}
