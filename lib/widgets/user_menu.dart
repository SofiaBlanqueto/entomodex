import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';

/// Avatar del usuario con menú para cerrar sesión (va en el AppBar).
class UserMenu extends ConsumerWidget {
  const UserMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();

    final name = user.displayName ?? user.email ?? 'Usuario';

    return PopupMenuButton<String>(
      tooltip: 'Cuenta',
      offset: const Offset(0, 48),
      onSelected: (value) {
        if (value == 'logout') ref.read(authServiceProvider).signOut();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: Colors.black87)),
              if (user.email != null)
                Text(user.email!,
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout),
            title: Text('Cerrar sesión'),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: _Avatar(photoUrl: user.photoURL, name: name),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  const _Avatar({required this.photoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    Widget fallback() => Container(
          width: 36,
          height: 36,
          color: color,
          alignment: Alignment.center,
          child: Text(initial,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        );

    // Si la cuenta no tiene foto, se usa la inicial del nombre.
    if (photoUrl == null || photoUrl!.isEmpty) {
      return ClipOval(child: fallback());
    }
    return ClipOval(
      child: Image.network(
        photoUrl!,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      ),
    );
  }
}
