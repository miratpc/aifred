import 'package:flutter/material.dart';
import '../api_service.dart';
import 'message.dart';

String processMessage(String message) {
  // remove all newlines and tabs
  message = message.replaceAll(RegExp(r'[\n\t]'), ' ');

  message = message
      .replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '')
      .trim();

  if (message.length < 20) {
    return message;
  } else {
    return '${message.substring(0, 20)}...';
  }
}

class ChatPage extends StatefulWidget {
  final int userId;
  const ChatPage({super.key, required this.userId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late Future<List<dynamic>> chats;
  Map<int, bool> selectedFlag = {};
  bool isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    chats = ApiService.getChats(widget.userId);
  }

  // Create a new chat
  void createChat() {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Enter Chat Title'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'Chat title'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  ApiService.createChat(widget.userId, controller.text)
                      .then((_) {
                    setState(() {
                      chats = ApiService.getChats(widget.userId);
                    });
                    if (context.mounted) Navigator.pop(context);
                  });
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  // Delete selected chats
  Future<void> deleteChats() async {
    final List<int> chatIdsToDelete = selectedFlag.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    if (chatIdsToDelete.isNotEmpty) {
      // wait for all deletions to finish
      await Future.wait(
        chatIdsToDelete
            .map((chatId) => ApiService.deleteChat(widget.userId, chatId)),
      );

      setState(() {
        chats = ApiService.getChats(widget.userId); // refresh the list
        selectedFlag.clear();
        isSelectionMode = false;
      });
    }
  }

  // Toggle chat selection
  void toggleSelection(int chatId) {
    setState(() {
      selectedFlag[chatId] = !(selectedFlag[chatId] ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat'),
        leading: const Icon(null),
        actions: [
          if (isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Deletion'),
                    content: const Text(
                        'Are you sure you want to delete the selected chats?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          deleteChats();
                        },
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.select_all),
            onPressed: () {
              setState(() {
                isSelectionMode = !isSelectionMode;
                selectedFlag.clear();
              });
            },
          ),
        ],
      ),
      body: FutureBuilder(
        future: chats,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
                child: Text(
                    'No chats available. Create one by pressing the big button.'));
          } else {
            final chatList = snapshot.data!;
            return ListView.builder(
              itemCount: chatList.length,
              itemBuilder: (context, index) {
                final chat = chatList[index];
                final chatId = chat['id'];
                final isSelected = selectedFlag[chatId] ?? false;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6), // spacing between tiles
                  child: ListTile(
                    title: Text(chat['title']),
                    contentPadding: const EdgeInsets.all(8.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      side: BorderSide(
                        color: isSelected ? Colors.blue : Colors.grey,
                        width: 1.0,
                      ),
                    ),
                    tileColor: isSelected ? Colors.grey[800] : Colors.grey[900],
                    subtitle: Text(
                      chat['messages'].isNotEmpty
                          ? processMessage(chat['messages'].last['content'])
                          : 'No messages available',
                    ),
                    onTap: () {
                      if (isSelectionMode) {
                        toggleSelection(chatId);
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MessagesPage(
                              userId: widget.userId,
                              chatId: chat['id'],
                              title: chat['title'],
                            ),
                          ),
                        );
                      }
                    },
                    leading: isSelectionMode
                        ? Checkbox(
                            value: isSelected,
                            onChanged: (value) {
                              toggleSelection(chatId);
                            },
                          )
                        : null,
                    selected: isSelected,
                  ),
                );
              },
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: createChat,
        child: const Icon(Icons.add),
      ),
    );
  }
}
