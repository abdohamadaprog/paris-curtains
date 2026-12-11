import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_lux.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/digits.dart';
import '../../../core/utils/gallery_flags.dart';
import '../../../core/utils/image_url.dart';
import '../../../core/utils/responsive.dart';

class FeaturedWorksPage extends StatefulWidget {
  const FeaturedWorksPage({super.key});

  @override
  State<FeaturedWorksPage> createState() => _FeaturedWorksPageState();
}

class _FeaturedWorksPageState extends State<FeaturedWorksPage> {
  // الحد الأقصى لعدد صور الرئيسية — بيتحفظ في public_config/home
  // (4 : 60) وبيتقرأ في الرئيسية عند كل فتح.
  int _maxLimit = 25;
  static Color get _gold => AdminLux.gold;

  @override
  void initState() {
    super.initState();
    _loadLimit();
  }

  Future<void> _loadLimit() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('public_config')
          .doc('home')
          .get();
      final raw = snap.data()?['featured_count'];
      if (raw is num && mounted) {
        setState(() => _maxLimit = raw.toInt().clamp(4, 60));
      }
    } catch (_) {
      // مفيش إعداد محفوظ — نكمل بالافتراضي.
    }
  }

  Future<void> _setLimit(int value) async {
    final next = value.clamp(4, 60);
    setState(() => _maxLimit = next);
    try {
      await FirebaseFirestore.instance
          .collection('public_config')
          .doc('home')
          .set({
            'featured_count': next,
            'updated_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذّر حفظ العدد. اتأكد من نشر قواعد Firestore.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _toggleFeatured(
    DocumentSnapshot doc,
    bool currentVal,
    int totalFeatured,
  ) async {
    if (!currentVal && totalFeatured >= _maxLimit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'وصلت للحد الأقصى ($_maxLimit صورة). زوّد العدد من الشريط اللي فوق أو ألغِ تحديد صورة قديمة.',
          ),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    await doc.reference.update({
      'is_featured': !currentVal,
      'featured_at': !currentVal ? FieldValue.serverTimestamp() : null,
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // يعيد البناء عند تغيير الثيم
    return Scaffold(
      backgroundColor: AdminLux.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'تحديد صور الصفحة الرئيسية',
          style: TextStyle(
            fontFamily: 'Aref Ruqaa',
            color: AppColors.lightGold,
            fontSize: 20,
          ),
        ),
      ),
      body: Responsive.center(
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('gallery_images')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(child: CircularProgressIndicator(color: _gold));
            }

            // الصور المخفية أو اللي في السلة مش بتنفع تتحط في الرئيسية.
            final docs = snapshot.data!.docs
                .where((d) => galleryIsVisible(d.data()))
                .toList();
            final featuredCount = docs
                .where((d) => d.data()['is_featured'] == true)
                .length;

            return Column(
              children: [
                // شريط العداد والتنبيه
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _gold.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المحدد للرئيسية: ${toArabicDigits('$featuredCount')} من ${toArabicDigits('$_maxLimit')} صورة',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AdminLux.text,
                              fontSize: 13,
                            ),
                          ),
                          Icon(
                            featuredCount >= _maxLimit
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            color: featuredCount >= _maxLimit
                                ? Colors.greenAccent
                                : _gold,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'عدد صور الرئيسية',
                              style: TextStyle(
                                color: AdminLux.text.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'أقل',
                            onPressed: _maxLimit <= 4
                                ? null
                                : () => _setLimit(_maxLimit - 1),
                            icon: Icon(
                              Icons.remove_circle_outline,
                              color: _gold,
                              size: 20,
                            ),
                          ),
                          Text(
                            toArabicDigits('$_maxLimit'),
                            style: TextStyle(
                              color: AdminLux.text,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'أكتر',
                            onPressed: _maxLimit >= 60
                                ? null
                                : () => _setLimit(_maxLimit + 1),
                            icon: Icon(
                              Icons.add_circle_outline,
                              color: _gold,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // شبكة اختيار وتحديد الصور
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Responsive.gridCount(
                        context,
                        phone: 3,
                        tablet: 4,
                        desktop: 5,
                      ),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();
                      final url = ImageUrl.thumbnail(data['url'].toString());
                      final isFeatured = data['is_featured'] == true;

                      return GestureDetector(
                        onTap: () =>
                            _toggleFeatured(doc, isFeatured, featuredCount),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(url, fit: BoxFit.cover),
                            ),
                            // علامة التحديد (صح أخضر أو علامة إضافة)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isFeatured
                                      ? Colors.green
                                      : Colors.black54,
                                  border: Border.all(
                                    color: AdminLux.onAccent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  isFeatured ? Icons.check : Icons.add,
                                  color: AdminLux.onAccent,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
