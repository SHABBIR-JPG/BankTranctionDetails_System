import 'package:flutter/material.dart';
import 'api.dart';

void main() => runApp(MaterialApp(
      title: 'My Bank',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const LoginPage(),
    ));

void show(BuildContext context, Object message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$message'.replaceFirst('Exception: ', ''))));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final user = TextEditingController();
  final pass = TextEditingController();

  Future<void> submit({required bool register}) async {
    try {
      final body = {'username': user.text.trim(), 'password': pass.text};
      if (register) await call('/register', body: body, post: true);
      final data = await call('/login', body: body, post: true);
      token = data['token'];
      final account = await call('/account');
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => account['admin'] == true
                  ? const AdminPage()
                  : const HomePage()));
    } catch (e) {
      if (mounted) show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My Bank')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(
              controller: user,
              decoration: const InputDecoration(labelText: 'Username')),
          TextField(
              controller: pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password')),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: () => submit(register: false),
              child: const Text('Log in')),
          TextButton(
              onPressed: () => submit(register: true),
              child: const Text('Register')),
        ]),
      );
}

void logout(BuildContext context) {
  token = null;
  Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const LoginPage()));
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? account;
  List<dynamic> history = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final a = await call('/account');
      final h = await call('/transactions');
      if (mounted) {
        setState(() {
          account = a;
          history = h;
        });
      }
    } catch (e) {
      if (mounted) show(context, e);
    }
  }

  Future<void> pay(String path, String title, String toLabel) async {
    final to = TextEditingController();
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: to, decoration: InputDecoration(labelText: toLabel)),
          TextField(
              controller: amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Pay')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await call(path,
          body: {'to': to.text.trim(), 'amount': amount.text.trim()},
          post: true);
      if (mounted) show(context, 'Payment successful');
      await load();
    } catch (e) {
      if (mounted) show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dashboard'), actions: [
          IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
          IconButton(
              onPressed: () => logout(context), icon: const Icon(Icons.logout)),
        ]),
        body: account == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                Card(
                    child: ListTile(
                        title: Text('₹ ${account!['balance']}',
                            style: Theme.of(context).textTheme.headlineMedium),
                        subtitle:
                            Text('A/C ${account!['accountNumber']}'))),
                Row(children: [
                  Expanded(
                      child: FilledButton(
                          onPressed: () => pay(
                              '/transfer', 'Transfer', 'To account number'),
                          child: const Text('Transfer'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () =>
                              pay('/bill', 'Pay bill', 'Biller name'),
                          child: const Text('Pay bill'))),
                ]),
                const SizedBox(height: 16),
                const Text('Transaction history'),
                for (final t in history)
                  ListTile(
                    title: Text(t['fromAccount'] == account!['accountNumber']
                        ? 'To ${t['toAccount']}'
                        : 'From ${t['fromAccount']}'),
                    subtitle: Text('${t['type']} • ${t['createdAt']}'),
                    trailing: Text(
                        '${t['fromAccount'] == account!['accountNumber'] ? '-' : '+'}₹${t['amount']}'),
                  ),
              ]),
      );
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  List<dynamic> accounts = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await call('/admin/accounts');
      if (mounted) setState(() => accounts = data);
    } catch (e) {
      if (mounted) show(context, e);
    }
  }

  Future<void> freeze(int id, bool frozen) async {
    try {
      await call('/admin/accounts/$id/freeze?frozen=$frozen', post: true);
      await load();
    } catch (e) {
      if (mounted) show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admin: freeze accounts'), actions: [
          IconButton(
              onPressed: () => logout(context), icon: const Icon(Icons.logout)),
        ]),
        body: ListView(children: [
          for (final a in accounts)
            SwitchListTile(
              title: Text('${a['username']} (${a['accountNumber']})'),
              subtitle: Text('₹ ${a['balance']}'),
              value: a['frozen'],
              onChanged: (v) => freeze(a['id'], v),
            ),
        ]),
      );
}
