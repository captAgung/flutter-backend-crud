import 'package:flutter/material.dart';
import '../services/api.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  bool _loading = true;
  List<dynamic> _users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.fetchUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _users = [];
          _loading = false;
        });
        final msg = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Future<void> _delete(int id) async {
    final res = await ApiService.deleteUser(id);
    final message = res['message'] ?? 'Deleted';
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      await _load();
    }
  }

  Future<void> _showUserForm({Map<String, dynamic>? user}) async {
    final isEdit = user != null;
    final nameCtrl = TextEditingController(text: user?['name'] ?? '');
    final emailCtrl = TextEditingController(text: user?['email'] ?? '');
    final roleCtrl = TextEditingController(text: user?['role'] ?? 'customer');
    final pwdCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit user' : 'Create user'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                TextFormField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                TextFormField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Role'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                TextFormField(controller: pwdCtrl, decoration: const InputDecoration(labelText: 'Password (leave blank to keep)'), obscureText: true),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved != true) return;

    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final role = roleCtrl.text.trim();
    final pwd = pwdCtrl.text;

    if (isEdit) {
      final res = await ApiService.updateUser(user['id'] as int, name, email, role, pwd.isEmpty ? null : pwd);
      final msg = res['message'] ?? 'Updated';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } else {
      final res = await ApiService.createUser(name, email, pwd, role);
      final msg = res['message'] ?? (res['id'] != null ? 'Created' : 'Error');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg.toString())));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Users')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _users.isEmpty
                  ? ListView(children: const [Padding(padding: EdgeInsets.all(24), child: Text('No users found'))])
                  : ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final u = _users[index] as Map<String, dynamic>;
                        final last = u['last_login'] ?? '';
                        return ListTile(
                          title: Text(u['name'] ?? '(no name)'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u['email'] ?? ''),
                              if (u['created_at'] != null && (u['created_at'] as String).isNotEmpty) Text('Created: ${u['created_at']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              if (last != null && (last as String).isNotEmpty) Text('Last login: $last', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          onTap: () => _showUserForm(user: u),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete user?'),
                                  content: Text('Delete ${u['name'] ?? u['email']}?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
                                  ],
                                ),
                              );
                              if (ok == true) await _delete(u['id'] as int);
                            },
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showUserForm(),
      ),
    );
  }
}
