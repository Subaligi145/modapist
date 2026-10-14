import 'package:flutter/material.dart';

import '../durum.dart';
import '../modeller.dart';
import '../ortak.dart';
import 'kesfet.dart';

enum Siralama {
  onerilen('Önerilen'),
  ucuz('Fiyat: artan'),
  pahali('Fiyat: azalan'),
  puan('En yüksek puan');

  const Siralama(this.ad);
  final String ad;
}

class KatalogEkrani extends StatefulWidget {
  const KatalogEkrani({super.key, this.etkinlik, this.sadeceFavoriler = false});

  final Etkinlik? etkinlik;

  /// Yalnızca favoriler gösterilir.
  final bool sadeceFavoriler;

  @override
  State<KatalogEkrani> createState() => _KatalogEkraniDurumu();
}

class _KatalogEkraniDurumu extends State<KatalogEkrani> {
  final _arama = TextEditingController();
  Etkinlik? _etkinlik;
  Cinsiyet? _cinsiyet;
  Siralama _siralama = Siralama.onerilen;

  @override
  void initState() {
    super.initState();
    _etkinlik = widget.etkinlik;
  }

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  List<Kiyafet> get _sonuclar {
    final q = _arama.text.trim().toLowerCase();
    final durum = DurumKapsami.of(context);
    final liste = durum.katalog.where((k) {
      if (widget.sadeceFavoriler && !durum.favoriMi(k.id)) {
        return false;
      }
      if (_etkinlik != null && !k.etkinlikler.contains(_etkinlik)) {
        return false;
      }
      if (_cinsiyet != null && k.cinsiyet != _cinsiyet) return false;
      if (q.isNotEmpty &&
          !'${k.ad} ${k.marka} ${k.kategori} ${k.renkAdi}'
              .toLowerCase()
              .contains(q)) {
        return false;
      }
      return true;
    }).toList();
    switch (_siralama) {
      case Siralama.onerilen:
        break;
      case Siralama.ucuz:
        liste.sort((a, b) => a.kira4.compareTo(b.kira4));
      case Siralama.pahali:
        liste.sort((a, b) => b.kira4.compareTo(a.kira4));
      case Siralama.puan:
        liste.sort((a, b) => b.puan.compareTo(a.puan));
    }
    return liste;
  }

  @override
  Widget build(BuildContext context) {
    final sonuclar = _sonuclar;
    final favoriModu = widget.sadeceFavoriler;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          favoriModu
              ? 'Favorilerim'
              : _etkinlik == null
              ? 'Katalog'
              : '${_etkinlik!.ad} kıyafetleri',
        ),
        actions: [
          PopupMenuButton<Siralama>(
            icon: const Icon(Icons.sort),
            initialValue: _siralama,
            onSelected: (s) => setState(() => _siralama = s),
            itemBuilder: (_) => [
              for (final s in Siralama.values)
                PopupMenuItem(value: s, child: Text(s.ad)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (!favoriModu)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _arama,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Abiye, smokin, renk, marka…',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in [null, Cinsiyet.kadin, Cinsiyet.erkek])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        c == null
                            ? 'Tümü'
                            : c == Cinsiyet.kadin
                            ? 'Kadın'
                            : 'Erkek',
                      ),
                      selected: _cinsiyet == c,
                      onSelected: (_) => setState(() => _cinsiyet = c),
                    ),
                  ),
                const VerticalDivider(width: 16, indent: 8, endIndent: 8),
                for (final e in Etkinlik.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(e.ad),
                      selected: _etkinlik == e,
                      onSelected: (s) =>
                          setState(() => _etkinlik = s ? e : null),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${sonuclar.length} kıyafet · ${_siralama.ad}',
                style: const TextStyle(color: Colors.black54),
              ),
            ),
          ),
          Expanded(
            child: sonuclar.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        favoriModu
                            ? 'Henüz favorin yok. Beğendiğin kıyafetlerdeki kalbe dokun.'
                            : 'Bu filtrelere uyan kıyafet bulunamadı.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.58,
                        ),
                    itemCount: sonuclar.length,
                    itemBuilder: (context, i) => KiyafetKarti(
                      sonuclar[i],
                      onTap: () => urunAc(context, sonuclar[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
