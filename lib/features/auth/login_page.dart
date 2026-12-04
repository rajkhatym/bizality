import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/supa.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';
import '../common.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _signUp = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_email, _password, _name, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_signUp) {
        await Repo.signUp(
          email: _email.text,
          password: _password.text,
          fullName: _name.text,
          phone: _phone.text,
        );
        if (mounted && supa.auth.currentSession == null) {
          showSnack(context, 'Akaunti imeundwa. Angalia barua pepe yako kuithibitisha, kisha ingia.');
          setState(() => _signUp = false);
        }
      } else {
        await Repo.signIn(_email.text, _password.text);
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: brand,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.forum_rounded, size: 56, color: brand),
                      const SizedBox(height: 8),
                      Text(AppConfig.appName,
                          textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                      Text(_signUp ? 'Fungua akaunti' : 'Ingia kwenye akaunti yako',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      if (_signUp) ...[
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'Jina kamili'),
                          validator: (v) => (v ?? '').trim().length < 2 ? 'Andika jina lako' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Namba ya simu'),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'Barua pepe'),
                        validator: (v) => (v ?? '').contains('@') ? null : 'Barua pepe si sahihi',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Nenosiri'),
                        validator: (v) => (v ?? '').length < 6 ? 'Angalau herufi 6' : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: _busy
                              ? const SizedBox(
                                  height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(_signUp ? 'Jisajili' : 'Ingia'),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => setState(() => _signUp = !_signUp),
                        child: Text(_signUp ? 'Tayari una akaunti? Ingia' : 'Huna akaunti? Jisajili'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
