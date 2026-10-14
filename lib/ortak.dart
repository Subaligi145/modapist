import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'durum.dart';
import 'modeller.dart';

const markaRengi = Color(0xFF6B2D5C);
const altinRengi = Color(0xFFC9A45C);

ThemeData temaOlustur() {
  final renkler = ColorScheme.fromSeed(
    seedColor: markaRengi,
    primary: markaRengi,
    secondary: altinRengi,
    surface: const Color(0xFFFBF7F4),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: renkler,
    scaffoldBackgroundColor: renkler.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: renkler.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Color(0xFF2A1A26),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

final _tlBicim = NumberFormat.decimalPattern('tr_TR');
String tl(int tutar) => '${_tlBicim.format(tutar)} ₺';

final tarihBicim = DateFormat('d MMMM y', 'tr_TR');
final kisaTarih = DateFormat('d MMM', 'tr_TR');

/// Fotoğraflar gelene kadar kıyafeti çizimle gösteren görsel.
class KiyafetGorseli extends StatelessWidget {
  const KiyafetGorseli(this.kiyafet, {super.key, this.yuvarlak = 18});

  final Kiyafet kiyafet;
  final double yuvarlak;

  @override
  Widget build(BuildContext context) {
    final r = kiyafet.renk;
    return ClipRRect(
      borderRadius: BorderRadius.circular(yuvarlak),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(r, Colors.white, 0.90)!,
              Color.lerp(r, Colors.white, 0.72)!,
            ],
          ),
        ),
        child: CustomPaint(
          painter: _SiluetCizici(kiyafet.siluet, r),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _SiluetCizici extends CustomPainter {
  _SiluetCizici(this.siluet, this.renk);

  final Siluet siluet;
  final Color renk;

  @override
  void paint(Canvas canvas, Size s) {
    // Çizimi kare bir alana sığdır.
    final kenar = s.shortestSide * 0.95;
    canvas.save();
    canvas.translate((s.width - kenar) / 2, (s.height - kenar) / 2);
    Offset p(double x, double y) => Offset(x * kenar, y * kenar);

    // Askı
    final aski = Paint()
      ..color = const Color(0xFF8A7B6E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = kenar * 0.012
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: p(0.5, 0.075), radius: kenar * 0.03),
      3.6,
      4.2,
      false,
      aski,
    );
    canvas.drawPath(
      Path()
        ..moveTo(p(0.5, 0.105).dx, p(0.5, 0.105).dy)
        ..lineTo(p(0.3, 0.2).dx, p(0.3, 0.2).dy)
        ..lineTo(p(0.7, 0.2).dx, p(0.7, 0.2).dy)
        ..close(),
      aski,
    );

    final govde = _govde(p);
    canvas.drawShadow(govde, Colors.black, kenar * 0.02, false);
    final dolgu = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(renk, Colors.white, 0.25)!,
          renk,
          Color.lerp(renk, Colors.black, 0.25)!,
        ],
      ).createShader(Offset.zero & Size(kenar, kenar));
    canvas.drawPath(govde, dolgu);
    _detay(canvas, p, kenar);
    canvas.restore();
  }

  Path _cokgen(List<Offset> noktalar) {
    final yol = Path()..moveTo(noktalar.first.dx, noktalar.first.dy);
    for (final n in noktalar.skip(1)) {
      yol.lineTo(n.dx, n.dy);
    }
    return yol..close();
  }

  Path _etek(
    Offset Function(double, double) p,
    double etekY,
    double genislik, {
    double belY = 0.48,
    List<Offset>? ust,
  }) {
    final yol = Path();
    final bas = ust ?? [p(0.43, 0.2), p(0.36, 0.22), p(0.37, 0.34)];
    yol.moveTo(bas.first.dx, bas.first.dy);
    for (final n in bas.skip(1)) {
      yol.lineTo(n.dx, n.dy);
    }
    yol.lineTo(p(0.41, belY).dx, p(0.41, belY).dy);
    yol.lineTo(p(0.5 - genislik, etekY).dx, p(0.5 - genislik, etekY).dy);
    final kontrol = p(0.5, etekY + 0.05);
    final sag = p(0.5 + genislik, etekY);
    yol.quadraticBezierTo(kontrol.dx, kontrol.dy, sag.dx, sag.dy);
    yol.lineTo(p(0.59, belY).dx, p(0.59, belY).dy);
    for (final n in bas.reversed) {
      final ayna = Offset(p(1, 0).dx - n.dx, n.dy);
      yol.lineTo(ayna.dx, ayna.dy);
    }
    yol.lineTo(p(0.5, 0.29).dx, p(0.5, 0.29).dy);
    return yol..close();
  }

  Path _govde(Offset Function(double, double) p) {
    switch (siluet) {
      case Siluet.uzunAbiye:
        return _etek(p, 0.93, 0.27);
      case Siluet.kisaElbise:
        return _etek(p, 0.70, 0.21);
      case Siluet.bindalli:
        return _etek(
          p,
          0.93,
          0.29,
          belY: 0.46,
          ust: [
            p(0.43, 0.2),
            p(0.3, 0.23),
            p(0.17, 0.56),
            p(0.25, 0.58),
            p(0.36, 0.36),
          ],
        );
      case Siluet.takim:
      case Siluet.smokin:
        final ceket = _cokgen([
          p(0.44, 0.2),
          p(0.29, 0.24),
          p(0.24, 0.62),
          p(0.31, 0.63),
          p(0.33, 0.42),
          p(0.32, 0.67),
          p(0.68, 0.67),
          p(0.67, 0.42),
          p(0.69, 0.63),
          p(0.76, 0.62),
          p(0.71, 0.24),
          p(0.56, 0.2),
        ]);
        final pantolon = _cokgen([
          p(0.35, 0.66),
          p(0.34, 0.95),
          p(0.47, 0.95),
          p(0.5, 0.73),
          p(0.53, 0.95),
          p(0.66, 0.95),
          p(0.65, 0.66),
        ]);
        return Path.combine(PathOperation.union, ceket, pantolon);
    }
  }

  void _detay(Canvas canvas, Offset Function(double, double) p, double k) {
    final altin = Paint()
      ..color = altinRengi
      ..style = PaintingStyle.stroke
      ..strokeWidth = k * 0.008;
    switch (siluet) {
      case Siluet.uzunAbiye:
      case Siluet.kisaElbise:
        // Bel kemeri
        canvas.drawLine(
          p(0.41, 0.48),
          p(0.59, 0.48),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..strokeWidth = k * 0.012,
        );
      case Siluet.bindalli:
        for (var i = 0; i < 4; i++) {
          final y = 0.56 + i * 0.09;
          final yol = Path()..moveTo(p(0.36 - i * 0.03, y).dx, p(0, y).dy);
          for (var j = 0; j <= 6; j++) {
            final x = 0.36 - i * 0.03 + j * (0.28 + i * 0.06) / 6;
            yol.quadraticBezierTo(
              p(x - 0.02, y - 0.03).dx,
              p(0, y - 0.03).dy,
              p(x, y).dx,
              p(x, y).dy,
            );
          }
          canvas.drawPath(yol, altin);
        }
        canvas.drawLine(
          p(0.41, 0.46),
          p(0.59, 0.46),
          altin..strokeWidth = k * 0.02,
        );
      case Siluet.takim:
      case Siluet.smokin:
        final gomlek = _cokgen([p(0.44, 0.2), p(0.5, 0.43), p(0.56, 0.2)]);
        canvas.drawPath(gomlek, Paint()..color = Colors.white);
        final yaka = Paint()
          ..color = siluet == Siluet.smokin
              ? const Color(0xFF3A3A3C)
              : Color.lerp(renk, Colors.black, 0.35)!;
        canvas.drawPath(
          _cokgen([p(0.44, 0.2), p(0.5, 0.45), p(0.4, 0.33)]),
          yaka,
        );
        canvas.drawPath(
          _cokgen([p(0.56, 0.2), p(0.5, 0.45), p(0.6, 0.33)]),
          yaka,
        );
        if (siluet == Siluet.smokin) {
          final papyon = Paint()..color = const Color(0xFF0A0A0A);
          canvas.drawPath(
            _cokgen([p(0.45, 0.215), p(0.5, 0.235), p(0.45, 0.255)]),
            papyon,
          );
          canvas.drawPath(
            _cokgen([p(0.55, 0.215), p(0.5, 0.235), p(0.55, 0.255)]),
            papyon,
          );
        } else {
          canvas.drawLine(
            p(0.5, 0.23),
            p(0.5, 0.42),
            Paint()
              ..color = altinRengi
              ..strokeWidth = k * 0.02,
          );
        }
        final dugme = Paint()..color = Colors.white.withValues(alpha: 0.7);
        canvas.drawCircle(p(0.5, 0.52), k * 0.008, dugme);
        canvas.drawCircle(p(0.5, 0.58), k * 0.008, dugme);
    }
  }

  @override
  bool shouldRepaint(_SiluetCizici eski) =>
      eski.siluet != siluet || eski.renk != renk;
}

class KiyafetKarti extends StatelessWidget {
  const KiyafetKarti(this.kiyafet, {super.key, required this.onTap});

  final Kiyafet kiyafet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final tema = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Hero(
                  tag: 'gorsel-${kiyafet.id}',
                  child: KiyafetGorseli(kiyafet),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.85),
                    ),
                    onPressed: () => durum.favoriDegistir(kiyafet.id),
                    icon: Icon(
                      durum.favoriMi(kiyafet.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: markaRengi,
                      size: 20,
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '%${kiyafet.indirimYuzde} tasarruf',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: markaRengi,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            kiyafet.marka.toUpperCase(),
            style: tema.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: Colors.black54,
            ),
          ),
          Text(
            kiyafet.ad,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.titleSmall,
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: tl(kiyafet.kira4),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(
                  text: ' / 4 gün',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BolumBasligi extends StatelessWidget {
  const BolumBasligi(this.baslik, {super.key, this.eylem, this.onEylem});

  final String baslik;
  final String? eylem;
  final VoidCallback? onEylem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              baslik,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (eylem != null)
            TextButton(onPressed: onEylem, child: Text(eylem!)),
        ],
      ),
    );
  }
}

class Yukleniyor extends StatelessWidget {
  const Yukleniyor({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Firebase hatalarını kullanıcıya gösterilecek Türkçe metne çevirir.
String hataMetni(Object hata) {
  final kod = hata is FirebaseException ? hata.code : '';
  return switch (kod) {
    'invalid-email' => 'E-posta adresi geçersiz.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'E-posta ya da şifre hatalı.',
    'email-already-in-use' => 'Bu e-postayla zaten bir hesap var.',
    'weak-password' => 'Şifre en az 6 karakter olmalı.',
    'permission-denied' =>
      'Bu işlem şu an yapılamıyor (stok değişmiş olabilir).',
    'unavailable' ||
    'network-request-failed' => 'Sunucuya ulaşılamadı. Bağlantını kontrol et.',
    'unauthorized' => 'Video yüklenemedi (dosya video değil ya da çok büyük).',
    _ => 'Bir şeyler ters gitti. Tekrar dene.',
  };
}

void mesajGoster(BuildContext context, String metin) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(metin)));
}
