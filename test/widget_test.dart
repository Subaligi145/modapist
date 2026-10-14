import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gardirop/modeller.dart';

Kiralama _kira({
  bool uyelikle = true,
  KiraDurumu durum = KiraDurumu.hazirlaniyor,
  DateTime? olusturma,
  DateTime? etkinlik,
  int gun = 4,
}) => Kiralama(
  id: 'x',
  uid: 'u',
  musteriAd: 'Elif',
  kiyafetId: 'k1',
  beden: '38',
  etkinlikTarihi: etkinlik ?? DateTime(2026, 10, 20),
  gun: gun,
  ucret: 0,
  uyelikle: uyelikle,
  guvence: false,
  olusturma: olusturma ?? DateTime(2026, 10, 5),
  durum: durum,
);

void main() {
  final simdi = DateTime(2026, 10, 13);

  test('mini plan ayda 1 kiralama hakkı verir', () {
    expect(const UyelikHakki(Plan.yok, []).hakVar(simdi), isFalse);
    expect(const UyelikHakki(Plan.mini, []).hakVar(simdi), isTrue);
    expect(UyelikHakki(Plan.mini, [_kira()]).hakVar(simdi), isFalse);
    // Geçen ayki kiralama bu ayın hakkını yemez.
    expect(
      UyelikHakki(Plan.mini, [
        _kira(olusturma: DateTime(2026, 9, 28)),
      ]).hakVar(simdi),
      isTrue,
    );
    // Üyeliksiz (ücretli) kiralama da hakkı yemez.
    expect(
      UyelikHakki(Plan.mini, [_kira(uyelikle: false)]).hakVar(simdi),
      isTrue,
    );
  });

  test('sınırsız planda aynı anda 2 parça', () {
    final iki = [_kira(), _kira()];
    expect(UyelikHakki(Plan.sinirsiz, iki).hakVar(simdi), isFalse);
    expect(
      UyelikHakki(Plan.sinirsiz, [
        _kira(),
        _kira(durum: KiraDurumu.tamamlandi),
      ]).hakVar(simdi),
      isTrue,
    );
  });

  test('gecikme yalnızca müşterideki parça için sayılır', () {
    // Etkinlik 20 Ekim -> teslim 18 Ekim -> 4 günle iade 22 Ekim.
    final k = _kira(durum: KiraDurumu.teslimEdildi);
    expect(k.iade, DateTime(2026, 10, 22));
    expect(k.gecikmeGunu(DateTime(2026, 10, 22, 23)), 0);
    expect(k.gecikmeGunu(DateTime(2026, 10, 25, 9)), 3);
    final kargoda = _kira(durum: KiraDurumu.iadeBekleniyor);
    expect(kargoda.gecikmeGunu(DateTime(2026, 10, 25)), 0);
  });

  test('stok müsait sayısı', () {
    final s = Stok.fromMap({
      'toplam': {'38': 2, '40': 1},
      'kirada': {'38': 1},
      'bakimda': {'40': 1},
    });
    expect(s.musait('38'), 1);
    expect(s.musait('40'), 1);
    expect(s.musait('42'), 0);
  });

  test('teslim videoları okunur, bilinmeyen anlar atlanır', () {
    final k = Kiralama.fromMap('r1', {
      'uid': 'u',
      'kiyafetId': 'k1',
      'beden': '38',
      'tarih': Timestamp.fromDate(DateTime(2026, 10, 20)),
      'gun': 4,
      'ucret': 0,
      'uyelikle': true,
      'guvence': false,
      'durum': 'teslimEdildi',
      'videolar': {
        'gonderim': {
          'yol': 'kiralamalar/r1/gonderim_1',
          'uid': 'depo',
          'zaman': Timestamp.fromDate(DateTime(2026, 10, 17, 9)),
        },
        'gelecekteBirAn': {'yol': 'x', 'uid': 'y'},
      },
    });
    expect(k.videolar.keys, [VideoAni.gonderim]);
    expect(k.videoVar(VideoAni.teslimAlim), isFalse);
    expect(k.videolar[VideoAni.gonderim]!.zaman, DateTime(2026, 10, 17, 9));
    expect(VideoAni.iadeAlim.dosyaYolu('r1', 5), 'kiralamalar/r1/iadeAlim_5');
  });
}
