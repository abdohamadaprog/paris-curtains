import 'package:flutter_test/flutter_test.dart';
import 'package:paris_curtains/core/constants/work_stage.dart';

void main() {
  group('WorkStage.fromData', () {
    test('بيقرا work_stage لو موجود (مخطط جديد)', () {
      expect(
        WorkStage.fromData({'work_stage': 2, 'stage_schema': 2}),
        WorkStage.preparing,
      );
      expect(
        WorkStage.fromData({'work_stage': 3, 'stage_schema': 2}),
        WorkStage.sewn,
      );
      expect(
        WorkStage.fromData({'work_stage': 4, 'stage_schema': 2}),
        WorkStage.drilled,
      );
      expect(
        WorkStage.fromData({'work_stage': 5, 'stage_schema': 2}),
        WorkStage.done,
      );
      expect(
        WorkStage.fromData({'work_stage': 6, 'stage_schema': 2}),
        WorkStage.cancelled,
      );
    });

    test('بيحوّل المراحل القديمة (من غير stage_schema) للشكل الجديد', () {
      expect(WorkStage.fromData({'work_stage': 1}), WorkStage.started);
      expect(WorkStage.fromData({'work_stage': 2}), WorkStage.preparing);
      expect(WorkStage.fromData({'work_stage': 3}), WorkStage.drilled);
      expect(WorkStage.fromData({'work_stage': 4}), WorkStage.done);
      expect(WorkStage.fromData({'work_stage': 5}), WorkStage.cancelled);
      expect(WorkStage.fromData({'work_stage': 9}), WorkStage.cancelled);
      expect(WorkStage.fromData({'work_stage': 0}), WorkStage.started);
      expect(WorkStage.fromData({'work_stage': -3}), WorkStage.started);
    });

    test('عميل قديم من غير work_stage: تمت = ٥', () {
      expect(
        WorkStage.fromData({'installation_done': true}),
        WorkStage.done,
      );
    });

    test('عميل قديم لسه شغال = ١', () {
      expect(WorkStage.fromData({}), WorkStage.started);
      expect(
        WorkStage.fromData({'installation_done': false}),
        WorkStage.started,
      );
    });

    test('work_stage مش رقم: بيتجاهل ويرجع للقديم', () {
      expect(
        WorkStage.fromData({'work_stage': 'x', 'installation_done': true}),
        WorkStage.done,
      );
    });
  });

  group('WorkStage.updateFields', () {
    test('مراحل قبل الإنهاء: installation_done = false ومفيش وقت تنفيذ', () {
      for (final stage in [
        WorkStage.started,
        WorkStage.preparing,
        WorkStage.sewn,
        WorkStage.drilled,
      ]) {
        final fields = WorkStage.updateFields(stage);
        expect(fields['work_stage'], stage);
        expect(fields['stage_schema'], WorkStage.schemaVersion);
        expect(fields['installation_done'], false);
        expect(fields['installation_done_at'], isNull);
      }
    });

    test('المرحلة ٥ (تمت): installation_done = true ووقت التنفيذ بيتحط', () {
      final fields = WorkStage.updateFields(WorkStage.done, doneAt: 'ts');
      expect(fields['work_stage'], WorkStage.done);
      expect(fields['stage_schema'], WorkStage.schemaVersion);
      expect(fields['installation_done'], true);
      expect(fields['installation_done_at'], 'ts');
    });

    test('المرحلة ٦ (ملغي): installation_done = false وفيها وقت إلغاء', () {
      final fields = WorkStage.updateFields(WorkStage.cancelled);
      expect(fields['work_stage'], WorkStage.cancelled);
      expect(fields['stage_schema'], WorkStage.schemaVersion);
      expect(fields['installation_done'], false);
      expect(fields['installation_done_at'], isNull);
      expect(fields['cancelled_at'], isNotNull);
    });

    test('مرحلة برا المدى بتتقصّ', () {
      expect(WorkStage.updateFields(0)['work_stage'], WorkStage.started);
      expect(
        WorkStage.updateFields(9, doneAt: 'ts')['work_stage'],
        WorkStage.cancelled,
      );
    });
  });

  test('isOpen: المنتهي والملغي مش شغالين', () {
    expect(WorkStage.isOpen(WorkStage.started), isTrue);
    expect(WorkStage.isOpen(WorkStage.sewn), isTrue);
    expect(WorkStage.isOpen(WorkStage.drilled), isTrue);
    expect(WorkStage.isOpen(WorkStage.done), isFalse);
    expect(WorkStage.isOpen(WorkStage.cancelled), isFalse);
  });

  test('كل مرحلة ليها لون واسم', () {
    for (final stage in WorkStage.all) {
      expect(WorkStage.colors[stage], isNotNull);
      expect(WorkStage.labels[stage], isNotEmpty);
    }
  });
}
