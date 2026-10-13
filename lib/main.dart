import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'durum.dart';
import 'ekranlar/katalog.dart';
import 'ekranlar/kesfet.dart';
import 'ekranlar/kiralamalar.dart';
import 'ekranlar/profil.dart';
import 'ortak.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  final durum = UygulamaDurumu();
  await durum.yukle();
  runApp(GardiropUygulamasi(durum: durum));
}

class GardiropUygulamasi extends StatelessWidget {
  const GardiropUygulamasi({super.key, required this.durum});

  final UygulamaDurumu durum;

  @override
  Widget build(BuildContext context) {
    return DurumKapsami(
      durum: durum,
      child: MaterialApp(
        title: 'Gardırop',
        debugShowCheckedModeBanner: false,
        theme: temaOlustur(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Kabuk(),
      ),
    );
  }
}

class Kabuk extends StatefulWidget {
  const Kabuk({super.key});

  @override
  State<Kabuk> createState() => KabukDurumu();
}

class KabukDurumu extends State<Kabuk> {
  int _sekme = 0;

  void sekmeyeGit(int i) => setState(() => _sekme = i);

  @override
  Widget build(BuildContext context) {
    final aktifSayisi = DurumKapsami.of(context)
        .kiralamalar
        .where((k) => k.aktif)
        .length;
    return Scaffold(
      body: IndexedStack(
        index: _sekme,
        children: const [
          KesfetEkrani(),
          KatalogEkrani(),
          KiralamalarEkrani(),
          ProfilEkrani(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        onDestinationSelected: sekmeyeGit,
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome),
              label: 'Keşfet'),
          const NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              selectedIcon: Icon(Icons.checkroom),
              label: 'Katalog'),
          NavigationDestination(
              icon: Badge(
                  isLabelVisible: aktifSayisi > 0,
                  label: Text('$aktifSayisi'),
                  child: const Icon(Icons.shopping_bag_outlined)),
              selectedIcon: const Icon(Icons.shopping_bag),
              label: 'Kiralamalarım'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}
