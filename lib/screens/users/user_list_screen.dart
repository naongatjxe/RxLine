import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:bcrypt/bcrypt.dart';
import '../../database/db_helper.dart';
import '../../models/user.dart';
import '../../utils/app_theme.dart';

String _hashPw(String password) => BCrypt.hashpw(password, BCrypt.gensalt());

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final _db = DatabaseHelper.instance;
  List<AppUser> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final users = await _db.getUsers();
    setState(() {
      _users = users;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Users',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                FilledButton.icon(
                  onPressed: () => _showUserDialog(),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Add User'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _users.isEmpty
                      ? Center(
                          child: Text('No users found',
                              style: TextStyle(color: AppTheme.secondaryText(context))))
                      : Card(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SingleChildScrollView(
                              child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  AppTheme.primaryGreen.withValues(alpha: 0.1)),
                              columns: const [
                                DataColumn(label: Text('Name')),
                                DataColumn(label: Text('Username')),
                                DataColumn(label: Text('Status')),
                                DataColumn(label: Text('Permissions')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: _users.map((u) {
                                return DataRow(cells: [
                                  DataCell(Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: AppTheme.accentBlue
                                            .withValues(alpha: 0.15),
                                        child: Text(
                                            u.fullname.isNotEmpty
                                                ? u.fullname[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                                color: AppTheme.accentBlue,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(u.fullname),
                                    ],
                                  )),
                                  DataCell(Text(u.username)),
                                  DataCell(u.isAdmin
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryGreen,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text('Admin',
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11)),
                                        )
                                      : const Text('User')),
                                  DataCell(Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children:
                                        _permissionChips(u),
                                  )),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            size: 20,
                                            color: AppTheme.accentBlue),
                                        onPressed: () =>
                                            _showUserDialog(user: u),
                                      ),
                                      if (!u.isAdmin)
                                        IconButton(
                                          icon: const Icon(Icons.delete,
                                              size: 20,
                                              color: AppTheme.accentRed),
                                          onPressed: () => _deleteUser(u),
                                        ),
                                    ],
                                  )),
                                ]);
                              }).toList(),
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _permissionChips(AppUser u) {
    final perms = <String>[];
    if (u.permPos == 1) perms.add('POS');
    if (u.permProducts == 1) perms.add('Prod');
    if (u.permCategories == 1) perms.add('Cat');
    if (u.permRestock == 1) perms.add('Rest');
    if (u.permReturns == 1) perms.add('Ret');
    if (u.permTransactions == 1) perms.add('Trans');
    if (u.permUsers == 1) perms.add('Users');
    if (u.permSettings == 1) perms.add('Set');
    return perms
        .map((p) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
              ),
              child: Text(p,
                  style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryGreen)),
            ))
        .toList();
  }

  Future<void> _deleteUser(AppUser u) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Delete "${u.fullname}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style:
                  FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true) {
      await _db.deleteUser(u.id!);
      _load();
    }
  }

  Future<void> _showUserDialog({AppUser? user}) async {
    final isEdit = user != null;
    final fullnameCtrl = TextEditingController(text: user?.fullname ?? '');
    final usernameCtrl = TextEditingController(text: user?.username ?? '');
    final passwordCtrl = TextEditingController();

    int permPos = user?.permPos ?? 0;
    int permProducts = user?.permProducts ?? 0;
    int permCategories = user?.permCategories ?? 0;
    int permRestock = user?.permRestock ?? 0;
    int permReturns = user?.permReturns ?? 0;
    int permTransactions = user?.permTransactions ?? 0;
    int permUsers = user?.permUsers ?? 0;
    int permSettings = user?.permSettings ?? 0;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit User' : 'Add User'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: fullnameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Full Name', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Username', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText:
                          isEdit ? 'New Password (leave blank to keep)' : 'Password',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Permissions',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    children: [
                      _permCheckbox('POS', permPos == 1, (v) {
                        setDialogState(() => permPos = v ? 1 : 0);
                      }),
                      _permCheckbox('Products', permProducts == 1, (v) {
                        setDialogState(() => permProducts = v ? 1 : 0);
                      }),
                      _permCheckbox('Categories', permCategories == 1, (v) {
                        setDialogState(() => permCategories = v ? 1 : 0);
                      }),
                      _permCheckbox('Restock', permRestock == 1, (v) {
                        setDialogState(() => permRestock = v ? 1 : 0);
                      }),
                      _permCheckbox('Returns', permReturns == 1, (v) {
                        setDialogState(() => permReturns = v ? 1 : 0);
                      }),
                      _permCheckbox('Transactions', permTransactions == 1, (v) {
                        setDialogState(() => permTransactions = v ? 1 : 0);
                      }),
                      _permCheckbox('Users', permUsers == 1, (v) {
                        setDialogState(() => permUsers = v ? 1 : 0);
                      }),
                      _permCheckbox('Settings', permSettings == 1, (v) {
                        setDialogState(() => permSettings = v ? 1 : 0);
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (fullnameCtrl.text.trim().isEmpty ||
                    usernameCtrl.text.trim().isEmpty) {
                  return;
                }
                if (!isEdit && passwordCtrl.text.isEmpty) {
                  return;
                }

                String hashedPassword;
                if (passwordCtrl.text.isNotEmpty) {
                  hashedPassword =
                      await compute(_hashPw, passwordCtrl.text);
                } else {
                  hashedPassword = user!.password;
                }

                final u = AppUser(
                  id: user?.id,
                  fullname: fullnameCtrl.text.trim(),
                  username: usernameCtrl.text.trim(),
                  password: hashedPassword,
                  permPos: permPos,
                  permProducts: permProducts,
                  permCategories: permCategories,
                  permRestock: permRestock,
                  permReturns: permReturns,
                  permTransactions: permTransactions,
                  permUsers: permUsers,
                  permSettings: permSettings,
                );
                if (isEdit) {
                  await _db.updateUser(u);
                } else {
                  await _db.insertUser(u);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: Text(isEdit ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _permCheckbox(String label, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      activeColor: AppTheme.primaryGreen,
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      visualDensity: VisualDensity.compact,
    );
  }
}
