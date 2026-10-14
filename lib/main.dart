import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'durum.dart';
import 'ekranlar/giris.dart';
import 'ekranlar/katalog.dart';
import 'ekranlar/kesfet.dart';
import 'ekranlar/kiralamalar.dart';
import 'ekranlar/profil.dart';
import 'firebase_options.dart';
import 'firebase_options_emulator.dart';
import 'ortak.dart';

/// Varsayılan olarak yerel emülatöre bağlanır (proje: demo-gardirop).
/// Gerçek proje (fitcek-app) için `--dart-define=EMULATOR=false`.
const _emulator = bool.fromEnvironment('EMULATOR', defaultValue: true);
const _emulatorAdresi = String.fromEnvironment(
  'EMULATOR_HOST',
  defaultValue: '127.0.0.1',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  await Firebase.initializeApp(
    options: _emulator
        ? emulatorAyarlari
        : DefaultFirebaseOptions.currentPlatform,
  );
  if (_emulator) {
    await FirebaseAuth.instance.useAuthEmulator(_emulatorAdresi, 9098);
    // Web'de kayıtlı oturum emülatöre bağlanmadan önce gerçek sunucuda
    // doğrulanmaya çalışılıyor; test modunda oturumu saklamıyoruz.
    if (kIsWeb) await FirebaseAuth.instance.setPersistence(Persistence.NONE);
    FirebaseFirestore.instance.useFirestoreEmulator(_emulatorAdresi, 8189);
    await FirebaseStorage.instance.useStorageEmulator(_emulatorAdresi, 9199);
  }
  runApp(const GardiropUygulamasi());
}

class GardiropUygulamasi extends StatelessWidget {
  const GardiropUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, oturum) {
        if (oturum.connectionState == ConnectionState.waiting) {
          return const UygulamaCercevesi(ana: Yukleniyor());
        }
        final kullanici = oturum.data;
        if (kullanici == null) {
          return const UygulamaCercevesi(ana: GirisEkrani());
        }
        return OturumKapsami(
          key: ValueKey(kullanici.uid),
          kullanici: kullanici,
        );
      },
    );
  }
}

class UygulamaCercevesi extends StatelessWidget {
  const UygulamaCercevesi({super.key, required this.ana});

  final Widget ana;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitçek',
      debugShowCheckedModeBanner: false,
      theme: temaOlustur(),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ana,
    );
  }
}

/// Oturum boyunca yaşayan durum nesnesini oluşturur ve kapatır. Kapsam
/// MaterialApp'in üstünde olduğu için açılan tüm sayfalar duruma erişir.
class OturumKapsami extends StatefulWidget {
  const OturumKapsami({super.key, required this.kullanici});

  final User kullanici;

  @override
  State<OturumKapsami> createState() => _OturumKapsamiDurumu();
}

class _OturumKapsamiDurumu extends State<OturumKapsami> {
  late final durum = UygulamaDurumu(
    uid: widget.kullanici.uid,
    eposta: widget.kullanici.email ?? '',
  );

  @override
  void dispose() {
    durum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DurumKapsami(
      durum: durum,
      child: const UygulamaCercevesi(ana: _AnaKapi()),
    );
  }
}

class _AnaKapi extends StatelessWidget {
  const _AnaKapi();

  @override
  Widget build(BuildContext context) =>
      DurumKapsami.of(context).hazir ? const Kabuk() : const Yukleniyor();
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
    final aktifSayisi = DurumKapsami.of(context).kiralamalar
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
            label: 'Keşfet',
          ),
          const NavigationDestination(
            icon: Icon(Icons.checkroom_outlined),
            selectedIcon: Icon(Icons.checkroom),
            label: 'Katalog',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: aktifSayisi > 0,
              label: Text('$aktifSayisi'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: const Icon(Icons.shopping_bag),
            label: 'Kiralamalarım',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
