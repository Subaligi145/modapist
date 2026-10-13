import 'package:flutter/material.dart';

enum Etkinlik {
  dugun('Düğün', Icons.favorite),
  nisan('Nişan', Icons.diamond_outlined),
  kina('Kına', Icons.local_florist_outlined),
  mezuniyet('Mezuniyet', Icons.school_outlined),
  balo('Balo', Icons.nightlife_outlined),
  davet('Davet', Icons.wine_bar_outlined);

  const Etkinlik(this.ad, this.ikon);
  final String ad;
  final IconData ikon;
}

enum Cinsiyet { kadin, erkek }

enum Siluet { uzunAbiye, kisaElbise, bindalli, takim, smokin }

class Kiyafet {
  const Kiyafet({
    required this.id,
    required this.ad,
    required this.marka,
    required this.kategori,
    required this.cinsiyet,
    required this.siluet,
    required this.etkinlikler,
    required this.bedenler,
    required this.renk,
    required this.renkAdi,
    required this.perakende,
    required this.kira4,
    required this.kira8,
    required this.aciklama,
    this.puan = 4.7,
    this.yorumSayisi = 0,
  });

  final String id;
  final String ad;
  final String marka;
  final String kategori;
  final Cinsiyet cinsiyet;
  final Siluet siluet;
  final List<Etkinlik> etkinlikler;
  final List<String> bedenler;
  final Color renk;
  final String renkAdi;
  final int perakende;
  final int kira4;
  final int kira8;
  final String aciklama;
  final double puan;
  final int yorumSayisi;

  int kira(int gun) => gun == 8 ? kira8 : kira4;
  int get indirimYuzde => (100 - kira4 * 100 / perakende).round();
}

enum Plan {
  yok('Üyelik yok', 0, 0, 'Her kiralamada ayrı ödeme'),
  mini('Mini', 599, 1, 'Ayda 1 parça · 4 gün kullanım'),
  gece('Gece', 999, 2, 'Ayda 2 parça · 8 gün kullanım'),
  sinirsiz('Sınırsız', 1699, 99,
      'Aynı anda 2 parça · istediğin kadar değiştir');

  const Plan(this.ad, this.aylik, this.aylikHak, this.ozet);
  final String ad;
  final int aylik;
  final int aylikHak;
  final String ozet;

  int get gun => this == Plan.mini ? 4 : 8;
}

enum KiraDurumu {
  hazirlaniyor('Hazırlanıyor', Icons.inventory_2_outlined),
  kargoda('Kargoda', Icons.local_shipping_outlined),
  teslimEdildi('Sende', Icons.checkroom),
  iadeBekleniyor('İade kargosu bekleniyor', Icons.assignment_return_outlined),
  tamamlandi('Tamamlandı', Icons.check_circle_outline);

  const KiraDurumu(this.ad, this.ikon);
  final String ad;
  final IconData ikon;
}

class Kiralama {
  Kiralama({
    required this.id,
    required this.kiyafetId,
    required this.beden,
    required this.etkinlikTarihi,
    required this.gun,
    required this.ucret,
    required this.uyelikle,
    required this.guvence,
    this.durum = KiraDurumu.hazirlaniyor,
  });

  final String id;
  final String kiyafetId;
  final String beden;
  final DateTime etkinlikTarihi;
  final int gun;
  final int ucret;
  final bool uyelikle;
  final bool guvence;
  KiraDurumu durum;

  /// Kıyafet etkinlikten 2 gün önce teslim edilir.
  DateTime get teslim => etkinlikTarihi.subtract(const Duration(days: 2));
  DateTime get iade => teslim.add(Duration(days: gun));
  bool get aktif => durum != KiraDurumu.tamamlandi;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kiyafetId': kiyafetId,
        'beden': beden,
        'tarih': etkinlikTarihi.toIso8601String(),
        'gun': gun,
        'ucret': ucret,
        'uyelikle': uyelikle,
        'guvence': guvence,
        'durum': durum.name,
      };

  factory Kiralama.fromJson(Map<String, dynamic> j) => Kiralama(
        id: j['id'],
        kiyafetId: j['kiyafetId'],
        beden: j['beden'],
        etkinlikTarihi: DateTime.parse(j['tarih']),
        gun: j['gun'],
        ucret: j['ucret'],
        uyelikle: j['uyelikle'],
        guvence: j['guvence'],
        durum: KiraDurumu.values.byName(j['durum']),
      );
}
