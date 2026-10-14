import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import 'katalog.dart';
import 'uyelik.dart';
import 'yonetim.dart';

class ProfilEkrani extends StatelessWidget {
  const ProfilEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final durum = DurumKapsami.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: markaRengi,
                child: Text(
                  durum.ad.isEmpty ? '?' : durum.ad[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 22),
                ),
              ),
              title: Text(
                durum.ad.isEmpty ? 'Adını ekle' : durum.ad,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                durum.plan == Plan.yok
                    ? 'Üyelik yok'
                    : '${durum.plan.ad} üyesi · ${durum.hakAciklamasi}',
              ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _adDuzenle(context, durum),
            ),
          ),
          const SizedBox(height: 8),
          if (durum.yonetici) ...[
            Card(
              color: const Color(0xFFF3E9F0),
              child: ListTile(
                leading: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: markaRengi,
                ),
                title: const Text(
                  'Yönetim paneli',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Gönderim, iade ve stok takibi'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const YonetimEkrani()),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Üyeliğim'),
                  subtitle: Text(
                    durum.plan == Plan.yok
                        ? 'Planları incele'
                        : '${durum.plan.ad} · ${tl(durum.plan.aylik)}/ay',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UyelikEkrani()),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.favorite_border),
                  title: const Text('Favorilerim'),
                  subtitle: Text('${durum.favoriler.length} kıyafet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const KatalogEkrani(sadeceFavoriler: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(
              'Beden profilim',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          Card(
            child: Column(
              children: [
                _BedenSatiri(
                  baslik: 'Kadın bedeni',
                  secenekler: const [
                    'XS',
                    'S',
                    'M',
                    'L',
                    'XL',
                    '34',
                    '36',
                    '38',
                    '40',
                    '42',
                    '44',
                  ],
                  secili: durum.kadinBeden,
                  onSec: (b) => durum.profilGuncelle(kadinBeden: b),
                ),
                const Divider(height: 1),
                _BedenSatiri(
                  baslik: 'Erkek bedeni',
                  secenekler: const ['44', '46', '48', '50', '52', '54'],
                  secili: durum.erkekBeden,
                  onSec: (b) => durum.profilGuncelle(erkekBeden: b),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(
              'Sık sorulanlar',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          const Card(
            child: Column(
              children: [
                _Sss(
                  'Kıyafet zarar görürse ne olur?',
                  'Hasar güvencesi aldıysan leke, küçük yırtık ve fermuar '
                      'arızaları için ek ücret ödemezsin. Güvence yoksa '
                      'onarım bedeli kıyafetin değerine göre hesaplanır.',
                ),
                _Sss(
                  'Beden uymazsa?',
                  'Teslimden sonraki 24 saat içinde bize yaz, yedek bedeni '
                      'ücretsiz gönderelim.',
                ),
                _Sss(
                  'Nasıl iade ederim?',
                  'Gelen kutuya koyup kargo koduyla en yakın şubeye bırak. '
                      'Temizlemene gerek yok.',
                ),
                _Sss(
                  'Geç iade edersem?',
                  'Her geç gün için kira bedelinin %15\'i kadar ücret '
                      'alınır.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '${durum.eposta} · demo sürüm 0.2',
              style: const TextStyle(color: Colors.black38),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _adDuzenle(BuildContext context, UygulamaDurumu durum) async {
    final kontrol = TextEditingController(text: durum.ad);
    final yeni = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adın'),
        content: TextField(
          controller: kontrol,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Ör. Elif'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, kontrol.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    kontrol.dispose();
    if (yeni != null) durum.profilGuncelle(ad: yeni.trim());
  }
}

class _BedenSatiri extends StatelessWidget {
  const _BedenSatiri({
    required this.baslik,
    required this.secenekler,
    required this.secili,
    required this.onSec,
  });

  final String baslik;
  final List<String> secenekler;
  final String secili;
  final ValueChanged<String> onSec;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(baslik, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final b in secenekler)
                ChoiceChip(
                  label: Text(b),
                  selected: secili == b,
                  visualDensity: VisualDensity.compact,
                  onSelected: (s) => onSec(s ? b : ''),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sss extends StatelessWidget {
  const _Sss(this.soru, this.cevap);
  final String soru;
  final String cevap;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    shape: const Border(),
    title: Text(soru, style: const TextStyle(fontWeight: FontWeight.w600)),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    children: [Text(cevap)],
  );
}
