import 'package:cloud_firestore/cloud_firestore.dart';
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

  factory Kiyafet.fromMap(String id, Map<String, dynamic> m) => Kiyafet(
    id: id,
    ad: m['ad'],
    marka: m['marka'],
    kategori: m['kategori'],
    cinsiyet: Cinsiyet.values.byName(m['cinsiyet']),
    siluet: Siluet.values.byName(m['siluet']),
    etkinlikler: [
      for (final e in m['etkinlikler'] as List) Etkinlik.values.byName(e),
    ],
    bedenler: List<String>.from(m['bedenler']),
    renk: Color(m['renk']),
    renkAdi: m['renkAdi'],
    perakende: m['perakende'],
    kira4: m['kira4'],
    kira8: m['kira8'],
    aciklama: m['aciklama'],
    puan: (m['puan'] as num?)?.toDouble() ?? 4.7,
    yorumSayisi: m['yorumSayisi'] ?? 0,
  );
}

/// Bir kıyafetin beden bazında stoğu. Müsait = toplam - kirada;
/// bakımdaki (hasarlı dönen) parçalar toplama dahil değildir.
class Stok {
  const Stok({
    this.toplam = const {},
    this.kirada = const {},
    this.bakimda = const {},
  });

  final Map<String, int> toplam;
  final Map<String, int> kirada;
  final Map<String, int> bakimda;

  int musait(String beden) => (toplam[beden] ?? 0) - (kirada[beden] ?? 0);

  static Map<String, int> _sayilar(Object? m) => {
    for (final e in (m as Map? ?? {}).entries) e.key as String: e.value as int,
  };

  factory Stok.fromMap(Map<String, dynamic> m) => Stok(
    toplam: _sayilar(m['toplam']),
    kirada: _sayilar(m['kirada']),
    bakimda: _sayilar(m['bakimda']),
  );
}

enum Plan {
  yok('Üyelik yok', 0, 0, 'Her kiralamada ayrı ödeme'),
  mini('Mini', 599, 1, 'Ayda 1 parça · 4 gün kullanım'),
  gece('Gece', 999, 2, 'Ayda 2 parça · 8 gün kullanım'),
  sinirsiz(
    'Sınırsız',
    1699,
    99,
    'Aynı anda 2 parça · istediğin kadar değiştir',
  );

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

/// Malın el değiştirdiği anlar. Her birinde malı o an elinde tutan taraf
/// video çeker; hasar anlaşmazlığında kimin elinde hasar gördüğü buradan
/// anlaşılır.
enum VideoAni {
  gonderim('Paketleme', 'Kargoya verilmeden önce', satici: true),
  teslimAlim('Kutu açılışı', 'Müşteri teslim alırken'),
  iadeGonderim('İade paketleme', 'Müşteri iadeye verirken'),
  iadeAlim('İade açılışı', 'Depo iadeyi açarken', satici: true);

  const VideoAni(this.ad, this.aciklama, {this.satici = false});
  final String ad;
  final String aciklama;

  /// Videoyu satıcı (yönetici) mı çekiyor, müşteri mi.
  final bool satici;

  /// Storage'daki dosya yolu; kurallar bu biçimi doğrular.
  String dosyaYolu(String kiralamaId, int zaman) =>
      'kiralamalar/$kiralamaId/${name}_$zaman';
}

class VideoKaydi {
  const VideoKaydi({required this.yol, required this.uid, required this.zaman});

  final String yol;
  final String uid;
  final DateTime zaman;

  factory VideoKaydi.fromMap(Map<String, dynamic> m) => VideoKaydi(
    yol: m['yol'],
    uid: m['uid'],
    zaman: (m['zaman'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );
}

class Kiralama {
  Kiralama({
    required this.id,
    required this.uid,
    required this.musteriAd,
    required this.kiyafetId,
    required this.beden,
    required this.etkinlikTarihi,
    required this.gun,
    required this.ucret,
    required this.uyelikle,
    required this.guvence,
    required this.olusturma,
    this.durum = KiraDurumu.hazirlaniyor,
    this.hasarli = false,
    this.videolar = const {},
  });

  final String id;
  final String uid;
  final String musteriAd;
  final String kiyafetId;
  final String beden;
  final DateTime etkinlikTarihi;
  final int gun;
  final int ucret;
  final bool uyelikle;
  final bool guvence;
  final DateTime olusturma;
  final KiraDurumu durum;
  final bool hasarli;
  final Map<VideoAni, VideoKaydi> videolar;

  bool videoVar(VideoAni an) => videolar.containsKey(an);

  /// Kıyafet etkinlikten 2 gün önce teslim edilir.
  DateTime get teslim => etkinlikTarihi.subtract(const Duration(days: 2));
  DateTime get iade => teslim.add(Duration(days: gun));
  bool get aktif => durum != KiraDurumu.tamamlandi;

  /// Müşteride olup iade günü geçmişse kaç gün geciktiği (yoksa 0).
  int gecikmeGunu(DateTime simdi) {
    if (durum != KiraDurumu.teslimEdildi) return 0;
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final fark = bugun.difference(iade).inDays;
    return fark > 0 ? fark : 0;
  }

  /// Yeni kiralama belgesi (olusturma sunucu saatiyle ayrıca yazılır).
  Map<String, dynamic> yeniBelge() => {
    'uid': uid,
    'musteriAd': musteriAd,
    'kiyafetId': kiyafetId,
    'beden': beden,
    'tarih': Timestamp.fromDate(etkinlikTarihi),
    'gun': gun,
    'ucret': ucret,
    'uyelikle': uyelikle,
    'guvence': guvence,
    'durum': durum.name,
  };

  /// Tarih hesapları gün bazında yapılır; saat kısmı atılır.
  static DateTime _gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

  factory Kiralama.fromMap(String id, Map<String, dynamic> j) => Kiralama(
    id: id,
    uid: j['uid'],
    musteriAd: j['musteriAd'] ?? '',
    kiyafetId: j['kiyafetId'],
    beden: j['beden'],
    etkinlikTarihi: _gunBasi((j['tarih'] as Timestamp).toDate()),
    gun: j['gun'],
    ucret: j['ucret'],
    uyelikle: j['uyelikle'],
    guvence: j['guvence'],
    // Sunucu saati henüz gelmediyse (yazma sürüyor) şimdiki zaman.
    olusturma: (j['olusturma'] as Timestamp?)?.toDate() ?? DateTime.now(),
    durum: KiraDurumu.values.byName(j['durum']),
    hasarli: j['hasarli'] ?? false,
    videolar: {
      for (final e in (j['videolar'] as Map? ?? {}).entries)
        // Bilinmeyen anahtarlar (eski/yeni sürümden) atlanır.
        ?VideoAni.values.asNameMap()[e.key]: VideoKaydi.fromMap(
          Map<String, dynamic>.from(e.value),
        ),
    },
  );
}

/// Üyelik haklarının hesabı (Firebase'den bağımsız, test edilebilir).
class UyelikHakki {
  const UyelikHakki(this.plan, this.kiralamalar);

  final Plan plan;
  final List<Kiralama> kiralamalar;

  /// Bu ay üyelikle açılan kiralama sayısı.
  int buAyKullanilan(DateTime simdi) => kiralamalar
      .where(
        (k) =>
            k.uyelikle &&
            k.olusturma.year == simdi.year &&
            k.olusturma.month == simdi.month,
      )
      .length;

  int get aktifUyelikKiralamasi =>
      kiralamalar.where((k) => k.uyelikle && k.aktif).length;

  bool hakVar(DateTime simdi) {
    switch (plan) {
      case Plan.yok:
        return false;
      case Plan.sinirsiz:
        return aktifUyelikKiralamasi < 2;
      case Plan.mini:
      case Plan.gece:
        return buAyKullanilan(simdi) < plan.aylikHak;
    }
  }

  String aciklama(DateTime simdi) {
    switch (plan) {
      case Plan.yok:
        return 'Üyeliğin yok';
      case Plan.sinirsiz:
        return 'Elinde ${2 - aktifUyelikKiralamasi} boş yer var';
      case Plan.mini:
      case Plan.gece:
        final kalan = (plan.aylikHak - buAyKullanilan(simdi)).clamp(0, 99);
        return 'Bu ay $kalan kiralama hakkın kaldı';
    }
  }
}
