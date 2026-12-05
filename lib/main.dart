import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://kzhfjvgckljxhcgliahn.supabase.co';
const supabaseKey = 'sb_publishable_oepOb7fcF_HoqDYkE5uheg_tDWP6heY';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const NexoraApp());
}

final supabase = Supabase.instance.client;

const cyan = Color(0xFF00E5FF);
const violet = Color(0xFFB026FF);

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEXORA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: cyan, secondary: violet),
      ),
      home: const AuthGate(),
    );
  }
}

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) =>
          const LinearGradient(colors: [cyan, violet]).createShader(r),
      child: Text(
        'NEXORA',
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w900,
          letterSpacing: 6,
          color: Colors.white,
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        return supabase.auth.currentSession == null
            ? const AuthScreen()
            : const HomeScreen();
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;
  String? _message;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final email = _email.text.trim();
      final password = _password.text;
      if (_isLogin) {
        await supabase.auth.signInWithPassword(email: email, password: password);
      } else {
        final username = _username.text.trim();
        if (username.length < 3) {
          setState(() => _message = 'Username must be at least 3 characters');
          return;
        }
        final res = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'username': username},
        );
        if (res.session == null) {
          setState(() => _message = 'Check your email to confirm your account');
        }
      }
    } on AuthException catch (e) {
      setState(() => _message = e.message);
    } catch (e) {
      setState(() => _message = 'Something went wrong. Try another username.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Logo(),
                const SizedBox(height: 36),
                if (!_isLogin) ...[
                  TextField(
                    controller: _username,
                    decoration: const InputDecoration(
                        labelText: 'Username', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'Email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Password (6+ characters)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 18),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(_message!,
                        style: const TextStyle(color: Colors.orangeAccent),
                        textAlign: TextAlign.center),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: violet),
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_isLogin ? 'Log in' : 'Sign up',
                            style: const TextStyle(color: Colors.white)),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _isLogin = !_isLogin;
                    _message = null;
                  }),
                  child: Text(_isLogin
                      ? "Don't have an account? Sign up"
                      : 'Already have an account? Log in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final _titles = const ['Home', 'Search', 'Upload', 'Profile'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _index == 3
          ? const ProfileTab()
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Logo(),
                  const SizedBox(height: 12),
                  Text(_titles[_index],
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 18)),
                ],
              ),
            ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.black,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(
              icon: Icon(Icons.add_circle_outline), label: 'Upload'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<Map<String, dynamic>?> _load() async {
    final uid = supabase.auth.currentUser!.id;
    return await supabase.from('profiles').select().eq('id', uid).maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _load(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final p = snap.data;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                  radius: 44,
                  backgroundColor: violet,
                  child: Icon(Icons.person, size: 48, color: Colors.white)),
              const SizedBox(height: 16),
              Text("@${p?['username'] ?? ''}",
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(supabase.auth.currentUser?.email ?? '',
                  style: const TextStyle(color: Colors.white54)),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => supabase.auth.signOut(),
                child: const Text('Log out'),
              ),
            ],
          ),
        );
      },
    );
  }
}

