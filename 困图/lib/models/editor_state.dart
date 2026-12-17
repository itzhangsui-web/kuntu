import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../core/face_detector.dart';
import '../core/filter_presets.dart';
import '../core/id_photo.dart';
import '../core/image_engine.dart';
import '../core/overlay_compositor.dart';

/// 贴纸/文字图层。
class OverlayLayer {
  final String id;
  final String text; // 文字内容，或贴纸 emoji
  final bool isText;
  final double x; // 归一化 0..1（相对图片中心）
  final double y;
  final double scale;
  final double rotation;
  final int colorValue; // ARGB
  final String fontFamily;

  const OverlayLayer({
    required this.id,
    required this.text,
    required this.isText,
    required this.x,
    required this.y,
    this.scale = 1,
    this.rotation = 0,
    this.colorValue = 0xFFFFFFFF,
    this.fontFamily = 'default',
  });

  OverlayLayer copyWith({
    String? text,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? colorValue,
  }) {
    return OverlayLayer(
      id: id,
      text: text ?? this.text,
      isText: isText,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      colorValue: colorValue ?? this.colorValue,
      fontFamily: fontFamily,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'isText': isText,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'color': colorValue,
        'font': fontFamily,
      };

  factory OverlayLayer.fromJson(Map<String, dynamic> m) => OverlayLayer(
        id: m['id'] as String,
        text: m['text'] as String,
        isText: m['isText'] as bool,
        x: (m['x'] as num).toDouble(),
        y: (m['y'] as num).toDouble(),
        scale: (m['scale'] as num?)?.toDouble() ?? 1,
        rotation: (m['rotation'] as num?)?.toDouble() ?? 0,
        colorValue: (m['color'] as num?)?.toInt() ?? 0xFFFFFFFF,
        fontFamily: m['font'] as String? ?? 'default',
      );
}

/// 编辑状态。预览基于缩略图实时计算，导出时对原图执行同一管线。
class EditorState extends ChangeNotifier {
  Uint8List? _originalBytes;
  img.Image? _originalFull;
  img.Image? _previewBase; // 缩略图基线（裁剪后）
  img.Image? _result; // 当前预览结果
  FacePoints? _face;

  AdjustParams _adjust = const AdjustParams();
  BeautyParams _beauty = const BeautyParams();
  String _filterId = 'none';
  int _rotation = 0; // 0/90/180/270
  double _cropFactor = 1; // 裁剪缩放，1=不裁
  double _stretch = 0; // 增身高/长腿 0..100
  String? _idSpecId; // 证件照规格
  String? _idBgId; // 证件照底色
  bool _idLayout = false; // 导出时排版成 6 寸相纸
  final List<OverlayLayer> _layers = [];
  final List<math.Point<double>> _erasePoints = [];

  bool _busy = false;
  String? _error;
  String? _imagePath;

  // 撤销/重做：保存参数快照
  final List<_Snapshot> _undo = [];
  final List<_Snapshot> _redo = [];

  Uint8List? get originalBytes => _originalBytes;
  img.Image? get result => _result;
  FacePoints? get face => _face;
  AdjustParams get adjust => _adjust;
  BeautyParams get beauty => _beauty;
  String get filterId => _filterId;
  int get rotation => _rotation;
  double get stretch => _stretch;
  String? get idSpecId => _idSpecId;
  String? get idBgId => _idBgId;
  bool get idLayout => _idLayout;
  List<OverlayLayer> get layers => List.unmodifiable(_layers);
  List<math.Point<double>> get erasePoints => List.unmodifiable(_erasePoints);
  bool get busy => _busy;
  String? get error => _error;
  String? get imagePath => _imagePath;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  Future<void> load(Uint8List bytes, {String? path}) async {
    _busy = true;
    _error = null;
    _notify();
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw Exception('图片解码失败');
      _originalBytes = bytes;
      _originalFull = decoded;
      _imagePath = path;
      _previewBase = ImageEngine.thumbnail(decoded);
      _resetParams();
      await _detectFace();
      await _recompute();
    } catch (e) {
      _error = e.toString();
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _resetParams() {
    _adjust = const AdjustParams();
    _beauty = const BeautyParams();
    _filterId = 'none';
    _rotation = 0;
    _cropFactor = 1;
    _stretch = 0;
    _idSpecId = null;
    _idBgId = null;
    _idLayout = false;
    _layers.clear();
    _erasePoints.clear();
    _undo.clear();
    _redo.clear();
  }

  Future<void> _detectFace() async {
    try {
      final base = _previewBase!;
      final raw = base.getBytes(order: img.ChannelOrder.bgra, alpha: 255);
      final service = FaceDetectorService();
      _face = await service.detect(raw, base.width, base.height);
      service.dispose();
    } catch (_) {
      _face = null;
    }
  }

  /// 参数变更前调用，保存快照以便撤销。
  void _pushUndo() {
    _undo.add(_snapshot());
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_snapshot());
    _applySnapshot(_undo.removeLast());
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_snapshot());
    _applySnapshot(_redo.removeLast());
  }

  _Snapshot _snapshot() => _Snapshot(
        adjust: _adjust,
        beauty: _beauty,
        filterId: _filterId,
        rotation: _rotation,
        cropFactor: _cropFactor,
        stretch: _stretch,
        idSpecId: _idSpecId,
        idBgId: _idBgId,
        idLayout: _idLayout,
        layers: List<OverlayLayer>.from(_layers),
        erasePoints: List<math.Point<double>>.from(_erasePoints),
      );

  void _applySnapshot(_Snapshot s) {
    _adjust = s.adjust;
    _beauty = s.beauty;
    _filterId = s.filterId;
    _rotation = s.rotation;
    _cropFactor = s.cropFactor;
    _stretch = s.stretch;
    _idSpecId = s.idSpecId;
    _idBgId = s.idBgId;
    _idLayout = s.idLayout;
    _layers
      ..clear()
      ..addAll(s.layers);
    _erasePoints
      ..clear()
      ..addAll(s.erasePoints);
    _recompute();
  }

  Future<void> setAdjust(AdjustParams p) async {
    _pushUndo();
    _adjust = p;
    await _recompute();
  }

  Future<void> setBeauty(BeautyParams p) async {
    _pushUndo();
    _beauty = p;
    await _recompute();
  }

  Future<void> setFilter(String id) async {
    _pushUndo();
    _filterId = id;
    await _recompute();
  }

  Future<void> rotate() async {
    _pushUndo();
    _rotation = (_rotation + 90) % 360;
    await _recompute();
  }

  Future<void> setCrop(double factor) async {
    _cropFactor = factor.clamp(0.4, 1.0);
    await _recompute();
  }

  void commitCrop() => _pushUndo();

  void addLayer(OverlayLayer layer) {
    _pushUndo();
    _layers.add(layer);
    _notify();
  }

  void updateLayer(String id, OverlayLayer updated) {
    final i = _layers.indexWhere((l) => l.id == id);
    if (i < 0) return;
    _pushUndo();
    _layers[i] = updated;
    _notify();
  }

  void removeLayer(String id) {
    _pushUndo();
    _layers.removeWhere((l) => l.id == id);
    _notify();
  }

  Future<void> addErase(math.Point<double> p, {double radius = 18}) async {
    _pushUndo();
    _erasePoints.add(p);
    await _recompute();
  }

  /// 一键美颜：设置一组均衡参数。
  Future<void> applyOneTapBeauty() async {
    _pushUndo();
    _beauty = const BeautyParams(
      smooth: 55,
      whiten: 35,
      ruddy: 20,
      thinFace: 25,
      eyeEnlarge: 20,
    );
    _adjust = const AdjustParams(brightness: 4, contrast: 6, saturation: 8);
    await _recompute();
  }

  /// 旅行照一键美化：提亮 + 通透滤镜 + 轻锐化。
  Future<void> applyTravelEnhance() async {
    _pushUndo();
    _adjust = const AdjustParams(
      brightness: 5,
      contrast: 8,
      saturation: 14,
      shadows: 10,
      highlights: -4,
      sharpness: 12,
    );
    _filterId = 'clear';
    await _recompute();
  }

  /// 增身高 / 长腿。
  Future<void> setStretch(double v) async {
    _pushUndo();
    _stretch = v.clamp(0.0, 100.0);
    await _recompute();
  }

  /// 证件照规格（null = 不裁剪）。
  Future<void> setIdSpec(String? id) async {
    _pushUndo();
    _idSpecId = id;
    await _recompute();
  }

  /// 证件照底色（null = 不换底）。
  Future<void> setIdBackground(String? id) async {
    _pushUndo();
    _idBgId = id;
    await _recompute();
  }

  /// 是否导出 6 寸排版相纸。
  void setIdLayout(bool v) {
    _pushUndo();
    _idLayout = v;
    _notify();
  }

  /// 重算预览。
  Future<void> _recompute() async {
    if (_previewBase == null) return;
    _busy = true;
    _notify();
    try {
      final spec = findIdSpec(_idSpecId);
      final bg = findIdBackground(_idBgId);
      var result = await compute<_RenderArgs, img.Image>(_render, _RenderArgs(
        bytes: img.encodeJpg(_previewBase!),
        adjust: _adjust,
        beauty: _beauty,
        filterId: _filterId,
        rotation: _rotation,
        cropFactor: _cropFactor,
        stretch: _stretch,
        aspect: spec?.aspect,
        erasePoints: List<math.Point<double>>.from(_erasePoints),
        face: _face,
      ));
      if (bg != null) {
        final replaced = await replaceBackground(result, bg.top, bg.bottom);
        if (replaced != null) result = replaced;
      }
      _result = result;
    } catch (e) {
      _error = e.toString();
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// 导出全分辨率图像字节（含所有滤镜/调节/美颜/换底/证件照规格/排版）。
  Future<Uint8List?> export({int quality = 92}) async {
    if (_originalFull == null) return null;
    final fullFace = _face; // 关键点基于缩略图，按比例映射到原图
    try {
      final spec = findIdSpec(_idSpecId);
      final bg = findIdBackground(_idBgId);
      var out = await compute<_RenderArgs, img.Image>(_render, _RenderArgs(
        bytes: img.encodeJpg(_originalFull!, quality: 98),
        adjust: _adjust,
        beauty: _beauty,
        filterId: _filterId,
        rotation: _rotation,
        cropFactor: _cropFactor,
        stretch: _stretch,
        aspect: spec?.aspect,
        erasePoints: _erasePoints
            .map((p) => math.Point(
                  p.x * _originalFull!.width / _previewBase!.width,
                  p.y * _originalFull!.height / _previewBase!.height,
                ))
            .toList(),
        face: fullFace == null
            ? null
            : _scaleFace(fullFace, _originalFull!.width / _previewBase!.width),
      ));
      if (spec != null) out = resizeToSpec(out, spec);
      if (bg != null) {
        final replaced = await replaceBackground(out, bg.top, bg.bottom);
        if (replaced != null) out = replaced;
      }
      if (_idLayout && spec != null) {
        out = makePrintSheet(out);
        return img.encodeJpg(out, quality: quality);
      }
      final baseBytes = img.encodeJpg(out, quality: quality);

      // 把贴纸/文字图层烧录进导出图，保持与预览比例一致。
      if (_layers.isNotEmpty) {
        final composed = await compositeOverlays(
          baseBytes: baseBytes,
          layers: _layers,
          outWidth: out.width,
          outHeight: out.height,
          previewWidth: (_result?.width ?? out.width).toDouble(),
        );
        if (composed != null) return composed; // PNG，gal 按扩展名处理
      }
      return baseBytes;
    } catch (_) {
      return null;
    }
  }

  FacePoints _scaleFace(FacePoints f, double s) {
    math.Point<double>? sc(math.Point<double>? p) =>
        p == null ? null : math.Point(p.x * s, p.y * s);
    return FacePoints(
      leftEye: sc(f.leftEye),
      rightEye: sc(f.rightEye),
      leftCheek: sc(f.leftCheek),
      rightCheek: sc(f.rightCheek),
      nose: sc(f.nose),
      mouth: sc(f.mouth),
      width: f.width * s,
    );
  }

  void _notify() => notifyListeners();
}

class _Snapshot {
  final AdjustParams adjust;
  final BeautyParams beauty;
  final String filterId;
  final int rotation;
  final double cropFactor;
  final double stretch;
  final String? idSpecId;
  final String? idBgId;
  final bool idLayout;
  final List<OverlayLayer> layers;
  final List<math.Point<double>> erasePoints;
  const _Snapshot({
    required this.adjust,
    required this.beauty,
    required this.filterId,
    required this.rotation,
    required this.cropFactor,
    required this.stretch,
    required this.idSpecId,
    required this.idBgId,
    required this.idLayout,
    required this.layers,
    required this.erasePoints,
  });
}

class _RenderArgs {
  final Uint8List bytes;
  final AdjustParams adjust;
  final BeautyParams beauty;
  final String filterId;
  final int rotation;
  final double cropFactor;
  final double stretch;
  final double? aspect;
  final List<math.Point<double>> erasePoints;
  final FacePoints? face;
  const _RenderArgs({
    required this.bytes,
    required this.adjust,
    required this.beauty,
    required this.filterId,
    required this.rotation,
    required this.cropFactor,
    required this.stretch,
    required this.aspect,
    required this.erasePoints,
    required this.face,
  });
}

/// 在 isolate 中执行的渲染管线。
img.Image _render(_RenderArgs a) {
  img.Image image = img.decodeImage(a.bytes)!;
  FacePoints? face = a.face;

  // 裁剪（居中）
  if (a.cropFactor < 1) {
    final nw = (image.width * a.cropFactor).round();
    final nh = (image.height * a.cropFactor).round();
    image = img.copyCrop(image,
        x: (image.width - nw) ~/ 2,
        y: (image.height - nh) ~/ 2,
        width: nw,
        height: nh);
  }
  // 旋转
  if (a.rotation != 0) image = img.copyRotate(image, angle: a.rotation);

  // 证件照比例裁剪（居中），同步平移人脸关键点
  if (a.aspect != null) {
    final w = image.width, h = image.height;
    final cur = w / h;
    int cw, ch;
    if (cur > a.aspect!) {
      ch = h;
      cw = (h * a.aspect!).round();
    } else {
      cw = w;
      ch = (w / a.aspect!).round();
    }
    final ox = (w - cw) ~/ 2, oy = (h - ch) ~/ 2;
    if (cw != w || ch != h) {
      image = img.copyCrop(image, x: ox, y: oy, width: cw, height: ch);
      if (face != null) face = _shiftFace(face, -ox.toDouble(), -oy.toDouble());
    }
  }

  // 消除笔
  for (final p in a.erasePoints) {
    ImageEngine.erase(image, p, 20);
  }

  // 人像美颜
  if (face != null) {
    if (a.beauty.thinFace > 0) ImageEngine.thinFace(image, face, a.beauty.thinFace);
    if (a.beauty.eyeEnlarge > 0) ImageEngine.eyeEnlarge(image, face, a.beauty.eyeEnlarge);
    if (a.beauty.noseSlim > 0) ImageEngine.slimNose(image, face, a.beauty.noseSlim);
    if (a.beauty.smooth > 0) ImageEngine.smoothSkin(image, a.beauty.smooth);
  } else if (a.beauty.smooth > 0) {
    ImageEngine.smoothSkin(image, a.beauty.smooth);
  }
  if (a.beauty.whiten > 0 || a.beauty.ruddy > 0) {
    ImageEngine.whiten(image, a.beauty.whiten, a.beauty.ruddy);
  }

  // 增身高/长腿
  if (a.stretch > 0) {
    image = ImageEngine.stretchHeight(image, a.stretch, face: face);
  }

  // 滤镜 + 调节
  final filter = findFilter(a.filterId);
  if (filter != null) applyFilter(image, filter);
  ImageEngine.adjust(image, a.adjust);
  if (a.adjust.sharpness > 0) ImageEngine.sharpen(image, a.adjust.sharpness);

  return image;
}

FacePoints _shiftFace(FacePoints f, double dx, double dy) {
  math.Point<double>? s(math.Point<double>? p) =>
      p == null ? null : math.Point(p.x + dx, p.y + dy);
  return FacePoints(
    leftEye: s(f.leftEye),
    rightEye: s(f.rightEye),
    leftCheek: s(f.leftCheek),
    rightCheek: s(f.rightCheek),
    nose: s(f.nose),
    mouth: s(f.mouth),
    width: f.width,
  );
}
