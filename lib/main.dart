// Lab F7: Ghi chú CRUD với sqflite + shared_preferences
import 'package:flutter/material.dart';

import 'data/cai_dat.dart';
import 'data/csdl.dart';
import 'models/ghi_chu.dart';

const String mssv = '231A290086';

Future<void> main() async {
  // BẮT BUỘC khi main là async và có gọi plugin (shared_preferences, sqflite)
  // trước runApp. Thiếu dòng này app crash ngay khi khởi động.
  WidgetsFlutterBinding.ensureInitialized();
  await CaiDat.instance.khoiTao();
  await CaiDat.instance.tangSoLanMo();
  runApp(const UngDungGhiChu());
}

class UngDungGhiChu extends StatefulWidget {
  const UngDungGhiChu({super.key});

  @override
  State<UngDungGhiChu> createState() => _UngDungGhiChuState();
}

class _UngDungGhiChuState extends State<UngDungGhiChu> {
  bool _toi = CaiDat.instance.cheDoToi;

  void _doiCheDo(bool v) {
    setState(() => _toi = v);
    CaiDat.instance.datCheDoToi(v); // ghi xuống đĩa, không cần chờ
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'F7 Ghi chú – $mssv',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1C5D99),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1C5D99),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: _toi ? ThemeMode.dark : ThemeMode.light,
      home: ManDanhSach(toi: _toi, onDoiCheDo: _doiCheDo),
    );
  }
}

// =====================================================================
// Màn hình danh sách
// =====================================================================
enum _HanhDong { xoaHet }

class ManDanhSach extends StatefulWidget {
  final bool toi;
  final ValueChanged<bool> onDoiCheDo;

  const ManDanhSach({super.key, required this.toi, required this.onDoiCheDo});

  @override
  State<ManDanhSach> createState() => _ManDanhSachState();
}

class _ManDanhSachState extends State<ManDanhSach> {
  final _db = Csdl.instance;
  final _timCtl = TextEditingController();
  String _tuKhoa = '';
  KieuSapXep _sapXep = CaiDat.instance.sapXep;

  // Giữ Future trong biến state thay vì gọi thẳng trong build().
  // Gọi trong build() thì mỗi lần vẽ lại là một lần truy vấn CSDL mới —
  // danh sách nhấp nháy và máy chạy nóng.
  late Future<List<GhiChu>> _tuongLai;

  @override
  void initState() {
    super.initState();
    // Gán thẳng, KHÔNG gọi setState ở đây: build() chưa chạy lần nào
    // nên không có gì để vẽ lại.
    _tuongLai = _truyVan();
  }

  Future<List<GhiChu>> _truyVan() => _db.danhSach(
        tuKhoa: _tuKhoa,
        theoTieuDe: _sapXep == KieuSapXep.tieuDe,
      );

  void _napLai() => setState(() => _tuongLai = _truyVan());

  @override
  void dispose() {
    _timCtl.dispose(); // không dispose là rò rỉ bộ nhớ
    super.dispose();
  }

  // --------------------------------------------------------- thao tác ---
  Future<void> _moSoan({GhiChu? ghiChu}) async {
    final ketQua = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ManSoan(ghiChu: ghiChu)),
    );
    // Sau await, widget có thể đã bị gỡ khỏi cây — phải kiểm tra mounted
    // trước khi dùng context hay gọi setState.
    if (!mounted) return;
    if (ketQua == true) _napLai();
  }

  Future<void> _xoa(GhiChu gc) async {
    await _db.xoa(gc.id!);
    if (!mounted) return;
    _napLai();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã xóa "${gc.tieuDe}"'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () async {
              // Chèn LẠI vào CSDL — dòng đã bị xóa thật, không chỉ ẩn đi.
              // KHÔNG dùng gc.copyWith(id: null): copyWith cài bằng
              // `id ?? this.id` nên truyền null là giữ nguyên id cũ.
              // Muốn bỏ id thì dựng đối tượng mới.
              await _db.them(
                GhiChu(
                  tieuDe: gc.tieuDe,
                  noiDung: gc.noiDung,
                  ghim: gc.ghim,
                  capNhatLuc: gc.capNhatLuc,
                ),
              );
              if (mounted) _napLai();
            },
          ),
        ),
      );
  }

  Future<void> _doiGhim(GhiChu gc) async {
    await _db.doiGhim(gc.id!, !gc.ghim);
    if (mounted) _napLai();
  }

  Future<void> _hoiXoaHet() async {
    final dongY = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa toàn bộ?'),
        content: const Text('Thao tác này không hoàn tác được.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa hết'),
          ),
        ],
      ),
    );
    // showDialog trả về null khi người dùng bấm ra ngoài — coi như "không".
    if (dongY != true) return;
    final n = await _db.xoaHet();
    if (!mounted) return;
    _napLai();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Đã xóa $n ghi chú')));
  }

  void _doiSapXep(KieuSapXep v) {
    if (v == _sapXep) return;
    CaiDat.instance.datSapXep(v); // ghi xuống đĩa, lần mở sau vẫn nhớ
    setState(() {
      _sapXep = v;
      _tuongLai = _truyVan(); // đổi kiểu sắp xếp và truy vấn lại trong MỘT lần
    });
  }

  void _xuLyHanhDong(_HanhDong h) {
    switch (h) {
      case _HanhDong.xoaHet:
        _hoiXoaHet();
        break;
    }
  }

  // ------------------------------------------------------------- build ---
  @override
  Widget build(BuildContext context) {
    final mau = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ghi chú'),
            Text(
              'MSSV: $mssv',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.toi ? 'Chế độ sáng' : 'Chế độ tối',
            icon: Icon(widget.toi ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onDoiCheDo(!widget.toi),
          ),
          PopupMenuButton<KieuSapXep>(
            tooltip: 'Sắp xếp',
            icon: const Icon(Icons.sort),
            initialValue: _sapXep,
            onSelected: _doiSapXep,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: KieuSapXep.moiNhat,
                child: Text('Mới nhất trước'),
              ),
              PopupMenuItem(
                value: KieuSapXep.tieuDe,
                child: Text('Theo tiêu đề A→Z'),
              ),
            ],
          ),
          PopupMenuButton<_HanhDong>(
            tooltip: 'Tùy chọn khác',
            onSelected: _xuLyHanhDong,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _HanhDong.xoaHet,
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Xóa tất cả'),
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SearchBar(
              controller: _timCtl,
              hintText: 'Tìm trong tiêu đề và nội dung…',
              leading: const Icon(Icons.search),
              trailing: [
                if (_tuKhoa.isNotEmpty)
                  IconButton(
                    tooltip: 'Xóa từ khóa',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _timCtl.clear();
                      _tuKhoa = '';
                      _napLai();
                    },
                  ),
              ],
              onChanged: (v) {
                _tuKhoa = v;
                _napLai();
              },
            ),
          ),
        ),
      ),
      // FutureBuilder tự vẽ lại khi Future hoàn tất.
      // Luôn xử lý ĐỦ bốn trạng thái: đang chờ, lỗi, rỗng, có dữ liệu.
      body: FutureBuilder<List<GhiChu>>(
        future: _tuongLai,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _Trong(
              icon: Icons.error_outline,
              chu: 'Lỗi đọc cơ sở dữ liệu:\n${snap.error}',
              hanhDong: FilledButton.tonalIcon(
                onPressed: _napLai,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            );
          }
          final ds = snap.data ?? const <GhiChu>[];
          if (ds.isEmpty) {
            return _Trong(
              icon: _tuKhoa.isEmpty ? Icons.note_add_outlined : Icons.search_off,
              chu: _tuKhoa.isEmpty
                  ? 'Chưa có ghi chú nào.\nBấm nút + để tạo.'
                  : 'Không tìm thấy ghi chú nào khớp "$_tuKhoa".',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: ds.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final gc = ds[i];
              return Dismissible(
                // key BẮT BUỘC và phải DUY NHẤT, gắn với DỮ LIỆU (id bản ghi),
                // không dùng chỉ số i — nếu không Flutter xóa nhầm dòng.
                key: ValueKey(gc.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: mau.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(Icons.delete, color: mau.onError),
                ),
                onDismissed: (_) => _xoa(gc),
                child: ListTile(
                  leading: IconButton(
                    tooltip: gc.ghim ? 'Bỏ ghim' : 'Ghim lên đầu',
                    icon: Icon(
                      gc.ghim ? Icons.push_pin : Icons.push_pin_outlined,
                      color: gc.ghim ? mau.primary : null,
                    ),
                    onPressed: () => _doiGhim(gc),
                  ),
                  title: Text(
                    gc.tieuDe,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    gc.noiDung.isEmpty ? '(trống)' : gc.noiDung,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    gc.thoiGianNgan,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  onTap: () => _moSoan(ghiChu: gc),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _moSoan(),
        icon: const Icon(Icons.add),
        label: const Text('Ghi chú mới'),
      ),
    );
  }
}

class _Trong extends StatelessWidget {
  final IconData icon;
  final String chu;
  final Widget? hanhDong;

  const _Trong({required this.icon, required this.chu, this.hanhDong});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).disabledColor),
            const SizedBox(height: 12),
            Text(chu, textAlign: TextAlign.center),
            if (hanhDong != null) ...[
              const SizedBox(height: 16),
              hanhDong!,
            ],
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Màn hình soạn / sửa
// =====================================================================
class ManSoan extends StatefulWidget {
  /// null = tạo mới
  final GhiChu? ghiChu;

  const ManSoan({super.key, this.ghiChu});

  @override
  State<ManSoan> createState() => _ManSoanState();
}

class _ManSoanState extends State<ManSoan> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tieuDeCtl;
  late final TextEditingController _noiDungCtl;
  bool _dangLuu = false;

  bool get _laSua => widget.ghiChu != null;

  @override
  void initState() {
    super.initState();
    _tieuDeCtl = TextEditingController(text: widget.ghiChu?.tieuDe ?? '');
    _noiDungCtl = TextEditingController(text: widget.ghiChu?.noiDung ?? '');
  }

  @override
  void dispose() {
    _tieuDeCtl.dispose();
    _noiDungCtl.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (_dangLuu) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _dangLuu = true);
    final bayGio = DateTime.now();
    final db = Csdl.instance;
    final tieuDe = _tieuDeCtl.text.trim();
    final noiDung = _noiDungCtl.text.trim();
    try {
      if (_laSua) {
        await db.capNhat(
          widget.ghiChu!.copyWith(
            tieuDe: tieuDe,
            noiDung: noiDung,
            capNhatLuc: bayGio,
          ),
        );
      } else {
        await db.them(
          GhiChu(
            tieuDe: tieuDe,
            noiDung: noiDung,
            capNhatLuc: bayGio,
          ),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true); // true = đã lưu, màn trước nạp lại
    } catch (e) {
      if (!mounted) return;
      setState(() => _dangLuu = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Không lưu được: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_laSua ? 'Sửa ghi chú' : 'Ghi chú mới'),
        actions: [
          IconButton(
            tooltip: 'Lưu',
            icon: const Icon(Icons.check),
            onPressed: _dangLuu ? null : _luu,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tieuDeCtl,
              autofocus: !_laSua,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề *',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Chưa nhập tiêu đề';
                if (v.trim().length > 80) return 'Tiêu đề tối đa 80 ký tự';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noiDungCtl,
              minLines: 8,
              maxLines: 20,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nội dung',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _dangLuu ? null : _luu,
              icon: const Icon(Icons.save),
              label: Text(_laSua ? 'Cập nhật' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}
