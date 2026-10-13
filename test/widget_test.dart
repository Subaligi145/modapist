import 'package:flutter_test/flutter_test.dart';
import 'package:gardirop/durum.dart';
import 'package:gardirop/katalog_verisi.dart';
import 'package:gardirop/modeller.dart';

void main() {
  test('üyelik hakları doğru sayılır', () {
    final d = UygulamaDurumu();
    expect(d.uyelikHakkiVar, isFalse);
    d.planSec(Plan.mini);
    expect(d.uyelikHakkiVar, isTrue);
    final k = d.kirala(
        kiyafet: katalog.first,
        beden: '38',
        tarih: DateTime.now().add(const Duration(days: 10)),
        gun: 4,
        guvence: true,
        uyelikle: true);
    expect(k.ucret, UygulamaDurumu.guvenceUcreti);
    expect(d.uyelikHakkiVar, isFalse);
  });

  test('sınırsız planda aynı anda 2 parça', () {
    final d = UygulamaDurumu()..planSec(Plan.sinirsiz);
    for (var i = 0; i < 2; i++) {
      d.kirala(
          kiyafet: katalog[i],
          beden: 'M',
          tarih: DateTime.now().add(const Duration(days: 10)),
          gun: 8,
          guvence: false,
          uyelikle: true);
    }
    expect(d.uyelikHakkiVar, isFalse);
    d.kiralamalar.first.durum = KiraDurumu.tamamlandi;
    expect(d.uyelikHakkiVar, isTrue);
  });
}
