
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

  Widget _body() {
    switch (_index) {
      case 1:
        return const SafeArea(child: SearchTab());
      case 3:
        return SafeArea(
            child: ProfileView(userId: supabase.auth.currentUser!.id));
      default:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Logo(),
              const SizedBox(height: 12),
              Text(_titles[_index],
                  style: const TextStyle(color: Colors.white54, fontSize: 18)),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _body(),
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

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _q = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() => _loading = true);
    try {
      final text = _q.text.trim();
      var query = supabase.from('profiles').select('id, username, display_name');
      if (text.isNotEmpty) {
        query = query.ilike('username', '%$text%');
      }
      final rows = await query.limit(30);
      if (!mounted) return;
      setState(() => _results = rows);
    } catch (e) {
      // ignore, keep the previous results
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _q,
            onChanged: (_) => _search(),
            decoration: const InputDecoration(
              hintText: 'Search users',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: ListView.builder(
            itemCount: _results.length,
            itemBuilder: (context, i) {
              final u = _results[i];
              final display = (u['display_name'] ?? '') as String;
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: violet,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text('@${u['username']}'),
                subtitle: display.isEmpty ? null : Text(display),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ProfileView(userId: u['id'] as String, showBack: true),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ProfileView extends StatefulWidget {
  final String userId;
  final bool showBack;
  const ProfileView({super.key, required this.userId, this.showBack = false});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  Map<String, dynamic>? _profile;
  int _followers = 0;
  int _following = 0;
  bool _isFollowing = false;
  bool _loading = true;

  bool get _isMe => widget.userId == supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = supabase.auth.currentUser!.id;
    try {
      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', widget.userId)
          .maybeSingle();
      final followers = await supabase
          .from('follows')
          .select('follower_id')
          .eq('following_id', widget.userId);
      final following = await supabase
          .from('follows')
          .select('following_id')
          .eq('follower_id', widget.userId);
      final mine = await supabase
          .from('follows')
          .select('follower_id')
          .eq('follower_id', me)
          .eq('following_id', widget.userId);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _followers = followers.length;
        _following = following.length;
        _isFollowing = mine.isNotEmpty;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final me = supabase.auth.currentUser!.id;
    try {
      if (_isFollowing) {
        await supabase
            .from('follows')
            .delete()
            .eq('follower_id', me)
            .eq('following_id', widget.userId);
      } else {
        await supabase
            .from('follows')
            .insert({'follower_id': me, 'following_id': widget.userId});
      }
    } catch (e) {
      // ignore
    }
    await _load();
  }

  Future<void> _edit() async {
    final name =
        TextEditingController(text: (_profile?['display_name'] ?? '') as String);
    final bio = TextEditingController(text: (_profile?['bio'] ?? '') as String);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Display name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bio,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Bio'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await supabase.from('profiles').update({
        'display_name': name.text.trim(),
        'bio': bio.text.trim(),
      }).eq('id', widget.userId);
      await _load();
    }
  }

  Widget _stat(int n, String label) {
    return Column(
      children: [
        Text('$n',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white54)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final p = _profile;
    final display = (p?['display_name'] ?? '') as String;
    final bio = (p?['bio'] ?? '') as String;

    final content = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 44,
              backgroundColor: violet,
              child: Icon(Icons.person, size: 48, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Text('@${p?['username'] ?? ''}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            if (display.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(display, style: const TextStyle(fontSize: 16)),
            ],
            if (bio.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(bio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70)),
            ],
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _stat(_followers, 'Followers'),
                const SizedBox(width: 40),
                _stat(_following, 'Following'),
              ],
            ),
            const SizedBox(height: 22),
            if (_isMe) ...[
              OutlinedButton(onPressed: _edit, child: const Text('Edit profile')),
              const SizedBox(height: 10),
              Text(supabase.auth.currentUser?.email ?? '',
                  style: const TextStyle(color: Colors.white38)),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => supabase.auth.signOut(),
                child: const Text('Log out'),
              ),
            ] else
              SizedBox(
                width: 180,
                height: 46,
                child: _isFollowing
                    ? OutlinedButton(
                        onPressed: _toggleFollow, child: const Text('Following'))
                    : FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: violet),
                        onPressed: _toggleFollow,
                        child: const Text('Follow',
                            style: TextStyle(color: Colors.white)),
                      ),
              ),
          ],
        ),
      ),
    );

    if (!widget.showBack) return content;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black),
      body: content,
    );
  }
}

