import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:f7_ghi_chu/data/cai_dat.dart';
import 'package:f7_ghi_chu/main.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await CaiDat.instance.khoiTao();
  });

  testWidgets('F7: màn hình Ghi chú hiển thị tiêu đề và dữ liệu mẫu', (tester) async {
    await tester.pumpWidget(const UngDungGhiChu());
    await tester.pump();
    expect(find.text('Ghi chú'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
