import 'package:flutter/material.dart';
import '../api_service.dart';

String processMessage(String message) {
  message = message
      .replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '')
      .trim();
  return message;
}

class MessagesPage extends StatefulWidget {
  final int userId;
  final int chatId;
  final String title;

  const MessagesPage({
    super.key,
    required this.userId,
    required this.chatId,
    required this.title,
  });

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  List<dynamic> messages = [];
  bool isThinking = false;
  final TextEditingController _controller = TextEditingController();

  Future<void> fetchMessages() async {
    final res = await ApiService.getChatDetails(
      userId: widget.userId,
      chatId: widget.chatId,
    );
    if (res != null && res['messages'] != null) {
      setState(() {
        messages = res['messages'];
      });
    }
  }

  Future<void> sendMessage(String content) async {
    setState(() {
      isThinking = true;
    });
    final res = await ApiService.sendMessage(
      userId: widget.userId,
      chatId: widget.chatId,
      content: content,
    );
    if (res) {
      _controller.clear();
      fetchMessages(); // refresh to get both user and LLM reply
    }
    setState(() {
      isThinking = false;
    });
  }

  @override
  void initState() {
    super.initState();
    fetchMessages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (_, i) {
                final msg = messages[i];
                final isUser = i % 2 == 0; // crude way to alternate
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blue[100] : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    // child: Text(processMessage(msg['content'])),
                    child: Text(
                      processMessage(msg['content']),
                      style: const TextStyle(
                          color: Colors.black), // force readable color
                    ),
                  ),
                );
              },
            ),
          ),
          if (isThinking)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                    child: TextField(
                  controller: _controller,
                  onSubmitted: (text) {
                    final text = _controller.text.trim();
                    if (text.isNotEmpty) {
                      sendMessage(text);
                    }
                    ;
                  },
                )),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isNotEmpty) {
                      sendMessage(text);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
