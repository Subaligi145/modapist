import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import 'katalog.dart';
import 'urun_detay.dart';
import 'uyelik.dart';

class KesfetEkrani extends StatelessWidget {
  const KesfetEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    final tema = Theme.of(context);
    final populer = [...durum.katalog]
      ..sort((a, b) => b.yorumSayisi.compareTo(a.yorumSayisi));
    final selam = durum.ad.isEmpty ? 'Merhaba' : 'Merhaba ${durum.ad}';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$selam 👋', style: tema.textTheme.bodyLarge),
                      Text(
                        'Bu davette ne giyiyorsun?',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: markaRengi,
                  child: Icon(Icons.checkroom, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _UyelikAfisi(plan: durum.plan, hak: durum.hakAciklamasi),
          const BolumBasligi('Etkinliğine göre seç'),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: Etkinlik.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final e = Etkinlik.values[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => KatalogEkrani(etkinlik: e),
                    ),
                  ),
                  child: Ink(
                    width: 84,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(e.ikon, color: markaRengi, size: 28),
                        const SizedBox(height: 8),
                        Text(
                          e.ad,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          BolumBasligi(
            'En çok kiralananlar',
            eylem: 'Tümü',
            onEylem: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const KatalogEkrani())),
          ),
          SizedBox(
            height: 290,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: 6,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) => SizedBox(
                width: 170,
                child: KiyafetKarti(
                  populer[i],
                  onTap: () => urunAc(context, populer[i]),
                ),
              ),
            ),
          ),
          const BolumBasligi('Nasıl çalışır?'),
          const _Adim(
            1,
            Icons.search,
            'Seç',
            'Etkinliğine ve bedenine uygun kıyafeti bul, tarihini gir.',
          ),
          const _Adim(
            2,
            Icons.local_shipping_outlined,
            'Kapına gelsin',
            'Kuru temizlenmiş ve ütülü olarak etkinlikten 2 gün önce gelir.',
          ),
          const _Adim(
            3,
            Icons.auto_awesome,
            'Giy, parla',
            'Beden uymazsa ücretsiz değişim. Gönül rahatlığı için hasar güvencesi.',
          ),
          const _Adim(
            4,
            Icons.assignment_return_outlined,
            'Geri gönder',
            'Aynı kutuyla kargoya ver. Temizlik bizden.',
          ),
        ],
      ),
    );
  }
}

void urunAc(BuildContext context, Kiyafet k) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => UrunDetayEkrani(kiyafet: k)));

class _UyelikAfisi extends StatelessWidget {
  const _UyelikAfisi({required this.plan, required this.hak});

  final Plan plan;
  final String hak;

  @override
  Widget build(BuildContext context) {
    final uye = plan != Plan.yok;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const UyelikEkrani())),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [markaRengi, Color(0xFF3B1838)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uye ? '${plan.ad} üyesisin ✨' : 'GARDIROP ÜYELİĞİ',
                      style: const TextStyle(
                        color: altinRengi,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      uye ? hak : 'Her davete yeni bir kıyafet',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      uye
                          ? 'Üyeliğini yönet'
                          : 'Ayda ${tl(Plan.mini.aylik)}\'den başlayan planlar',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}

class _Adim extends StatelessWidget {
  const _Adim(this.no, this.ikon, this.baslik, this.metin);

  final int no;
  final IconData ikon;
  final String baslik;
  final String metin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: markaRengi.withValues(alpha: 0.1),
            child: Icon(ikon, color: markaRengi),
          ),
          title: Text(
            '$no. $baslik',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(metin),
        ),
      ),
    );
  }
}
