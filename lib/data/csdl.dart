// Lớp truy cập dữ liệu — tương đương DbHelper + DAO của Lab A12/A13 gộp lại.
// Đây là NƠI DUY NHẤT trong app có câu lệnh SQL.
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/ghi_chu.dart';

class Csdl {
  // Singleton: cả app chỉ mở MỘT kết nối tới tệp .db.
  // Mở nhiều kết nối tới cùng một tệp SQLite là cách chắc chắn để gặp
  // lỗi "database is locked".
  Csdl._tao();
  static final Csdl instance = Csdl._tao();

  static const String _tenTep = 'ghi_chu.db';
  static const int _phienBan = 2;
  static const String bang = 'ghi_chu';
  static const String cId = 'id';
  static const String cTieuDe = 'tieu_de';
  static const String cNoiDung = 'noi_dung';
  static const String cGhim = 'ghim';
  static const String cCapNhat = 'cap_nhat_luc';

  Database? _db;

  /// Mở CSDL nếu chưa mở. Mọi hàm bên dưới đều bắt đầu bằng `await _moDb()`.
  Future<Database> _moDb() async {
    if (_db != null) return _db!;
    // getDatabasesPath() trả về thư mục riêng của app trên từng hệ điều hành.
    // p.join ghép đường dẫn đúng kiểu cho Android, iOS lẫn desktop.
    final duongDan = p.join(await getDatabasesPath(), _tenTep);
    _db = await openDatabase(
      duongDan,
      version: _phienBan,
      onCreate: _taoBang,
      onUpgrade: _nangCap,
      // Bật khóa ngoại — mặc định SQLite TẮT.
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _db!;
  }

  Future<void> _taoBang(Database db, int phienBan) async {
    await db.execute('''
CREATE TABLE $bang (
  $cId INTEGER PRIMARY KEY AUTOINCREMENT,
  $cTieuDe TEXT NOT NULL,
  $cNoiDung TEXT NOT NULL DEFAULT '',
  $cGhim INTEGER NOT NULL DEFAULT 0,
  $cCapNhat INTEGER NOT NULL
)
''');
    // Chỉ mục giúp câu ORDER BY chạy nhanh khi bảng lớn.
    await db.execute('CREATE INDEX idx_cap_nhat ON $bang($cCapNhat DESC)');
    await _themMau(db);
  }

  /// Chạy khi người dùng đã có bản cũ và _phienBan vừa tăng.
  /// Dùng ALTER TABLE để GIỮ dữ liệu, không xóa bảng.
  Future<void> _nangCap(Database db, int cu, int moi) async {
    if (cu < 2) {
      await db.execute(
        'ALTER TABLE $bang ADD COLUMN $cGhim INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _themMau(Database db) async {
    final gio = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch(); // gộp nhiều lệnh thành một lượt ghi
    batch.insert(bang, {
      cTieuDe: 'Chào mừng',
      cNoiDung: 'Vuốt sang trái để xóa. Bấm vào ghi chú để sửa.',
      cGhim: 1,
      cCapNhat: gio,
    });
    batch.insert(bang, {
      cTieuDe: 'Mẹo nhỏ',
      cNoiDung: 'Dùng ô tìm kiếm ở trên để lọc theo tiêu đề hoặc nội dung.',
      cGhim: 0,
      cCapNhat: gio - 60000,
    });
    await batch.commit(noResult: true);
  }

  /// Câu điều kiện LIKE dùng chung cho danh sách và đếm.
  /// Giá trị `%từ khóa%` luôn nằm trong THAM SỐ, không nối vào câu SQL.
  ({String? dieuKien, List<Object?>? thamSo}) _locTheoTuKhoa(String tuKhoa) {
    if (tuKhoa.trim().isEmpty) return (dieuKien: null, thamSo: null);
    final mau = '%${tuKhoa.trim()}%';
    return (
      dieuKien: '$cTieuDe LIKE ? OR $cNoiDung LIKE ?',
      thamSo: [mau, mau],
    );
  }

  // ------------------------------------------------------------ CREATE ---
  /// Trả về id mà SQLite vừa cấp.
  Future<int> them(GhiChu gc) async {
    final db = await _moDb();
    return db.insert(bang, gc.toMap());
  }

  // -------------------------------------------------------------- READ ---
  /// [tuKhoa] rỗng = lấy tất cả.
  /// Ghi chú được ghim luôn nằm trên đầu, sau đó mới tới tiêu chí sắp xếp.
  ///
  /// [theoTieuDe] = true thì sắp theo bảng chữ cái, ngược lại theo thời gian.
  /// Chuỗi dùng cho orderBy do CHÍNH TA viết (danh sách trắng), không bao giờ
  /// lấy từ người dùng — dấu ? của SQL chỉ thay được giá trị, không thay tên cột.
  Future<List<GhiChu>> danhSach({
    String tuKhoa = '',
    bool theoTieuDe = false,
  }) async {
    final db = await _moDb();
    final loc = _locTheoTuKhoa(tuKhoa);
    final rows = await db.query(
      bang,
      where: loc.dieuKien,
      whereArgs: loc.thamSo,
      orderBy: theoTieuDe
          ? '$cGhim DESC, $cTieuDe COLLATE NOCASE ASC'
          : '$cGhim DESC, $cCapNhat DESC',
    );
    return rows.map(GhiChu.fromMap).toList();
  }

  /// Đếm tổng số ghi chú (hoặc số khớp từ khóa nếu có).
  Future<int> dem({String tuKhoa = ''}) async {
    final db = await _moDb();
    final loc = _locTheoTuKhoa(tuKhoa);
    // Hàm tổng hợp phải đọc qua firstIntValue, không ép kiểu thẳng.
    final kq = await db.rawQuery(
      'SELECT COUNT(*) FROM $bang'
      '${loc.dieuKien == null ? '' : ' WHERE ${loc.dieuKien}'}',
      loc.thamSo,
    );
    return Sqflite.firstIntValue(kq) ?? 0;
  }

  // ------------------------------------------------------------ UPDATE ---
  /// Trả về số dòng bị ảnh hưởng. 0 nghĩa là không tìm thấy id.
  Future<int> capNhat(GhiChu gc) async {
    if (gc.id == null) {
      throw ArgumentError(
        'Ghi chú chưa có id thì phải gọi them(), không phải capNhat()',
      );
    }
    final db = await _moDb();
    return db.update(
      bang,
      gc.toMap(),
      where: '$cId = ?',
      whereArgs: [gc.id],
    );
  }

  Future<int> doiGhim(int id, bool ghim) async {
    final db = await _moDb();
    return db.update(
      bang,
      {cGhim: ghim ? 1 : 0, cCapNhat: DateTime.now().millisecondsSinceEpoch},
      where: '$cId = ?',
      whereArgs: [id],
    );
  }

  // ------------------------------------------------------------ DELETE ---
  Future<int> xoa(int id) async {
    final db = await _moDb();
    return db.delete(bang, where: '$cId = ?', whereArgs: [id]);
  }

  /// Xóa hết trong MỘT giao dịch.
  Future<int> xoaHet() async {
    final db = await _moDb();
    late int n;
    await db.transaction((txn) async {
      n = await txn.delete(bang);
    });
    return n;
  }

  Future<void> dong() async {
    await _db?.close();
    _db = null;
  }
}
