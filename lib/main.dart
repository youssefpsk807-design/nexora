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
  

