import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paris_curtains/features/clients/invoice/invoice_share_card.dart';

/// اختبار شكل كارت الفاتورة: بيتأكد إن كل البيانات بتترسم من غير overflow.
void main() {
  InvoiceShareData buildData({bool withDiscount = false, bool withPayments = false}) {
    return InvoiceShareData(
      clientName: 'أ/ محمد عبد الرحمن السيد',
      phone: '٠١٠٢٧٨٦٧٤٦٣',
      address: 'مدينة نصر — القاهرة',
      number: 'PC-261115-A7K2',
      date: '١٥/١١/٢٠٢٦',
      statusLabel: withPayments ? 'دفع جزئي' : 'لم يُدفع بعد',
      stageLabel: 'جاري التحضير',
      sections: const [
        ShareSection(
          title: 'ستائر الشقة',
          total: '8,420',
          lines: [
            ShareLine(
              label: 'قماش قطيفة ثقيل — صالة',
              detail: '21 متر × 75 ج',
              qty: '21 متر',
              price: '75 ج',
              total: '1,575 ج',
            ),
            ShareLine(
              label: 'قماش كتان خفيف — غرفة نوم',
              detail: '14 متر × 55 ج',
              qty: '14 متر',
              price: '55 ج',
              total: '770 ج',
            ),
            ShareLine(
              label: 'بلاك أوت',
              detail: '8 متر × 95 ج',
              qty: '8 متر',
              price: '95 ج',
              total: '760 ج',
              note: 'استثناء بلاك أوت بسعر خاص',
            ),
          ],
        ),
        ShareSection(
          title: 'ستائر البلكونة',
          total: '3,190',
          lines: [
            ShareLine(
              label: 'قماش دك بلكونة',
              detail: '18 متر × 65 ج',
              qty: '18 متر',
              price: '65 ج',
              total: '1,170 ج',
            ),
            ShareLine(
              label: 'مصنعية تركيب',
              detail: '4 وحدة × 100 ج',
              qty: '4 وحدة',
              price: '100 ج',
              total: '400 ج',
            ),
          ],
        ),
      ],
      subtotal: withDiscount ? '11,610' : null,
      discount: withDiscount ? '500' : null,
      discountNote: withDiscount ? 'خصم عميل قديم' : '',
      total: withDiscount ? '11,110' : '10,880',
      paid: withPayments ? '4,000' : '0',
      remaining: withPayments ? '7,110' : '10,880',
      owes: true,
      payments: withPayments
          ? const [
              SharePayment(date: '١٠/١١/٢٠٢٦', amount: '2,500', note: 'عربون'),
              SharePayment(date: '١٤/١١/٢٠٢٦', amount: '1,500', note: 'دفعة تانية'),
            ]
          : const [],
    );
  }

  Future<void> pumpCard(WidgetTester tester, InvoiceShareData data) async {
    tester.view.physicalSize = const Size(900, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: InvoiceShareCard(data: data)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('بيانات العميل والبنود والإجمالي ظاهرة كلها', (tester) async {
    await pumpCard(tester, buildData(withDiscount: true, withPayments: true));

    expect(tester.takeException(), isNull);
    expect(find.text('أ/ محمد عبد الرحمن السيد'), findsOneWidget);
    expect(find.text('PC-261115-A7K2'), findsOneWidget);
    expect(find.text('دفع جزئي'), findsOneWidget);
    expect(find.text('جاري التحضير'), findsOneWidget);
    expect(find.text('قماش قطيفة ثقيل — صالة'), findsOneWidget);
    expect(find.text('استثناء بلاك أوت بسعر خاص'), findsOneWidget);
    expect(find.text('خصم (خصم عميل قديم)'), findsOneWidget);
    expect(find.text('4,000 ج'), findsOneWidget);
    expect(find.text('7,110 ج'), findsOneWidget);
    expect(find.text('سجل الدفعات'), findsOneWidget);
    expect(find.text('عربون'), findsNothing); // مدموج مع التاريخ
  });

  testWidgets('فاتورة بسيطة من غير خصم ولا دفعات', (tester) async {
    await pumpCard(tester, buildData());

    expect(tester.takeException(), isNull);
    expect(find.text('لم يُدفع بعد'), findsOneWidget);
    expect(find.text('المتبقي'), findsOneWidget);
    expect(find.text('سجل الدفعات'), findsNothing);
  });
}
