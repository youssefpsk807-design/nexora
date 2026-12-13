
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

final supabase = Supabase.instance.client;
const Color violet = Color(0xFF7C4DFF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const NexoraApp());
}

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEXORA',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.dark(primary: violet),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to NEXORA')),
      );
    }

    return ProfilePage(userId: user.id);
  }
}

class ProfilePage extends StatefulWidget {
  final String userId;
  final bool showBack;

  const ProfilePage({
    super.key,
    required this.userId,
    this.showBack = false,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? _profile;
  int _followers = 0;
  int _following = 0;
  bool _isFollowing = false;
  bool _loading = true;

  bool get _isMe =>
      supabase.auth.currentUser?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = supabase.auth.currentUser?.id;

    if (me == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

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
      debugPrint('Profile error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final me = supabase.auth.currentUser?.id;
    if (me == null || me == widget.userId) return;

    try {
      if (_isFollowing) {
        await supabase
            .from('follows')
            .delete()
            .eq('follower_id', me)
            .eq('following_id', widget.userId);
      } else {
        await supabase.from('follows').insert({
          'follower_id': me,
          'following_id': widget.userId,
        });
      }
      await _load();
    } catch (e) {
      debugPrint('Follow error: $e');
    }
  }

  Future<void> _edit() async {
    final name = TextEditingController(
      text: _profile?['display_name']?.toString() ?? '',
    );
    final bio = TextEditingController(
      text: _profile?['bio']?.toString() ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(
                labelText: 'Display name',
              ),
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (ok == true) {
      try {
        await supabase.from('profiles').update({
          'display_name': name.text.trim(),
          'bio': bio.text.trim(),
        }).eq('id', widget.userId);
        await _load();
      } catch (e) {
        debugPrint('Edit error: $e');
      }
    }

    name.dispose();
    bio.dispose();
  }

  Widget _stat(int number, String label) {
    return Column(
      children: [
        Text(
          '$number',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white54)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final p = _profile;
    final display = p?['display_name']?.toString() ?? '';
    final bio = p?['bio']?.toString() ?? '';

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
            Text(
              '@${p?['username'] ?? ''}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (display.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(display),
            ],
            if (bio.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(bio, textAlign: TextAlign.center),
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
              OutlinedButton(
                onPressed: _edit,
                child: const Text('Edit profile'),
              ),
              Text(
                supabase.auth.currentUser?.email ?? '',
                style: const TextStyle(color: Colors.white38),
              ),
              TextButton(
                onPressed: () async {
                  await supabase.auth.signOut();
                },
                child: const Text('Log out'),
              ),
            ] else
              SizedBox(
                width: 180,
                height: 46,
                child: _isFollowing
                    ? OutlinedButton(
                        onPressed: _toggleFollow,
                        child: const Text('Following'),
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: violet,
                        ),
                        onPressed: _toggleFollow,
                        child: const Text('Follow'),
                      ),
              ),
          ],
        ),
      ),
    );

    if (!widget.showBack) {
      return Scaffold(body: content);
    }

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black),
      body: content,
    );
  }
}

                
