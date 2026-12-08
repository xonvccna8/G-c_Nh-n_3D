import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const GocNhin3DApp());
}

class GocNhin3DApp extends StatelessWidget {
  const GocNhin3DApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Góc nhìn 3D',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF050816),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6EE7FF),
          secondary: Color(0xFF3BF3C5),
        ),
      ),
      home: const HomeSplashScreen(),
    );
  }
}

// =====================================================
// ENGINE 3D THUẦN DART (PERSPECTIVE PROJECTION + Z-SORT)
// =====================================================
class Vec3 {
  final double x, y, z;
  const Vec3(this.x, this.y, this.z);
}

class Face3D {
  final List<Vec3> verts;
  final Color color;
  const Face3D(this.verts, this.color);
}

class _ProjectedFace {
  final List<Offset> pts;
  final double depth;
  final Color color;
  _ProjectedFace(this.pts, this.depth, this.color);
}

void _addBox3D(List<Face3D> faces, double cx, double cy, double cz, double w, double h, double d, Color base) {
  final hw = w / 2, hh = h / 2, hd = d / 2;
  final p = [
    Vec3(cx - hw, cy - hh, cz - hd), // 0
    Vec3(cx + hw, cy - hh, cz - hd), // 1
    Vec3(cx + hw, cy + hh, cz - hd), // 2
    Vec3(cx - hw, cy + hh, cz - hd), // 3
    Vec3(cx - hw, cy - hh, cz + hd), // 4
    Vec3(cx + hw, cy - hh, cz + hd), // 5
    Vec3(cx + hw, cy + hh, cz + hd), // 6
    Vec3(cx - hw, cy + hh, cz + hd), // 7
  ];
  Color shade(double factor) {
    return Color.fromARGB(
      base.alpha,
      (base.red * factor).clamp(0, 255).toInt(),
      (base.green * factor).clamp(0, 255).toInt(),
      (base.blue * factor).clamp(0, 255).toInt(),
    );
  }
  faces.add(Face3D([p[4], p[5], p[6], p[7]], shade(1.0)));  // front
  faces.add(Face3D([p[1], p[0], p[3], p[2]], shade(0.75))); // back
  faces.add(Face3D([p[3], p[2], p[6], p[7]], shade(1.15))); // top
  faces.add(Face3D([p[0], p[1], p[5], p[4]], shade(0.55))); // bottom
  faces.add(Face3D([p[0], p[4], p[7], p[3]], shade(0.85))); // left
  faces.add(Face3D([p[5], p[1], p[2], p[6]], shade(0.90))); // right
}

void _addChibi3D(List<Face3D> faces, double x, double z, Color shirt, Color skin, Color hair, double animT, bool isHappy) {
  final bob = math.sin(animT * 3.0) * 0.06;
  final armRaise = isHappy ? 0.35 : 0.0;
  // Chân
  _addBox3D(faces, x - 0.16, 0.35, z, 0.22, 0.70, 0.24, const Color(0xFF2C3E50));
  _addBox3D(faces, x + 0.16, 0.35, z, 0.22, 0.70, 0.24, const Color(0xFF2C3E50));
  // Giày
  _addBox3D(faces, x - 0.16, 0.08, z + 0.06, 0.24, 0.16, 0.34, Colors.white);
  _addBox3D(faces, x + 0.16, 0.08, z + 0.06, 0.24, 0.16, 0.34, Colors.white);
  // Thân áo
  _addBox3D(faces, x, 1.05 + bob, z, 0.62, 0.72, 0.38, shirt);
  // Tay
  _addBox3D(faces, x - 0.44, 1.05 + bob + armRaise, z, 0.20, 0.56, 0.22, shirt);
  _addBox3D(faces, x + 0.44, 1.05 + bob + armRaise, z, 0.20, 0.56, 0.22, shirt);
  // Đầu Chibi to tròn
  _addBox3D(faces, x, 1.85 + bob, z, 0.74, 0.72, 0.68, skin);
  // Tóc mái & mũ tóc
  _addBox3D(faces, x, 2.18 + bob, z - 0.02, 0.80, 0.24, 0.74, hair);
  _addBox3D(faces, x, 1.92 + bob, z - 0.36, 0.78, 0.55, 0.14, hair);
  // Đôi mắt Chibi
  _addBox3D(faces, x - 0.16, 1.84 + bob, z + 0.35, 0.11, 0.13, 0.04, const Color(0xFF141418));
  _addBox3D(faces, x + 0.16, 1.84 + bob, z + 0.35, 0.11, 0.13, 0.04, const Color(0xFF141418));
  // Má hồng
  _addBox3D(faces, x - 0.24, 1.72 + bob, z + 0.35, 0.10, 0.06, 0.03, const Color(0xFFF4939F));
  _addBox3D(faces, x + 0.24, 1.72 + bob, z + 0.35, 0.10, 0.06, 0.03, const Color(0xFFF4939F));
}

class World3DPainter extends CustomPainter {
  final int stageIdx;
  final double camX, camY, camZ;
  final double yaw, pitch;
  final double animT;
  final int timeOfDay; // 0: Sáng, 1: Hoàng hôn, 2: Đêm
  final bool isCleared;
  final Color npcShirt;
  final String npcName;
  final String emotionIcon;

  World3DPainter({
    required this.stageIdx,
    required this.camX,
    required this.camY,
    required this.camZ,
    required this.yaw,
    required this.pitch,
    required this.animT,
    required this.timeOfDay,
    required this.isCleared,
    required this.npcShirt,
    required this.npcName,
    required this.emotionIcon,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Vẽ bầu trời theo chu kỳ Ngày / Hoàng hôn / Đêm
    final skyColors = timeOfDay == 0
        ? [const Color(0xFF2E86DE), const Color(0xFF82CCDD)]
        : timeOfDay == 1
            ? [const Color(0xFF4A235A), const Color(0xFFE67E22)]
            : [const Color(0xFF040B1A), const Color(0xFF13224A)];

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: skyColors,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Mặt trời / Mặt trăng & sao
    if (timeOfDay == 2) {
      final starPaint = Paint()..color = Colors.white.withOpacity(0.75);
      for (int i = 0; i < 36; i++) {
        final sx = ((i * 97 + 31) % 100) / 100.0 * size.width;
        final sy = ((i * 53 + 17) % 45) / 100.0 * size.height;
        canvas.drawCircle(Offset(sx, sy), (i % 2 == 0) ? 1.5 : 1.0, starPaint);
      }
      canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.16), 22, Paint()..color = const Color(0xFFF4F8FF));
    } else {
      final sunColor = timeOfDay == 0 ? const Color(0xFFFFF5B8) : const Color(0xFFFF9F43);
      canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.18), 26, Paint()..color = sunColor);
    }

    // 2. Dựng các khối 3D theo từng màn chơi
    final faces = <Face3D>[];
    final groundColor = stageIdx == 0
        ? const Color(0xFF2D6A4F)
        : stageIdx == 1
            ? const Color(0xFF6C533D)
            : stageIdx == 2
                ? const Color(0xFF243B55)
                : stageIdx == 3
                    ? const Color(0xFF432C4A)
                    : stageIdx == 4
                        ? const Color(0xFF9C6432)
                        : const Color(0xFF2C223E);

    // Mặt sàn 3D chia ô tạo chiều sâu
    for (int gx = -3; gx <= 3; gx++) {
      for (int gz = -4; gz <= 2; gz++) {
        final tileColor = (gx + gz) % 2 == 0
            ? groundColor
            : Color.lerp(groundColor, Colors.black, 0.12)!;
        _addBox3D(faces, gx * 3.0, -0.1, gz * 3.0, 2.96, 0.2, 2.96, tileColor);
      }
    }

    // Kiến trúc đặc trưng từng màn
    if (stageIdx == 0) {
      // Màn 1: Tòa nhà trường + Cột cờ + Cây xanh + Ghế đá
      _addBox3D(faces, 0, 2.8, -11.5, 16, 5.6, 3.0, const Color(0xFFE8EEF2));
      _addBox3D(faces, 0, 5.8, -11.5, 17, 0.5, 3.6, const Color(0xFFC0392B));
      _addBox3D(faces, 0, 3.0, -6.5, 0.16, 6.0, 0.16, Colors.white70); // Cột cờ
      _addBox3D(faces, 0.7, 5.5, -6.5, 1.3, 0.8, 0.08, const Color(0xFFE74C3C));
      // Cây xanh 2 bên
      for (final tx in [-6.5, 6.5]) {
        _addBox3D(faces, tx, 1.2, -4.5, 0.45, 2.4, 0.45, const Color(0xFF6B4730));
        _addBox3D(faces, tx, 3.0, -4.5, 2.2, 1.9, 2.2, const Color(0xFF2ECC71));
      }
      // Ghế đá
      _addBox3D(faces, -2.8, 0.45, -1.5, 2.2, 0.25, 0.8, const Color(0xFF9C6B43));
    } else if (stageIdx == 1) {
      // Màn 2: Lớp học (Bảng xanh + Bàn ghế)
      _addBox3D(faces, 0, 2.5, -9.5, 14, 5.0, 0.5, const Color(0xFF27445E));
      _addBox3D(faces, 0, 2.6, -9.1, 6.5, 2.2, 0.15, const Color(0xFF0D3B2E));
      for (final bx in [-3.2, 3.2]) {
        _addBox3D(faces, bx, 0.75, -3.5, 1.8, 0.15, 0.9, const Color(0xFFA67649));
      }
    } else if (stageIdx == 2) {
      // Màn 3: Hành lang tủ đồ sắt 2 bên
      for (double z = -8; z <= 2; z += 2.5) {
        _addBox3D(faces, -5.5, 1.5, z, 1.0, 3.0, 2.2, const Color(0xFF296987));
        _addBox3D(faces, 5.5, 1.5, z, 1.0, 3.0, 2.2, const Color(0xFF296987));
      }
    } else if (stageIdx == 3) {
      // Màn 4: Kệ sách thư viện
      for (double z = -7; z <= 1; z += 3.2) {
        _addBox3D(faces, -5.8, 2.0, z, 1.2, 4.0, 2.6, const Color(0xFF5C3A21));
        _addBox3D(faces, 5.8, 2.0, z, 1.2, 4.0, 2.6, const Color(0xFF5C3A21));
      }
    } else if (stageIdx == 4) {
      // Màn 5: Cột bóng rổ & Khán đài
      _addBox3D(faces, 0, 2.2, -9.0, 0.3, 4.4, 0.3, const Color(0xFF2C3E50));
      _addBox3D(faces, 0, 3.8, -8.5, 2.6, 1.6, 0.15, Colors.white);
      _addBox3D(faces, 0, 3.5, -8.3, 0.9, 0.6, 0.08, const Color(0xFFE74C3C));
    } else {
      // Màn 6: Lan can sân thượng
      _addBox3D(faces, 0, 0.9, -9.0, 14, 1.2, 0.35, const Color(0xFF3D2C54));
      _addBox3D(faces, 0, 1.55, -9.0, 14, 0.12, 0.15, const Color(0xFFFF9F68));
    }

    // Cổng dịch chuyển 3D phía sau
    final portalColor = isCleared ? const Color(0xFF38EF7D) : const Color(0xFF48DBFB);
    _addBox3D(faces, 0, 1.8, -7.8, 2.2, 0.25, 0.25, portalColor);
    _addBox3D(faces, -1.1, 0.9, -7.8, 0.25, 1.8, 0.25, portalColor);
    _addBox3D(faces, 1.1, 0.9, -7.8, 0.25, 1.8, 0.25, portalColor);

    // Hộp quà thời trang 3D xoay nhẹ bên phải
    final giftY = 0.45 + math.sin(animT * 3.5) * 0.12;
    _addBox3D(faces, 3.4, giftY, -2.8, 0.65, 0.65, 0.65, const Color(0xFF9B59B6));
    _addBox3D(faces, 3.4, giftY, -2.8, 0.70, 0.70, 0.16, const Color(0xFFFFD17A));

    // Nhân vật chính Chibi 3D của màn
    _addChibi3D(faces, -1.2, -1.8, npcShirt, const Color(0xFFFFE5D9), const Color(0xFF221C1A), animT, isCleared);
    // Cố vấn Lan 3D đứng bên phải
    _addChibi3D(faces, 2.6, -0.5, const Color(0xFFD5B66B), const Color(0xFFF3CFB3), const Color(0xFF45332B), animT + 1.5, true);

    // 3. Chiếu tọa độ 3D -> 2D với Camera (yaw, pitch)
    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosP = math.cos(pitch), sinP = math.sin(pitch);
    final fov = size.width * 0.85;
    final cxScreen = size.width / 2;
    final cyScreen = size.height * 0.52;

    Offset? projectPoint(Vec3 v, List<double> outZ) {
      final dx = v.x - camX;
      final dy = v.y - camY;
      final dz = v.z - camZ;

      // Xoay quanh trục Y (yaw)
      final rx = dx * cosY - dz * sinY;
      final rz1 = dx * sinY + dz * cosY;
      // Xoay quanh trục X (pitch)
      final ry = dy * cosP - rz1 * sinP;
      final rz = dy * sinP + rz1 * cosP;

      final depth = -rz; // Camera nhìn về hướng -Z
      if (depth <= 0.35) return null;
      outZ.add(depth);
      final px = cxScreen + (rx / depth) * fov;
      final py = cyScreen - (ry / depth) * fov;
      return Offset(px, py);
    }

    final projected = <_ProjectedFace>[];
    for (final f in faces) {
      final pts = <Offset>[];
      final zs = <double>[];
      bool visible = true;
      for (final v in f.verts) {
        final p = projectPoint(v, zs);
        if (p == null) {
          visible = false;
          break;
        }
        pts.add(p);
      }
      if (!visible) continue;
      final avgZ = zs.reduce((a, b) => a + b) / zs.length;
      projected.add(_ProjectedFace(pts, avgZ, f.color));
    }

    // Painter's Algorithm: Vẽ từ xa đến gần
    projected.sort((a, b) => b.depth.compareTo(a.depth));
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.black.withOpacity(0.18);

    for (final pf in projected) {
      final path = Path()..moveTo(pf.pts[0].dx, pf.pts[0].dy);
      for (int i = 1; i < pf.pts.length; i++) {
        path.lineTo(pf.pts[i].dx, pf.pts[i].dy);
      }
      path.close();
      fillPaint.color = pf.color;
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
    }

    // Vẽ thẻ tên 3D nổi trên đầu NPC chính
    final labelZ = <double>[];
    final labelPos = projectPoint(const Vec3(-1.2, 2.75, -1.8), labelZ);
    if (labelPos != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: '★ $npcName · $emotionIcon',
          style: const TextStyle(color: Color(0xFFFFE7B3), fontSize: 12, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: labelPos, width: tp.width + 18, height: tp.height + 8),
        const Radius.circular(14),
      );
      canvas.drawRRect(rect, Paint()..color = const Color(0xDD041C32));
      canvas.drawRRect(rect, Paint()..style = PaintingStyle.stroke..color = const Color(0xFFFFD17A));
      tp.paint(canvas, Offset(labelPos.dx - tp.width / 2, labelPos.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant World3DPainter oldDelegate) => true;
}

// =====================================================
// DỮ LIỆU 6 MÀN CHƠI
// =====================================================
class StageData {
  final int index;
  final String id;
  final String envName;
  final String shortName;
  final String person;
  final String role;
  final Color shirtColor;
  final String title;
  final String desc;
  final String intro;
  final Map<String, String> qaKnowledge;
  final String hurtReply;
  final String supportReply;
  final String innerThought;
  final String immediateImpact;
  final String longTermConsequence;
  final String blindSpot;
  final String retryGuide;
  final int reward;

  const StageData({
    required this.index,
    required this.id,
    required this.envName,
    required this.shortName,
    required this.person,
    required this.role,
    required this.shirtColor,
    required this.title,
    required this.desc,
    required this.intro,
    required this.qaKnowledge,
    required this.hurtReply,
    required this.supportReply,
    required this.innerThought,
    required this.immediateImpact,
    required this.longTermConsequence,
    required this.blindSpot,
    required this.retryGuide,
    required this.reward,
  });
}

const List<StageData> kStages = [
  StageData(
    index: 0,
    id: 'stage_1',
    envName: 'Sân Trường Nắng Sớm',
    shortName: 'Màn 1 · Sân Trường',
    person: 'Minh',
    role: 'Học sinh mới chuyển trường',
    shirtColor: Color(0xFF5499C7),
    title: 'Bị cô lập khi chia nhóm',
    desc: 'Minh ngồi một mình ở ghế đá khi cả lớp đã ghép nhóm đủ người.',
    intro: 'Mọi người ghép nhóm với bạn thân nhanh quá... Mình mới chuyển đến lớp được hai tuần nên chưa quen ai. Mình sợ nếu xin vào nhóm sẽ làm các bạn thấy phiền.',
    qaKnowledge: {
      'why': 'Lúc thầy giáo bảo tự chọn nhóm 4 người, các bạn chốt nhóm chỉ trong vài giây. Mình định hỏi nhưng thấy các bạn đang cười nói rôm rả nên lại thôi.',
      'feeling': 'Mình thấy lạc lõng và hơi tủi thân. Cảm giác như mình vô hình giữa sân trường đông đúc vậy.',
      'fear': 'Mình sợ nhất là nếu mở lời xin vào mà các bạn miễn cưỡng nhận hoặc từ chối trước mặt cả lớp.',
      'need': 'Mình ước có một người bạn đi cùng mình đến hỏi nhóm hoặc hỏi thầy giáo giúp mình.',
    },
    hurtReply: 'Nghe bạn nói vậy... mình thấy đúng là mình phiền phức thật. Chắc mình nên tự chịu một mình.',
    supportReply: 'Thật sự cảm ơn bạn! Khi bạn hỏi ý kiến mình và đề nghị đi cùng, mình thấy bớt căng thẳng hẳn.',
    innerThought: '“Ngay cả khi mình nói ra nỗi sợ, người khác cũng cho rằng đó là lỗi của mình.”',
    immediateImpact: 'Minh cúi gằm mặt, ôm chặt cặp sách và lặng lẽ rời khỏi ghế đá sân trường.',
    longTermConsequence: 'Học sinh mới bị cô lập kéo dài dễ dẫn đến thu mình xã hội và sợ đến trường.',
    blindSpot: 'Đổ lỗi cho nạn nhân & Xem nhẹ cảm xúc.',
    retryGuide: 'Hãy công nhận cảm giác bối rối khi mới chuyển trường và đề nghị đồng hành cùng Minh.',
    reward: 15,
  ),
  StageData(
    index: 1,
    id: 'stage_2',
    envName: 'Lớp Học Giờ Ra Chơi',
    shortName: 'Màn 2 · Lớp Học',
    person: 'An',
    role: 'Học sinh áp lực điểm số',
    shirtColor: Color(0xFFE67E22),
    title: 'Áp lực điểm số & kỳ vọng gia đình',
    desc: 'An ngồi gục bên bàn học với tờ bài kiểm tra Toán điểm 5.5.',
    intro: 'Mình đã thức đến 2 giờ sáng suốt cả tuần để ôn tập, vậy mà vào phòng thi đầu óc trống rỗng. Mình không biết phải đối diện với bố mẹ thế nào.',
    qaKnowledge: {
      'why': 'Tối qua mình ôn quá nhiều công thức nên thiếu ngủ. Lúc phát đề ra gặp câu lạ là tim đập loạn, tay run không viết nổi.',
      'feeling': 'Mình vừa thất vọng về bản thân vừa kiệt sức. Ai cũng bảo "chắc chưa cố gắng hết sức" làm mình muốn bật khóc.',
      'fear': 'Mình sợ ánh mắt thở dài của bố mẹ vì bố mẹ luôn tự hào khoe mình đứng đầu lớp.',
      'need': 'Mình cần được lắng nghe mà không bị phán xét, và có ai đó cùng mình chia nhỏ lại kiến thức bị hổng.',
    },
    hurtReply: 'Mình đã tự dằn vặt bản thân đủ rồi... Nghe bạn phán xét thêm khiến mình chỉ muốn bỏ cuộc.',
    supportReply: 'Cảm ơn bạn vì đã nhận ra sự cố gắng của mình thay vì chỉ nhìn vào con điểm.',
    innerThought: '“Dù mình có thức trắng đêm cố gắng bao nhiêu, mọi người cũng chỉ kết tội mình lười biếng.”',
    immediateImpact: 'An vội vàng giấu tờ bài kiểm tra vào ngăn bàn, quay mặt ra cửa sổ.',
    longTermConsequence: 'Áp lực học tập không được giải tỏa dễ dẫn đến kiệt sức học đường và lo âu thi cử.',
    blindSpot: 'Phán xét nỗ lực & Áp đặt lời khuyên vội vàng.',
    retryGuide: 'Hãy ghi nhận nỗ lực của An, công nhận sự mệt mỏi và hỏi xem bạn ấy cần hỗ trợ gì.',
    reward: 20,
  ),
  StageData(
    index: 2,
    id: 'stage_3',
    envName: 'Hành Lang & Tủ Đồ',
    shortName: 'Màn 3 · Hành Lang',
    person: 'Huy',
    role: 'Học sinh bị trêu chọc ngoại hình',
    shirtColor: Color(0xFF2ECC71),
    title: 'Chứng kiến lời trêu chọc ở hành lang',
    desc: 'Một nhóm học sinh vừa nhại giọng nói của Huy rồi cười lớn bỏ đi.',
    intro: 'Mỗi lần đi qua hành lang này là nhóm đó lại nhại giọng mình rồi bảo "chỉ đùa cho vui". Nhưng mình thấy xấu hổ và tức giận lắm.',
    qaKnowledge: {
      'why': 'Từ hôm mình phát biểu bị vấp giọng địa phương, mấy bạn ấy lấy đó làm trò cười mỗi giờ chuyển tiết.',
      'feeling': 'Mình thấy bị xúc phạm và bất lực. Họ lấy sự xấu hổ của mình làm niềm vui.',
      'fear': 'Mình sợ nếu phản kháng gay gắt thì chuyện bung bét, còn im lặng mãi thì ngày nào đi học cũng như cực hình.',
      'need': 'Mình cần một người bạn đứng về phía mình, cùng nói rõ ranh giới hoặc báo với thầy cô cố vấn an toàn.',
    },
    hurtReply: 'Nếu trả đũa thì mình cũng thành người sai, còn bảo mình nhạy cảm quá thì chẳng ai hiểu nỗi khổ của mình...',
    supportReply: 'Cảm ơn bạn đã khẳng định cảm xúc của mình là chính đáng! Có bạn đứng cạnh, mình đủ dũng khí nhờ thầy cô hỗ trợ.',
    innerThought: '“Không ai đứng về phía mình cả.”',
    immediateImpact: 'Huy đóng sầm cánh cửa tủ đồ sắt, ánh mắt vừa uất ức vừa cô độc.',
    longTermConsequence: 'Bắt nạt ngôn từ nếu bị phớt lờ hoặc xúi trả đũa sẽ dẫn đến bạo lực học đường leo thang.',
    blindSpot: 'Bình thường hóa bắt nạt ngôn từ hoặc Xúi giục trả đũa.',
    retryGuide: 'Khẳng định việc trêu chọc gây tổn thương không phải là đùa và đề nghị phương án an toàn.',
    reward: 20,
  ),
  StageData(
    index: 3,
    id: 'stage_4',
    envName: 'Thư Viện Yên Tĩnh',
    shortName: 'Màn 4 · Thư Viện',
    person: 'Mai',
    role: 'Nạn nhân tin đồn mạng xã hội',
    shirtColor: Color(0xFF9B59B6),
    title: 'Tin đồn thất thiệt trên mạng xã hội',
    desc: 'Mai ngồi thu mình trước điện thoại với hàng chục bình luận ác ý.',
    intro: 'Có ai đó chụp lén lúc mình giúp bạn nhặt đồ rồi cắt ghép bịa đặt trên Confession trường. Hàng trăm người đang bình luận ác ý về mình...',
    qaKnowledge: {
      'why': 'Chiều qua mình phụ nhặt đồ cho bạn lớp bên, thế mà họ cắt góc ảnh bịa chuyện mình lục đồ.',
      'feeling': 'Tay mình lạnh toát khi đọc bình luận của những người chưa từng nói chuyện với mình.',
      'fear': 'Mình sợ tin đồn lan nhanh đến mức không ai tin lời giải thích của mình nữa.',
      'need': 'Mình cần một người bạn tin tưởng mình, cùng lưu bằng chứng và báo cáo nhà trường gỡ bài.',
    },
    hurtReply: 'Nói "tắt điện thoại đi là xong" dễ lắm, nhưng ngày mai bước ra ngoài mọi người vẫn chỉ trỏ mình mà...',
    supportReply: 'Nghe câu "Mình tin bạn" làm mình nhẹ lòng biết bao! Tụi mình sẽ lưu bằng chứng và báo thầy cô nhé.',
    innerThought: '“Cả thế giới mạng đang quay lưng với mình.”',
    immediateImpact: 'Mai úp sấp điện thoại xuống bàn thư viện, hai vai run lên.',
    longTermConsequence: 'Bắt nạt qua mạng tàn phá tâm lý liên tục 24/7 nếu nạn nhân bị cô lập.',
    blindSpot: 'Xem nhẹ tác động của bắt nạt qua mạng (Cyberbullying).',
    retryGuide: 'Bày tỏ sự tin tưởng tuyệt đối, khuyên ngừng đọc bình luận độc hại và hỗ trợ lưu bằng chứng.',
    reward: 25,
  ),
  StageData(
    index: 4,
    id: 'stage_5',
    envName: 'Nhà Thi Đấu Thể Thao',
    shortName: 'Màn 5 · Nhà Thi Đấu',
    person: 'Khoa',
    role: 'Đội trưởng bóng rổ tự trách',
    shirtColor: Color(0xFFE74C3C),
    title: 'Tự trách bản thân sau sai lầm làm đội thua',
    desc: 'Khoa ngồi bệt dưới cột rổ vì cú ném phạt trượt ở giây cuối cùng.',
    intro: 'Chỉ cần mình ném trúng quả phạt cuối đó là cả đội đã vô địch rồi. Công sức 3 tháng của mọi người đổ sông đổ bể vì mình...',
    qaKnowledge: {
      'why': 'Ở giây cuối chân mình bị chuột rút nhẹ nhưng vẫn cố ném và bóng bật vành rổ ra ngoài.',
      'feeling': 'Mình thấy tội lỗi kinh khủng vì là đội trưởng mà làm hỏng khoảnh khắc quan trọng nhất.',
      'fear': 'Mình sợ nhìn vào mắt đồng đội và định ngày mai xin rút khỏi câu lạc bộ.',
      'need': 'Mình cần hiểu thắng thua là của cả tập thể và muốn biết cách chia sẻ chân thành với đồng đội.',
    },
    hurtReply: 'Đúng vậy... chính bạn cũng thấy mình vô dụng mà. Mình sẽ nộp đơn rời đội tối nay.',
    supportReply: 'Cảm ơn bạn đã nhắc mình nhớ về cả hành trình tụi mình đi cùng nhau! Mình sẽ không trốn chạy nữa.',
    innerThought: '“Một sai lầm duy nhất đã biến mình thành kẻ thất bại.”',
    immediateImpact: 'Khoa đẩy quả bóng rổ lăn xa, gục đầu vào hai đầu gối.',
    longTermConsequence: 'Tự chỉ trích cực đoan sau thất bại dễ khiến người trẻ từ bỏ đam mê.',
    blindSpot: 'Xát muối vào nỗi đau thất bại hoặc Khuyên bỏ cuộc tiêu cực.',
    retryGuide: 'Giúp Khoa tách biệt một cú ném trượt khỏi giá trị nỗ lực cả mùa giải và kết nối lại với đồng đội.',
    reward: 25,
  ),
  StageData(
    index: 5,
    id: 'stage_6',
    envName: 'Sân Thượng Hoàng Hôn',
    shortName: 'Màn 6 · Sân Thượng',
    person: 'Linh',
    role: 'Lớp trưởng ôm đồm trách nhiệm',
    shirtColor: Color(0xFFF1C40F),
    title: 'Kiệt sức vì sợ làm người khác thất vọng',
    desc: 'Linh đứng lặng lẽ bên hàng rào sân thượng với chồng sổ sách kế hoạch.',
    intro: 'Ai nhờ việc gì mình cũng gật đầu nhận làm vì sợ từ chối sẽ bị nghĩ là ích kỷ. Hôm nay mình kiệt sức hoàn toàn rồi...',
    qaKnowledge: {
      'why': 'Tuần này mình vừa lo báo tường, vừa làm slide cho 2 nhóm, lại kèm học cho bạn. Ai cũng mặc định giao cho Linh.',
      'feeling': 'Mình thấy trống rỗng và cô đơn ngay cả khi được khen hoàn hảo.',
      'fear': 'Mình sợ nếu nói "Mình mệt rồi" thì mọi người sẽ thất vọng về mình.',
      'need': 'Mình cần học cách từ chối lành mạnh và cần ai đó lắng nghe mà không đòi hỏi mình phải mạnh mẽ.',
    },
    hurtReply: 'Ngay cả bạn cũng chỉ mong mình tiếp tục gồng gánh và không được phép yếu đuối sao...',
    supportReply: 'Cảm ơn bạn đã nói mình không cần phải gồng lên hoàn hảo. Mình sẽ học cách chia sẻ công việc lại với lớp.',
    innerThought: '“Mọi người chỉ quý mình khi mình hữu dụng.”',
    immediateImpact: 'Linh ôm chặt tập hồ sơ vào ngực, quay lưng về phía hoàng hôn.',
    longTermConsequence: 'Hội chứng làm hài lòng người khác dễ dẫn đến kiệt sức và trầm cảm ẩn.',
    blindSpot: 'Sự tích cực độc hại (Toxic Positivity) hoặc Đổ lỗi.',
    retryGuide: 'Cho phép Linh được mệt mỏi, khẳng định quyền từ chối lành mạnh và đề nghị san sẻ việc.',
    reward: 30,
  ),
];

// =====================================================
// TRẠNG THÁI CHUNG
// =====================================================
class AppState {
  static String displayName = 'Học Sinh Mới';
  static int affection = 20;
  static int unlockedStageIdx = 0;
  static final Set<String> finishedStages = {};
  static int realResolvedCount = 0;
  static final Map<String, String> playerLoadout = {
    'Mũ': 'Mũ Trắng Trái Tim & Tai Nghe',
    'Áo': 'Áo Sơ Mi Oversize Cà Vạt Sọc',
    'Quần': 'Chân Váy Xếp Ly Trắng',
    'Giày': 'Giày Sneaker Cổ Cao Đan Dây',
    'Phụ kiện': 'Túi Đeo Chéo Gấu Dâu Hồng',
  };
  static List<int?> iriPre = List.filled(28, null);
  static List<int?> iriPost = List.filled(28, null);
}

// =====================================================
// 1. MÀN HÌNH CHÍNH (ROYAL BLUE SPLASH HOME UI)
// =====================================================
class HomeSplashScreen extends StatefulWidget {
  const HomeSplashScreen({super.key});

  @override
  State<HomeSplashScreen> createState() => _HomeSplashScreenState();
}

class _HomeSplashScreenState extends State<HomeSplashScreen> {
  void _open3D(int stageIdx) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => Stage3DScreen(initialStageIdx: stageIdx)),
    ).then((_) => setState(() {}));
  }

  void _openRealScenario() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RealScenarioScreen()),
    ).then((_) => setState(() {}));
  }

  void _openIRI() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const IRISurveyScreen()),
    ).then((_) => setState(() {}));
  }

  void _openWardrobe() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WardrobeScreen()),
    ).then((_) => setState(() {}));
  }

  void _openLeaderboard() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0E1935),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('🏆 Bảng Xếp Hạng Đồng Cảm'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _lbRow('🥇', 'Minh Quân (CLB Tâm Lý)', '95 ❤️', '6/6'),
            _lbRow('🥈', 'Khánh Vy (10A1)', '45 ❤️', '3/6'),
            _lbRow('🥉', '${AppState.displayName} (Bạn)', '${AppState.affection} ❤️', '${AppState.finishedStages.length}/6', isMe: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
        ],
      ),
    );
  }

  Widget _lbRow(String rank, String name, String score, String progress, {bool isMe = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF1A3A5C) : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(rank, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
          Text('$progress · ', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(score, style: const TextStyle(color: Color(0xFFFFD17A), fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _editProfile() {
    final ctrl = TextEditingController(text: AppState.displayName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0E1935),
        title: const Text('👤 Hồ Sơ Cá Nhân'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Tên hiển thị', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) setState(() => AppState.displayName = ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.7),
            radius: 1.2,
            colors: [Color(0xFF2039AD), Color(0xFF132274), Color(0xFF0A1349)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const Text(
                      'GÓC NHÌN\n3D',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                        letterSpacing: 1.5,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black54, offset: Offset(0, 4), blurRadius: 12)],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('4.0', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF3BF3C5), letterSpacing: 2)),
                    const SizedBox(height: 10),
                    const Text(
                      'Mô phỏng góc nhìn & rèn luyện\nđồng cảm, hỗ trợ xã hội bằng AI & 3D',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Color(0xFFD9E4FF), height: 1.45),
                    ),
                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: () => _open3D(0),
                        icon: const Icon(Icons.view_in_ar_rounded, color: Colors.white),
                        label: const Text('VÀO TRẢI NGHIỆM 3D', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5E73), shape: const StadiumBorder(), elevation: 8),
                      ),
                    ),
                    const SizedBox(height: 12),

                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.84,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: _openRealScenario,
                        icon: const Icon(Icons.play_circle_fill, color: Color(0xFF7EF7C2)),
                        label: const Text('XỬ LÍ TÌNH HUỐNG THẬT', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF7EF7C2), width: 1.6),
                          shape: const StadiumBorder(),
                          backgroundColor: const Color(0xFF0C3848).withOpacity(0.65),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.72,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: _openLeaderboard,
                        icon: const Icon(Icons.groups_rounded, color: Colors.white),
                        label: const Text('ĐẠI SẢNH CỘNG ĐỒNG', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white54, width: 1.5),
                          shape: const StadiumBorder(),
                          backgroundColor: const Color(0xFF0C1854).withOpacity(0.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openWardrobe,
                            icon: const Icon(Icons.checkroom_rounded, size: 18, color: Colors.white),
                            label: const Text('KHO ĐỒ 3D', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Colors.white)),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              side: const BorderSide(color: Colors.white38, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openIRI,
                            icon: const Icon(Icons.assignment_rounded, size: 18, color: Color(0xFF48F5CF)),
                            label: const Text('KHẢO SÁT IRI', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Color(0xFF48F5CF))),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              side: const BorderSide(color: Color(0xFF3BF3C5), width: 1.5),
                              backgroundColor: const Color(0xFF187486).withOpacity(0.22),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        _featureCard(Icons.auto_awesome, 'Nhập Vai 3D', '6 bối cảnh học đường', () => _open3D(0)),
                        const SizedBox(width: 8),
                        _featureCard(Icons.movie_filter, 'Tình Huống Thật', 'Giọng thật & đối thoại', _openRealScenario),
                        const SizedBox(width: 8),
                        _featureCard(Icons.compare_arrows, 'Khảo Sát IRI', 'Trước & sau đồng cảm', _openIRI),
                      ],
                    ),
                    const SizedBox(height: 18),

                    InkWell(
                      onTap: _editProfile,
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          '👤 ${AppState.displayName} · ❤️ ${AppState.affection} · Chạm để đổi hồ sơ',
                          style: const TextStyle(fontSize: 12, color: Color(0xFFD9E8FF), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureCard(IconData icon, String title, String desc, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.09),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 25),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text(desc, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Color(0xFFC9D7FF))),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// 2. MÀN HÌNH XỬ LÍ TÌNH HUỐNG THẬT (GIỌNG GỐC + ĐỐI THOẠI NỐI TIẾP)
// =====================================================
class _RealMsg {
  final bool isNpc;
  final String text;
  final String? tag;
  final bool isWarn;
  final bool isGood;
  _RealMsg({required this.isNpc, required this.text, this.tag, this.isWarn = false, this.isGood = false});
}

class RealScenarioScreen extends StatefulWidget {
  const RealScenarioScreen({super.key});

  @override
  State<RealScenarioScreen> createState() => _RealScenarioScreenState();
}

class _RealScenarioScreenState extends State<RealScenarioScreen> {
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool _isPlaying = false;
  String _emotion = '😢 Buồn tủi';
  int _turn = 0;
  List<String> _chips = [
    '💙 Mình hiểu cảm giác tủi thân của cậu. Cậu đã cố gắng rất nhiều rồi, không phải kẻ đội sổ đâu!',
    '❓ Cậu đang thấy khó nhất ở môn nào để tụi mình cùng ôn bài nhé?',
    '🛡️ Mình tin cậu đã nỗ lực thật sự. Tụi mình cùng báo thầy cô dừng việc gán nhãn này nhé!',
  ];

  final List<_RealMsg> _messages = [
    _RealMsg(
      isNpc: true,
      text: 'Mình không hiểu tại sao mọi người trong lớp đều nói mình là kẻ đội sổ, trong khi mình đã cố gắng hết sức. Mình thật buồn vì chưa ai hiểu mình và động viên mình cả.',
      tag: '🎬 Tâm sự thật · Minh Quân (Lớp 10)',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _isPlaying = s == PlayerState.playing);
    });
    _playOriginalAudio();
  }

  Future<void> _playOriginalAudio() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('real_audio.m4a'));
    } catch (_) {}
  }

  @override
  void dispose() {
    _player.dispose();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final raw = (preset ?? _ctrl.text).trim();
    if (raw.isEmpty) return;
    _ctrl.clear();

    setState(() {
      _messages.add(_RealMsg(isNpc: false, text: raw));
    });

    final lower = raw.toLowerCase();
    final hurtful = ['kệ họ', 'kệ đi', 'đội sổ', 'đúng rồi', 'chuyện nhỏ', 'làm quá', 'yếu đuối', 'kém cỏi', 'lười'];
    final empathy = ['hiểu', 'thông cảm', 'công nhận', 'cố gắng', 'nỗ lực', 'tin cậu', 'tin bạn', 'động viên', 'lắng nghe', 'không phải'];
    final support = ['học nhóm', 'ôn bài', 'cùng ôn', 'báo thầy', 'báo cô', 'bảo vệ', 'lên tiếng', 'dừng việc', 'cùng tìm cách'];

    _RealMsg reply;
    if (hurtful.any((w) => lower.contains(w))) {
      _emotion = '😭 Tổn thương';
      reply = _RealMsg(
        isNpc: true,
        text: 'Nghe cậu nói vậy, mình lại thấy giống hệt những lời xì xào ở lớp... Có lẽ nói ra cũng chẳng ai hiểu được cảm giác cố gắng mãi mà vẫn bị gán mác. Nếu đặt mình vào vị trí của mình lúc này, cậu có điều gì muốn nói khác đi không?',
        tag: '⚠️ Xem nhẹ / Phán xét cảm xúc',
        isWarn: true,
      );
      _chips = [
        '💙 Xin lỗi cậu, mình chưa hiểu hết sự cố gắng của cậu. Cậu kể cho mình nghe cậu đã ôn tập vất vả thế nào nhé?',
        '🤝 Mình không có ý làm cậu buồn. Mình tin cậu đã nỗ lực thật sự, tụi mình cùng tìm cách tháo gỡ nhé?',
      ];
    } else if (empathy.any((w) => lower.contains(w)) && support.any((w) => lower.contains(w))) {
      _emotion = '😊 Vui vẻ & Ấm áp';
      AppState.realResolvedCount++;
      AppState.affection += 25;
      reply = _RealMsg(
        isNpc: true,
        text: 'Cảm ơn cậu rất nhiều! Lần đầu tiên có người công nhận sự cố gắng của mình thay vì cười nhạo điểm số. Có cậu đồng hành cùng ôn bài và lên tiếng bảo vệ, mình thấy có động lực để cố gắng tiếp rồi!',
        tag: '✅ Xử lý thấu cảm xuất sắc (+25 ❤️)',
        isGood: true,
      );
      _chips = [
        '🌟 Lúc nào cậu cũng có mình ở bên. Tối nay tụi mình bắt đầu ôn từ phần dễ trước nhé!',
      ];
    } else if (empathy.any((w) => lower.contains(w))) {
      _emotion = '🙂 Nhẹ lòng hơn';
      reply = _RealMsg(
        isNpc: true,
        text: 'Nghe cậu động viên mình thấy đỡ tủi thân hơn nhiều rồi... Nhưng ngày mai lên lớp mình vẫn ngại mấy bạn hay trêu, và mình cũng đang bị hổng kiến thức môn Toán. Cậu có thể gợi ý tụi mình cùng làm gì không?',
        tag: '💙 Đã đồng cảm — Hãy đề xuất hỗ trợ cụ thể',
      );
      _chips = [
        '📚 Tụi mình lập nhóm 2 người cùng ôn lại kiến thức gốc môn Toán nhé!',
        '🛡️ Ngày mai nếu ai còn gọi cậu là kẻ đội sổ, mình sẽ đứng cạnh nói rõ để họ dừng lại và báo thầy cô!',
      ];
    } else {
      _emotion = '😟 Lo lắng';
      reply = _RealMsg(
        isNpc: true,
        text: 'Mình biết cậu muốn góp ý cho mình... nhưng thật ra mỗi tối mình cũng thức đến 1-2 giờ sáng làm bài chứ không hề lười. Điều làm mình buồn nhất là mọi người phủ nhận công sức của mình.',
        tag: '💡 Hãy lắng nghe & công nhận nỗ lực trước',
      );
    }

    _turn++;
    setState(() => _messages.add(reply));
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1935),
        title: const Text('🎬 Xử Lí Tình Huống Thật', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_isPlaying ? Icons.stop_circle : Icons.volume_up_rounded, color: const Color(0xFF7EF7C2)),
            onPressed: _isPlaying ? () => _player.stop() : _playOriginalAudio,
            tooltip: 'Phát lại giọng thật gốc',
          ),
        ],
      ),
      body: Column(
        children: [
          // Khung ảnh nhân vật thật + Nút phát âm thanh gốc
          Container(
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1C36),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _isPlaying ? const Color(0xFF7EF7C2) : Colors.white24, width: 1.5),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/real_poster.jpg', width: 88, height: 112, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Minh Quân (Lớp 10)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFFFFE49E))),
                      const SizedBox(height: 4),
                      Text('Trạng thái: $_emotion', style: const TextStyle(fontSize: 12.5, color: Color(0xFF7EF7C2))),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _isPlaying ? () => _player.stop() : _playOriginalAudio,
                        icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, size: 18),
                        label: Text(_isPlaying ? 'Đang phát giọng thật...' : '▶ Nghe giọng thật gốc'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF157F6A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Nhật ký đối thoại nối tiếp
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                return Align(
                  alignment: m.isNpc ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(11),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                    decoration: BoxDecoration(
                      color: m.isNpc
                          ? (m.isWarn ? const Color(0xFF4D1422) : const Color(0xFF123254))
                          : const Color(0xFF3A3018),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: m.isWarn
                            ? const Color(0xFFFF7B7B)
                            : m.isGood
                                ? const Color(0xFF7EF7C2)
                                : Colors.white24,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                        if (m.tag != null) ...[
                          const SizedBox(height: 5),
                          Text(m.tag!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: m.isWarn ? const Color(0xFFFFB8B8) : const Color(0xFF7EF7C2))),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Gợi ý & ô nhập phản hồi
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF0A1630),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _chips.map((c) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          label: Text(c.length > 42 ? '${c.substring(0, 42)}...' : c, style: const TextStyle(fontSize: 11.5)),
                          onPressed: () => _send(c),
                        ),
                      )).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          decoration: InputDecoration(
                            hintText: 'Nhập lời phản hồi với Minh Quân...',
                            filled: true,
                            fillColor: const Color(0xFF040D20),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _send(),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7EF7C2), foregroundColor: Colors.black),
                        child: const Text('Gửi', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// 3. MÀN HÌNH 3D TƯƠNG TÁC (XOAY 360° + DI CHUYỂN + 6 MÀN)
// =====================================================
class Stage3DScreen extends StatefulWidget {
  final int initialStageIdx;
  const Stage3DScreen({super.key, required this.initialStageIdx});

  @override
  State<Stage3DScreen> createState() => _Stage3DScreenState();
}

class _Stage3DScreenState extends State<Stage3DScreen> with SingleTickerProviderStateMixin {
  late int _stageIdx;
  late AnimationController _loopCtrl;
  final TextEditingController _msgCtrl = TextEditingController();

  double _camX = 0.0, _camY = 2.0, _camZ = 5.8;
  double _yaw = 0.0, _pitch = -0.08;
  int _timeOfDay = 0; // 0: Sáng, 1: Hoàng hôn, 2: Đêm
  bool _dockExpanded = true;

  String _dialogue = '';
  String _emotionIcon = '😟';

  StageData get _stage => kStages[_stageIdx];

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
    _loadStage(widget.initialStageIdx);
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _loadStage(int idx) {
    setState(() {
      _stageIdx = idx;
      _camX = 0.0;
      _camZ = 5.8;
      _yaw = 0.0;
      _pitch = -0.08;
      _dialogue = _stage.intro;
      _emotionIcon = AppState.finishedStages.contains(_stage.id) ? '😊' : '😟';
    });
  }

  void _moveCamera(double forward, double strafe) {
    setState(() {
      _camX = (_camX + (-math.sin(_yaw) * forward + math.cos(_yaw) * strafe) * 0.65).clamp(-8.0, 8.0);
      _camZ = (_camZ + (-math.cos(_yaw) * forward - math.sin(_yaw) * strafe) * 0.65).clamp(-6.0, 9.0);
    });
  }

  void _sendReply([String? preset]) {
    final text = (preset ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    final lower = text.toLowerCase();
    final harmful = ['tự lo', 'kệ đi', 'chuyện nhỏ', 'làm quá', 'lười', 'nhút nhát', 'vô dụng', 'đánh lại', 'yếu đuối'];
    if (harmful.any((w) => lower.contains(w))) {
      setState(() {
        _emotionIcon = '😭';
        _dialogue = _stage.hurtReply;
      });
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => ConsequenceDialog(stage: _stage, playerMsg: text),
      );
      return;
    }

    final hasEmpathy = ['hiểu', 'thông cảm', 'tin bạn', 'không có lỗi', 'lắng nghe', 'cố gắng'].any((w) => lower.contains(w));
    final hasSupport = ['đi cùng', 'cùng bạn', 'giúp bạn', 'hỗ trợ', 'thầy cô', 'chia sẻ'].any((w) => lower.contains(w));

    if (hasEmpathy && hasSupport && text.split(RegExp(r'\s+')).length >= 10) {
      setState(() {
        _emotionIcon = '😊';
        _dialogue = _stage.supportReply;
        if (!AppState.finishedStages.contains(_stage.id)) {
          AppState.finishedStages.add(_stage.id);
          AppState.affection += _stage.reward;
          if (_stageIdx + 1 < kStages.length && AppState.unlockedStageIdx < _stageIdx + 1) {
            AppState.unlockedStageIdx = _stageIdx + 1;
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('🎉 Đã mở cổng qua ${_stage.shortName}! (+${_stage.reward} ❤️)')));
      return;
    }

    if (lower.contains('?') || lower.contains('chuyện gì') || lower.contains('thế nào')) {
      String ans = _stage.qaKnowledge['why']!;
      if (lower.contains('cảm thấy') || lower.contains('thế nào')) ans = _stage.qaKnowledge['feeling']!;
      else if (lower.contains('sợ') || lower.contains('lo')) ans = _stage.qaKnowledge['fear']!;
      else if (lower.contains('cần') || lower.contains('giúp')) ans = _stage.qaKnowledge['need']!;
      setState(() {
        _emotionIcon = '🙂';
        _dialogue = ans;
      });
      return;
    }

    setState(() {
      _dialogue = 'Mình nghe bạn nói rồi, nhưng mình vẫn còn rối lắm... Bạn có thể chia sẻ xem bạn hiểu cảm xúc của mình thế nào và tụi mình có thể cùng làm gì không?';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCleared = AppState.finishedStages.contains(_stage.id);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1935),
        title: Text(_stage.shortName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_timeOfDay == 0 ? Icons.wb_sunny : _timeOfDay == 1 ? Icons.wb_twilight : Icons.nightlight_round, color: const Color(0xFFFFD17A)),
            onPressed: () => setState(() => _timeOfDay = (_timeOfDay + 1) % 3),
            tooltip: 'Đổi Sáng / Hoàng hôn / Đêm',
          ),
          IconButton(
            icon: const Icon(Icons.movie_filter, color: Color(0xFF7EF7C2)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RealScenarioScreen())),
            tooltip: 'Tình huống thật',
          ),
          Center(child: Padding(padding: const EdgeInsets.only(right: 10), child: Text('❤️ ${AppState.affection}', style: const TextStyle(color: Color(0xFFFFD17A), fontWeight: FontWeight.bold)))),
        ],
      ),
      body: Stack(
        children: [
          // Khung cảnh 3D toàn màn hình — vuốt để xoay camera 360°
          GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                _yaw -= d.delta.dx * 0.008;
                _pitch = (_pitch - d.delta.dy * 0.005).clamp(-0.55, 0.45);
              });
            },
            child: AnimatedBuilder(
              animation: _loopCtrl,
              builder: (_, __) => CustomPaint(
                size: Size.infinite,
                painter: World3DPainter(
                  stageIdx: _stageIdx,
                  camX: _camX,
                  camY: _camY,
                  camZ: _camZ,
                  yaw: _yaw,
                  pitch: _pitch,
                  animT: _loopCtrl.value * 10.0,
                  timeOfDay: _timeOfDay,
                  isCleared: isCleared,
                  npcShirt: _stage.shirtColor,
                  npcName: _stage.person,
                  emotionIcon: _emotionIcon,
                ),
              ),
            ),
          ),

          // Thanh chọn 6 màn trên cùng
          Positioned(
            top: 6,
            left: 8,
            right: 8,
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: kStages.length,
                itemBuilder: (_, i) {
                  final s = kStages[i];
                  final unlocked = i <= AppState.unlockedStageIdx || AppState.finishedStages.contains(s.id);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${AppState.finishedStages.contains(s.id) ? "✅" : unlocked ? "🔓" : "🔒"} Màn ${i + 1}', style: const TextStyle(fontSize: 11.5)),
                      selected: i == _stageIdx,
                      onSelected: unlocked ? (_) => _loadStage(i) : null,
                    ),
                  );
                },
              ),
            ),
          ),

          // Cụm nút di chuyển trong thế giới 3D (góc trái)
          Positioned(
            left: 10,
            bottom: _dockExpanded ? 215 : 70,
            child: Column(
              children: [
                _padBtn(Icons.arrow_upward, () => _moveCamera(1, 0)),
                Row(
                  children: [
                    _padBtn(Icons.arrow_back, () => _moveCamera(0, -1)),
                    const SizedBox(width: 28),
                    _padBtn(Icons.arrow_forward, () => _moveCamera(0, 1)),
                  ],
                ),
                _padBtn(Icons.arrow_downward, () => _moveCamera(-1, 0)),
              ],
            ),
          ),

          // Hộp thoại dưới cùng (có nút thu gọn để ngắm cảnh 3D)
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xEB08142C),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF6EE7FF).withOpacity(0.5)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${_stage.person} · $_emotionIcon', style: const TextStyle(color: Color(0xFFFFD17A), fontWeight: FontWeight.bold, fontSize: 13))),
                      if (isCleared && _stageIdx < kStages.length - 1)
                        TextButton(
                          onPressed: () => _loadStage(_stageIdx + 1),
                          child: Text('Qua Màn ${_stageIdx + 2} ➔', style: const TextStyle(color: Color(0xFF3BF3C5), fontWeight: FontWeight.bold)),
                        ),
                      TextButton(
                        onPressed: () => setState(() => _dockExpanded = !_dockExpanded),
                        child: Text(_dockExpanded ? '▼ Thu gọn' : '▲ Mở thoại', style: const TextStyle(color: Color(0xFF6EE7FF), fontSize: 12)),
                      ),
                    ],
                  ),
                  if (_dockExpanded) ...[
                    Text(_dialogue, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.35)),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _chip('❓ Chuyện gì xảy ra?', 'Bạn kể rõ hơn chuyện gì đã xảy ra được không?'),
                          _chip('💭 Bạn thấy thế nào?', 'Lúc này trong lòng bạn đang cảm thấy thế nào?'),
                          _chip('💙 Đồng cảm & Hỗ trợ', 'Mình hiểu cảm giác của bạn lúc này, bạn không có lỗi gì cả. Để mình đi cùng và hỗ trợ bạn giải quyết chuyện này nhé!'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            decoration: InputDecoration(
                              hintText: 'Vuốt màn hình để xoay 3D · Nhập lời động viên...',
                              filled: true,
                              fillColor: const Color(0xFF040D20),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onSubmitted: (_) => _sendReply(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () => _sendReply(),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6EE7FF), foregroundColor: Colors.black),
                          child: const Text('Gửi', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _padBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle, border: Border.all(color: Colors.white38)),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }

  Widget _chip(String label, String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(label: Text(label, style: const TextStyle(fontSize: 11)), onPressed: () => _sendReply(text)),
    );
  }
}

// =====================================================
// DIALOG HẬU QUẢ TÂM LÝ
// =====================================================
class ConsequenceDialog extends StatefulWidget {
  final StageData stage;
  final String playerMsg;
  const ConsequenceDialog({super.key, required this.stage, required this.playerMsg});

  @override
  State<ConsequenceDialog> createState() => _ConsequenceDialogState();
}

class _ConsequenceDialogState extends State<ConsequenceDialog> {
  int _sec = 4;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_sec > 0) {
        if (mounted) setState(() => _sec--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF380C18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFFF6B6B), width: 2)),
      title: Text('⚠️ Hệ Quả Tâm Lý · Màn ${widget.stage.index + 1}', style: const TextStyle(color: Color(0xFFFFD6D6), fontSize: 16)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lời bạn nói: "${widget.playerMsg}"', style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            Text('Nội tâm ${widget.stage.person}: ${widget.stage.innerThought}', style: const TextStyle(color: Color(0xFFFFD17A))),
            const SizedBox(height: 6),
            Text('❌ Điểm mù: ${widget.stage.blindSpot}'),
            const SizedBox(height: 6),
            Text('💡 Hướng dẫn: ${widget.stage.retryGuide}', style: const TextStyle(color: Color(0xFF6EE7FF))),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: _sec == 0 ? () => Navigator.pop(context) : null,
          child: Text(_sec > 0 ? 'Đọc kỹ hậu quả ($_sec)' : '🔄 Xử Lý Lại'),
        ),
      ],
    );
  }
}

// =====================================================
// 4. KHO ĐỒ 3D & KHẢO SÁT 28 CÂU IRI
// =====================================================
class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});
  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  final Map<String, List<String>> _catalog = {
    'Mũ': ['Mũ Trắng Trái Tim & Tai Nghe', 'Mũ Lưỡi Trai Cyan', 'Mũ Tai Bèo Nắng Sớm', 'Tai Nghe Cyber Neon', 'Vương Miện Đại Sứ'],
    'Áo': ['Áo Sơ Mi Oversize Cà Vạt Sọc', 'Áo Đồng Phục Sơ Mi Xanh', 'Áo Hoodie Năng Động', 'Áo Khoác Bomber Tím'],
    'Quần': ['Chân Váy Xếp Ly Trắng', 'Quần Tây Học Đường', 'Quần Jeans Xanh', 'Quần Jogger Thể Thao'],
    'Giày': ['Giày Sneaker Cổ Cao Đan Dây', 'Giày Học Sinh Đen', 'Giày Bóng Rổ Đỏ', 'Giày Phát Sáng Neon'],
    'Phụ kiện': ['Túi Đeo Chéo Gấu Dâu Hồng', 'Balo Học Sinh Xanh', 'Kính Gọng Tròn Tri Thức', 'Cánh Thiên Thần Đồng Cảm'],
  };
  String _cat = 'Mũ';

  @override
  Widget build(BuildContext context) {
    final items = _catalog[_cat]!;
    return Scaffold(
      appBar: AppBar(title: const Text('🎒 Kho Đồ 3D'), backgroundColor: const Color(0xFF0A1935)),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(10),
            child: Row(
              children: _catalog.keys.map((k) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(k), selected: _cat == k, onSelected: (_) => setState(() => _cat = k)),
              )).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                final eq = AppState.playerLoadout[_cat] == item;
                return Card(
                  color: eq ? const Color(0xFF1A3A5C) : const Color(0xFF0E1935),
                  child: ListTile(
                    title: Text(item, style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: eq
                        ? const Chip(label: Text('Đang mặc'), backgroundColor: Color(0xFF3BF3C5), labelStyle: TextStyle(color: Colors.black))
                        : ElevatedButton(onPressed: () => setState(() => AppState.playerLoadout[_cat] = item), child: const Text('Mặc')),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class IRISurveyScreen extends StatefulWidget {
  const IRISurveyScreen({super.key});
  @override
  State<IRISurveyScreen> createState() => _IRISurveyScreenState();
}

class _IRISurveyScreenState extends State<IRISurveyScreen> {
  bool _isPost = false;
  final List<String> _questions = const [
    'Tôi thường thử nhìn một bất đồng từ quan điểm của tất cả những người liên quan.',
    'Trước khi phê phán ai đó, tôi cố gắng đặt mình vào vị trí của họ.',
    'Tôi thường cho rằng chỉ có cách nhìn của mình là hợp lý.',
    'Tôi có thể hình dung một sự việc sẽ được hiểu khác đi từ góc nhìn của người khác.',
    'Tôi cố gắng hiểu cả hai phía trước khi quyết định ai đúng.',
    'Tôi khó xem xét một vấn đề từ góc nhìn khác với mình.',
    'Khi có bất đồng, tôi cố gắng tìm hiểu lý do phía bên kia suy nghĩ như vậy.',
    'Tôi thường xúc động khi thấy người khác gặp hoàn cảnh khó khăn.',
    'Tôi cảm thấy thương cảm với người ít có cơ hội tự bảo vệ mình.',
    'Tôi ít bận tâm khi người khác buồn vì chuyện xảy ra với họ.',
    'Tôi quan tâm đến cảm xúc của người bị bỏ quên trong một nhóm.',
    'Tôi muốn giúp khi thấy ai đó bị đối xử thiếu công bằng.',
    'Tôi dễ nhận ra khi lời nói của mình có thể làm người khác tổn thương.',
    'Tôi thường muốn tìm cách an ủi người đang thất vọng.',
    'Tôi dễ thấy bất an khi chứng kiến xung đột giữa những người khác.',
    'Trong tình huống căng thẳng, tôi đôi khi khó giữ bình tĩnh để suy nghĩ.',
    'Tôi có thể bình tĩnh cân nhắc lựa chọn khi người xung quanh hoảng hốt.',
    'Tôi thường bối rối khi đối diện trực tiếp với cảm xúc mạnh của người khác.',
    'Tôi vẫn có thể lắng nghe khi người khác kể chuyện khiến họ đau buồn.',
    'Tôi bị cuốn vào sự lo lắng của người khác đến mức khó tập trung.',
    'Khi có mâu thuẫn, tôi thường đủ bình tĩnh để tìm bước tiếp theo an toàn.',
    'Khi đọc truyện hoặc xem phim, tôi thường tưởng tượng mình là một nhân vật.',
    'Tôi dễ bị cuốn vào cảm xúc và hoàn cảnh của nhân vật trong câu chuyện.',
    'Tôi thường hình dung mình sẽ phản ứng ra sao nếu ở trong một tình huống hư cấu.',
    'Tôi có thể tưởng tượng cuộc sống sẽ như thế nào nếu mình lớn lên trong hoàn cảnh rất khác.',
    'Tôi dễ hình dung khung cảnh và trải nghiệm của nhân vật khi đọc một câu chuyện.',
    'Tôi thường suy nghĩ về những điều nhân vật có thể đang cảm nhận dù câu chuyện không nói rõ.',
    'Tôi ít khi tưởng tượng mình ở trong hoàn cảnh của nhân vật trong truyện hoặc phim.',
  ];
  static const Set<int> _rev = {2, 5, 9, 16, 18, 22, 26};

  @override
  Widget build(BuildContext context) {
    final ans = _isPost ? AppState.iriPost : AppState.iriPre;
    return Scaffold(
      appBar: AppBar(title: const Text('📋 Khảo Sát 28 Câu IRI'), backgroundColor: const Color(0xFF0A1935)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(child: ChoiceChip(label: const Center(child: Text('IRI Trước')), selected: !_isPost, onSelected: (_) => setState(() => _isPost = false))),
                const SizedBox(width: 8),
                Expanded(child: ChoiceChip(label: const Center(child: Text('IRI Sau')), selected: _isPost, onSelected: (_) => setState(() => _isPost = true))),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _questions.length,
              itemBuilder: (_, i) => Card(
                color: const Color(0xFF0E1935),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${_questions[i]}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(5, (v) => ChoiceChip(
                          label: Text('${v + 1}'),
                          selected: ans[i] == v + 1,
                          onSelected: (_) => setState(() => ans[i] = v + 1),
                        )),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12),
        child: ElevatedButton(
          onPressed: () {
            final vals = <int>[];
            for (int i = 0; i < ans.length; i++) {
              if (ans[i] != null) vals.add(_rev.contains(i) ? 6 - ans[i]! : ans[i]!);
            }
            final mean = vals.isEmpty ? 'Chưa có' : '${(vals.reduce((a, b) => a + b) / vals.length).toStringAsFixed(2)} / 5.0';
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: const Color(0xFF0E1935),
                title: Text(_isPost ? '✅ Kết quả IRI Sau' : '✅ Kết quả IRI Trước'),
                content: Text('Đã trả lời: ${vals.length}/28 câu\nĐiểm trung bình: $mean'),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
              ),
            );
          },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3BF3C5), foregroundColor: Colors.black, minimumSize: const Size(0, 48)),
          child: const Text('💾 Xem Điểm & Lưu Khảo Sát', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
