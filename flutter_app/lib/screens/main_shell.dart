import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../models/theme.dart';
import '../models/app_settings.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'package:provider/provider.dart' show Provider, ReadContext;
import '../services/reward_state.dart';
import '../widgets/xp_badge.dart';
import 'home_screen.dart';
import 'rewards_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'auth_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  NavItem _current = NavItem.home;

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    final fs = FirestoreService();
    final auth = AuthService();
    await fs.createProfileIfNotExists(
        auth.getDisplayName(), auth.getEmail());
    if (mounted) await context.read<RewardState>().load();
  }
  bool _railExpanded = false;
  AppSettingsData _settings = const AppSettingsData();
  int? _pendingXp;

  final List<_NavEntry> _navEntries = const [
    _NavEntry(item: NavItem.home,        icon: Icons.home_outlined,          activeIcon: Icons.home_rounded,     label: 'Home'),
    _NavEntry(item: NavItem.rewards, icon: Icons.star_outline_rounded, activeIcon: Icons.star_rounded, label: 'Rewards'),
    _NavEntry(item: NavItem.profile,      icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded,   label: 'Profile'),
    _NavEntry(item: NavItem.settings,     icon: Icons.settings_outlined,      activeIcon: Icons.settings_rounded, label: 'Settings'),
  ];

  Widget _buildPage() {
    switch (_current) {
      case NavItem.home:         return HomeScreen(settings: _settings, onSettingsChanged: (s) => setState(() => _settings = s));
      case NavItem.rewards:      return const RewardsScreen();
      case NavItem.profile:      return const ProfileScreen();
      case NavItem.settings:     return const SettingsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reward = context.watch<RewardState>();

    // Intercept pending XP for pop animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (reward.pendingXpGain != null && _pendingXp == null) {
        setState(() => _pendingXp = reward.pendingXpGain);
        reward.clearPendingXp();
      }
    });

    return AppSettingsScope(
      settings: _settings,
      onChanged: (s) => setState(() => _settings = s),
      child: Scaffold(
        backgroundColor: kBackground,
        body: Stack(
          children: [
            Row(
              children: [
                _SideRail(
                  entries:   _navEntries,
                  current:   _current,
                  expanded:  _railExpanded,
                  onSelect:  (item) => setState(() => _current = item),
                  onToggle:  () => setState(() => _railExpanded = !_railExpanded),
                  onSignOut: () async {
                    await AuthService().signOut();
                    if (mounted) {
                      Navigator.of(context).pushReplacement(PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const AuthScreen(),
                        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
                        transitionDuration: const Duration(milliseconds: 400),
                      ));
                    }
                  },
                ),
                Container(width: 1, color: kBorder),
                Expanded(child: _buildPage()),
              ],
            ),

            // XP badge — top right
            Positioned(
              top: 12, right: 16,
              child: XpBadgeWidget(onViewRewards: () => setState(() => _current = NavItem.rewards)),
            ),

            // XP pop
            if (_pendingXp != null)
              Positioned(
                top: 8, right: 68,
                child: XpPopAnimation(
                  xp: _pendingXp!,
                  onDone: () => setState(() => _pendingXp = null),
                ),
              ),

            // Level up overlay
            if (reward.levelUpOccurred)
              Positioned.fill(
                child: LevelUpOverlay(
                  fromLevel: reward.levelUpFrom!,
                  toLevel: reward.levelUpTo!,
                  onDone: () => reward.clearLevelUp(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Nav entry ────────────────────────────────────────────────────────────────

class _NavEntry {
  final NavItem item;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavEntry({required this.item, required this.icon, required this.activeIcon, required this.label});
}

// ── Side Rail ────────────────────────────────────────────────────────────────

class _SideRail extends StatelessWidget {
  final List<_NavEntry> entries;
  final NavItem current;
  final bool expanded;
  final ValueChanged<NavItem> onSelect;
  final VoidCallback onToggle;
  final VoidCallback onSignOut;

  const _SideRail({required this.entries, required this.current, required this.expanded,
      required this.onSelect, required this.onToggle, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final w = expanded ? 220.0 : 72.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
      width: w,
      color: kSurface,
      child: Column(
        children: [
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [kAccentPurple, Color(0xFF4C1D95)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    
                  ),
                  if (expanded) ...[
                    const SizedBox(width: 10),
                    Expanded(child: Text('QUESTIFY',
                        style: GoogleFonts.dmMono(fontSize: 13, fontWeight: FontWeight.w600,
                            color: Colors.white.withOpacity(0.85), letterSpacing: 2),
                        overflow: TextOverflow.ellipsis)),
                    Icon(Icons.chevron_left_rounded, color: Colors.white.withOpacity(0.3), size: 20),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.06), height: 1),
          const SizedBox(height: 16),
          ...entries.map((e) => _RailItem(entry: e, isActive: current == e.item, expanded: expanded, onTap: () => onSelect(e.item))),
          const Spacer(),
          Divider(color: Colors.white.withOpacity(0.06), height: 1),
          const SizedBox(height: 8),
          _RailItem(
            entry: const _NavEntry(item: NavItem.settings, icon: Icons.logout_rounded, activeIcon: Icons.logout_rounded, label: 'Sign Out'),
            isActive: false, expanded: expanded, onTap: onSignOut, danger: true,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _RailItem extends StatefulWidget {
  final _NavEntry entry;
  final bool isActive;
  final bool expanded;
  final VoidCallback onTap;
  final bool danger;
  const _RailItem({required this.entry, required this.isActive, required this.expanded, required this.onTap, this.danger = false});

  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.danger ? const Color(0xFFF87171) : kAccentPurpleLight;
    final color = widget.isActive ? activeColor : _hovered ? Colors.white.withOpacity(0.7) : Colors.white.withOpacity(0.35);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          padding: EdgeInsets.symmetric(horizontal: widget.expanded ? 12 : 0, vertical: 11),
          decoration: BoxDecoration(
            color: widget.isActive ? activeColor.withOpacity(0.1) : _hovered ? Colors.white.withOpacity(0.04) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.isActive ? activeColor.withOpacity(0.2) : Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: widget.expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Icon(widget.isActive ? widget.entry.activeIcon : widget.entry.icon, color: color, size: 21),
              if (widget.expanded) ...[
                const SizedBox(width: 12),
                Expanded(child: Text(widget.entry.label,
                    style: GoogleFonts.dmSans(fontSize: 13,
                        fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500, color: color),
                    overflow: TextOverflow.ellipsis)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}