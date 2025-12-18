import 'package:flutter/material.dart';
import '../services/api.dart';
import '../routes.dart';

class AdminManageUsersScreen extends StatefulWidget {
  const AdminManageUsersScreen({super.key});

  @override
  State<AdminManageUsersScreen> createState() => _AdminManageUsersScreenState();
}

class _AdminManageUsersScreenState extends State<AdminManageUsersScreen> {
  bool _loading = false;
  List<dynamic> _users = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Ensure we have an auth token and that the user is an admin before loading
    ApiService.getToken().then((t) {
      if (t == null) {
        // No token; redirect to login so user can re-authenticate
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      } else {
        // Check role and redirect non-admins away with a friendly message
        ApiService.getRole().then((r) {
          if (r != 'admin') {
            if (mounted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Access denied: admin only')),
                );
                Navigator.of(context).pushReplacementNamed(
                  Routes.home,
                  arguments: {'role': r ?? 'customer'},
                );
              });
            }
            return;
          }
          _load();
        });
      }
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final r = await ApiService.adminListUsers();
      if (mounted) {
        setState(() => _users = r);
        if (r.isEmpty) {
          setState(() => _errorMessage = 'No users found. Pull to refresh.');
        }
      }
    } catch (e) {
      final msg = e.toString();
      if (mounted) {
        final err = msg.toLowerCase();
        if (err.contains('unauthorized') ||
            err.contains('forbidden') ||
            err.contains('invalid token')) {
          // Ask the user to re-login instead of silently popping to avoid leaving a blank area
          setState(() => _errorMessage = 'Unauthorized. Please login again.');
        } else {
          setState(() => _errorMessage = 'Error loading users: $msg');
        }
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _showEditDialog({Map<String, dynamic>? user}) async {
    final nameCtrl = TextEditingController(
      text: user != null ? user['name'] : '',
    );
    final emailCtrl = TextEditingController(
      text: user != null ? user['email'] : '',
    );
    String role = user != null
        ? (user['role'] ?? 'customer') as String
        : 'customer';
    final passCtrl = TextEditingController();

    final formKey = GlobalKey<FormState>();
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(user != null ? 'Edit user' : 'Create user'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => v != null && v.isNotEmpty ? null : 'Required',
              ),
              TextFormField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) =>
                    v != null && v.contains('@') ? null : 'Invalid',
              ),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'customer', child: Text('Customer')),
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                ],
                onChanged: (v) => role = v ?? 'customer',
              ),
              TextFormField(
                controller: passCtrl,
                decoration: const InputDecoration(
                  labelText: 'Password (leave blank to keep)',
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (res != true) {
      return;
    }

    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();

    try {
      if (user == null) {
        final r = await ApiService.adminCreateUser(
          name,
          email,
          password.isEmpty ? 'password' : password,
          role: role,
        );
        if (r.containsKey('message')) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text('Failed: ${r['message']}')),
            );
          }
        }
      } else {
        final r = await ApiService.adminUpdateUser(
          user['id'] as int,
          name,
          email,
          password: password.isEmpty ? null : password,
          role: role,
        );
        if (r.containsKey('message')) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text('Failed: ${r['message']}')),
            );
          }
        }
      }
      await _load();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteUser(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete user'),
        content: const Text('Are you sure you want to delete this user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) {
      return;
    }

    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      final r = await ApiService.adminDeleteUser(id);
      if (r.containsKey('message') && r['message'] == 'Deleted') {
        messenger.showSnackBar(const SnackBar(content: Text('Deleted')));
        await _load();
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed: ${r['message'] ?? 'Unknown'}')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage users')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                          if (_errorMessage != null &&
                              _errorMessage!.toLowerCase().contains(
                                'unauthorized',
                              ))
                            TextButton(
                              onPressed: () => Navigator.of(
                                context,
                              ).pushReplacementNamed('/login'),
                              child: const Text('Login'),
                            ),
                        ],
                      ),
                    ),
                  )
                : (_users.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('No users found. Pull to refresh.'),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: _load,
                                  child: const Text('Refresh'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: _users.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (ctx, i) {
                              final u = _users[i];
                              return ListTile(
                                title: Text(u['name'] ?? ''),
                                subtitle: Text(
                                  '${u['email'] ?? ''} • ${u['role'] ?? ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => _showEditDialog(user: u),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () =>
                                          _deleteUser(u['id'] as int),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ))),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showEditDialog(),
      ),
    );
  }
}
