import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/supabase_service.dart';
import '../../models/models.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});
  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  List<FamilyMember> _members = [];
  FamilyStats? _stats;
  bool _loading = true;
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _creating = false;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final family = context.read<AppState>().family;
    if (family == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait([
        SupabaseService.getFamilyMembers(family.id),
        SupabaseService.getFamilyStats(family.id),
      ]);
      if (mounted) {
        setState(() {
          _members = results[0] as List<FamilyMember>;
          _stats = results[1] as FamilyStats;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createFamily() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;

    setState(() => _creating = true);
    try {
      await SupabaseService.createFamily(name, userId);
      await appState.refreshFamily();
      if (mounted) {
        Navigator.pop(context);
        _snack('Family created! 🎉');
        _loadData();
      }
    } catch (e) {
      if (mounted) _snack('Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _joinFamily() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      _snack('Invite code must be 6 characters');
      return;
    }
    final appState = context.read<AppState>();
    final userId = appState.user?.id;
    if (userId == null) return;

    setState(() => _joining = true);
    try {
      await SupabaseService.joinFamily(code, userId);
      await appState.refreshFamily();
      if (mounted) {
        Navigator.pop(context);
        _snack('Joined family! 🎉');
        _loadData();
      }
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    _snack('Invite code copied!');
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  void _showCreateDialog() {
    _nameCtrl.clear();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create a Family',
            style: TextStyle(fontFamily: 'Georgia')),
        content: TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Family Name',
            hintText: 'e.g. The Johnson Family',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          StatefulBuilder(
            builder: (ctx, setState) => ElevatedButton(
              onPressed: _creating ? null : () async {
                setState(() => _creating = true);
                await _createFamily();
                setState(() => _creating = false);
              },
              child: _creating
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Create'),
            ),
          ),
        ],
      ),
    );
  }

  void _showJoinDialog() {
    _codeCtrl.clear();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Join a Family',
            style: TextStyle(fontFamily: 'Georgia')),
        content: TextField(
          controller: _codeCtrl,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Invite Code',
            hintText: 'e.g. ABCD12',
          ),
          style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 20,
              letterSpacing: 6),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          StatefulBuilder(
            builder: (ctx, setState) => ElevatedButton(
              onPressed: _joining ? null : () async {
                setState(() => _joining = true);
                await _joinFamily();
                setState(() => _joining = false);
              },
              child: _joining
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Join'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final family = appState.family;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('My Family'),
        backgroundColor: AppColors.cream,
        elevation: 0,
      ),
      body: family == null
          ? _buildNoFamily()
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppColors.warmOrange,
              child: _loading
                  ? const Center(child: CircularProgressIndicator(
                      color: AppColors.warmOrange))
                  : _buildFamilyView(family, appState),
            ),
    );
  }

  Widget _buildNoFamily() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('👨‍👩‍👧‍👦',
              style: TextStyle(fontSize: 64)),
          const SizedBox(height: 24),
          const Text('Connect with your family',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Georgia'),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          const Text(
            'Create a new family space or join an existing one with an invite code.',
            style: TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showCreateDialog,
              icon: const Icon(Icons.home_outlined),
              label: const Text('Create a Family'),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showJoinDialog,
              icon: const Icon(Icons.vpn_key_outlined),
              label: const Text('Join with Invite Code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyView(Family family, AppState appState) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Family header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🏡',
                          style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(family.name,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Georgia')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Stats
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Stories',
                  value: '${_stats?.stories ?? 0}',
                  icon: Icons.menu_book,
                  color: AppColors.warmOrange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'Members',
                  value: '${_stats?.members ?? 0}',
                  icon: Icons.people,
                  color: AppColors.softBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'Quests',
                  value: '${_stats?.quests ?? 0}',
                  icon: Icons.emoji_events,
                  color: AppColors.forestGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Invite code
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🔑 Invite Family Members',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Georgia')),
                  const SizedBox(height: 6),
                  const Text(
                    'Share this code with family members so they can join.',
                    style: TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.creamDarker,
                                width: 2,
                                style: BorderStyle.solid),
                          ),
                          child: Text(
                            family.inviteCode,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 8,
                              color: AppColors.warmOrangeDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        onPressed: () =>
                            _copyCode(family.inviteCode),
                        icon: const Icon(Icons.copy),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.warmOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Members
          SectionHeader(title: '👥 Members (${_members.length})'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: _members.asMap().entries.map((e) {
                final m = e.value;
                final isCreator = m.userId == family.createdBy;
                final isLast = e.key == _members.length - 1;
                return Column(
                  children: [
                    ListTile(
                      leading: UserAvatar(
                        imageUrl: m.profile?.avatarUrl,
                        initials: m.profile?.initials ?? '?',
                        size: 44,
                      ),
                      title: Row(
                        children: [
                          Text(m.profile?.displayName ?? 'Member',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          if (isCreator) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.warmOrange
                                    .withOpacity(0.12),
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              child: const Text('Admin',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color:
                                          AppColors.warmOrangeDark,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        '⭐ ${m.profile?.points ?? 0} pts · Joined ${timeago.format(m.joinedAt)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    if (!isLast) const Divider(height: 1, indent: 72),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
