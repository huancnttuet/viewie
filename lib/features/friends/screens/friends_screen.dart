import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/friend_provider.dart';
import '../../../models/user_model.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Friends'),
            Tab(text: 'Requests'),
            Tab(text: 'Add'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFriendsList(),
          _buildRequestsList(),
          _buildAddFriends(),
        ],
      ),
    );
  }

  Widget _buildFriendsList() {
    return Consumer<FriendProvider>(
      builder: (context, friendProvider, _) {
        if (friendProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (friendProvider.friends.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 80,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(height: 16),
                Text(
                  'No friends yet',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Search for friends to add them!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: friendProvider.friends.length,
          itemBuilder: (context, index) {
            final friend = friendProvider.friends[index];
            return _buildFriendTile(friend);
          },
        );
      },
    );
  }

  Widget _buildFriendTile(UserModel friend) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: friend.photoUrl != null
              ? NetworkImage(friend.photoUrl!)
              : null,
          child: friend.photoUrl == null
              ? Text(friend.displayName[0].toUpperCase())
              : null,
        ),
        title: Text(friend.displayName),
        subtitle: Text(friend.email),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.person_remove, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Remove Friend'),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            if (value == 'remove') {
              _confirmRemoveFriend(friend);
            }
          },
        ),
      ),
    );
  }

  void _confirmRemoveFriend(UserModel friend) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Friend'),
        content: Text('Are you sure you want to remove ${friend.displayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final authProvider = context.read<AuthProvider>();
              context.read<FriendProvider>().removeFriend(
                authProvider.user!.uid,
                friend.uid,
              );
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsList() {
    return Consumer<FriendProvider>(
      builder: (context, friendProvider, _) {
        if (friendProvider.pendingRequests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mail_outline, size: 80, color: Colors.grey.shade600),
                const SizedBox(height: 16),
                Text(
                  'No pending requests',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: friendProvider.pendingRequests.length,
          itemBuilder: (context, index) {
            final request = friendProvider.pendingRequests[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundImage: request.fromUserPhotoUrl != null
                      ? NetworkImage(request.fromUserPhotoUrl!)
                      : null,
                  child: request.fromUserPhotoUrl == null
                      ? Text(request.fromUserName[0].toUpperCase())
                      : null,
                ),
                title: Text(request.fromUserName),
                subtitle: const Text('Wants to be your friend'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () async {
                        final friendProvider = context.read<FriendProvider>();
                        final authProvider = context.read<AuthProvider>();

                        final success = await friendProvider.acceptRequest(
                          request.id,
                        );
                        if (success && mounted) {
                          // Refresh user to get updated friendIds
                          await authProvider.refreshUser();
                          if (authProvider.user != null) {
                            // Load friends with updated friendIds
                            await friendProvider.loadFriends(
                              authProvider.user!.friendIds,
                            );
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${request.fromUserName} is now your friend!',
                                ),
                              ),
                            );
                            // Switch to Friends tab
                            _tabController.animateTo(0);
                          }
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () {
                        friendProvider.rejectRequest(request.id);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAddFriends() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Search field
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by email or name',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        context.read<FriendProvider>().clearSearch();
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              if (value.length >= 2) {
                final authProvider = context.read<AuthProvider>();
                context.read<FriendProvider>().searchUsers(
                  value,
                  authProvider.user!.uid,
                );
              } else {
                context.read<FriendProvider>().clearSearch();
              }
              setState(() {}); // Rebuild to show/hide clear button
            },
          ),
          const SizedBox(height: 16),

          // Search results
          Expanded(
            child: Consumer<FriendProvider>(
              builder: (context, friendProvider, _) {
                if (friendProvider.isSearching) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (_searchController.text.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search,
                          size: 80,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Search for friends',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                if (friendProvider.searchResults.isEmpty) {
                  return const Center(
                    child: Text(
                      'No users found',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: friendProvider.searchResults.length,
                  itemBuilder: (context, index) {
                    final user = friendProvider.searchResults[index];
                    final authProvider = context.read<AuthProvider>();
                    final isAlreadyFriend =
                        authProvider.user?.friendIds.contains(user.uid) ??
                        false;
                    final hasSentRequest = friendProvider.hasSentRequestTo(
                      user.uid,
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user.photoUrl != null
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child: user.photoUrl == null
                              ? Text(user.displayName[0].toUpperCase())
                              : null,
                        ),
                        title: Text(user.displayName),
                        subtitle: Text(user.email),
                        trailing: isAlreadyFriend
                            ? const Chip(label: Text('Friend'))
                            : hasSentRequest
                            ? const Chip(
                                label: Text('Sent'),
                                backgroundColor: Colors.grey,
                              )
                            : ElevatedButton(
                                onPressed: () async {
                                  final success = await friendProvider
                                      .sendRequest(
                                        authProvider.user!,
                                        user.uid,
                                      );
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'Friend request sent!'
                                              : 'Failed to send request',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Add'),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
