import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../durum.dart';
import '../ortak.dart';

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniDurumu();
}

class _GirisEkraniDurumu extends State<GirisEkrani> {
  final _form = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  bool _kayit = false;
  bool _bekliyor = false;

  @override
  void dispose() {
    _ad.dispose();
    _eposta.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _bekliyor = true);
    final auth = FirebaseAuth.instance;
    try {
      if (_kayit) {
        kayittaGirilenAd = _ad.text.trim();
        await auth.createUserWithEmailAndPassword(
          email: _eposta.text.trim(),
          password: _sifre.text,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: _eposta.text.trim(),
          password: _sifre.text,
        );
      }
    } catch (e) {
      if (mounted) mesajGoster(context, hataMetni(e));
    } finally {
      if (mounted) setState(() => _bekliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.checkroom, size: 56, color: markaRengi),
                  const SizedBox(height: 8),
                  Text(
                    'Gardırop',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: markaRengi,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Özel günün için kirala, gardırobunu doldurma.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 28),
                  if (_kayit) ...[
                    TextFormField(
                      controller: _ad,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Adın',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Adını yaz'
                          : (v!.length > 60 ? 'Çok uzun' : null),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _eposta,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'E-posta',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').contains('@')
                        ? null
                        : 'Geçerli bir e-posta yaz',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _sifre,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Şifre',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v ?? '').length < 6 ? 'En az 6 karakter' : null,
                    onFieldSubmitted: (_) => _gonder(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _bekliyor ? null : _gonder,
                    child: _bekliyor
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(_kayit ? 'Hesap oluştur' : 'Giriş yap'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _bekliyor
                        ? null
                        : () => setState(() => _kayit = !_kayit),
                    child: Text(
                      _kayit
                          ? 'Zaten hesabın var mı? Giriş yap'
                          : 'Hesabın yok mu? Kayıt ol',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
