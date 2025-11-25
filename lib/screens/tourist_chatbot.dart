import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(TouristGuideApp());
}

class TouristGuideApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tourist Guide Assistant',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      debugShowCheckedModeBanner: false,
      home: TouristChatbot(),
    );
  }
}

class TouristChatbot extends StatefulWidget {
  @override
  _TouristChatbotState createState() => _TouristChatbotState();
}

class _TouristChatbotState extends State<TouristChatbot> {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  String? _lastTopicAsked;
  bool _isTyping = false;

  // Expanded tourist database
  final Map<String, Map<String, String>> _touristDatabase = {
    // Delhi attractions
    'red fort': {
      'description':
          'The Red Fort in Delhi is a historic fort built by Shah Jahan in 1639. It served as the main residence of Mughal emperors and is now a UNESCO World Heritage Site.',
      'timings': '9:30 AM to 4:30 PM, closed on Mondays',
      'tickets': '₹35 for Indians, ₹500 for foreigners',
      'best time': 'October to March',
      'tips': 'Don\'t miss the sound and light show in evenings',
      'nearby': 'Chandni Chowk, Jama Masjid'
    },
    'qutub minar': {
      'description':
          'Qutub Minar is a 73-meter tall minaret built in 1193. It\'s the tallest brick minaret in the world and another UNESCO World Heritage Site.',
      'timings': '7:00 AM to 5:00 PM',
      'tickets': '₹40 for Indians, ₹600 for foreigners',
      'best time': 'October to March',
      'tips': 'Visit early morning to avoid crowds',
      'nearby': 'Mehrauli Archaeological Park'
    },
    'india gate': {
      'description':
          'India Gate is a war memorial dedicated to 70,000 soldiers of the British Indian Army who died in World War I.',
      'timings': 'Open 24 hours',
      'tickets': 'Free entry',
      'best time': 'Evenings for light show',
      'tips': 'Great for evening picnics',
      'nearby': 'Rashtrapati Bhavan'
    },

    // Mumbai attractions
    'gateway of india': {
      'description':
          'The Gateway of India is an arch monument built during the 20th century in Mumbai to commemorate the visit of King George V and Queen Mary.',
      'timings': 'Open 24 hours',
      'tickets': 'Free entry',
      'best time': 'November to February, especially at sunset',
      'tips': 'Combine with a boat ride to Elephanta Caves',
      'nearby': 'Taj Mahal Palace Hotel'
    },
    'marine drive': {
      'description':
          'Marine Drive is a 3.6 km long boulevard along the coast, shaped like a necklace and fondly called the "Queen\'s Necklace".',
      'timings': 'Open 24 hours',
      'tickets': 'Free',
      'best time': 'Early morning or sunset',
      'tips': 'Great for evening walks',
      'nearby': 'Chowpatty Beach'
    },

    // Agra attractions
    'taj mahal': {
      'description':
          'The Taj Mahal is an ivory-white marble mausoleum in Agra, built by Mughal emperor Shah Jahan in memory of his wife Mumtaz Mahal. It\'s one of the Seven Wonders of the World.',
      'timings': 'Sunrise to sunset, closed Fridays',
      'tickets': '₹50 for Indians, ₹1100 for foreigners',
      'best time': 'October to March',
      'tips': 'Visit at sunrise for best photos',
      'nearby': 'Agra Fort'
    },
    'agra fort': {
      'description':
          'Agra Fort is a historical fort built by Emperor Akbar in 1565. It was the main residence of the Mughal emperors until 1638.',
      'timings': '6:00 AM to 6:00 PM',
      'tickets': '₹40 for Indians, ₹550 for foreigners',
      'best time': 'October to March',
      'tips': 'Great view of Taj Mahal from here',
      'nearby': 'Mehtab Bagh'
    },

    // Jaipur attractions
    'hawa mahal': {
      'description':
          'Hawa Mahal or "Palace of Winds" is a unique five-story palace with 953 small windows, built in 1799 for royal women to observe street festivals.',
      'timings': '9:00 AM to 4:30 PM',
      'tickets': '₹50 for Indians, ₹200 for foreigners',
      'best time': 'October to March',
      'tips': 'Best viewed from outside early morning',
      'nearby': 'City Palace'
    },
    'amber fort': {
      'description':
          'Amber Fort is a massive fort-palace complex built in 1592, known for its artistic Hindu-style elements and elephant rides.',
      'timings': '8:00 AM to 6:00 PM',
      'tickets': '₹100 for Indians, ₹500 for foreigners',
      'best time': 'October to March',
      'tips': 'Try the light and sound show',
      'nearby': 'Jaigarh Fort'
    },

    // General information
    'visa': {
      'description':
          'Most foreign nationals need a visa to visit India. E-Visa facility is available for citizens of 166 countries.',
      'process': 'Apply online at indianvisaonline.gov.in',
      'duration': 'e-Visa processed in 72 hours',
      'cost': 'Varies by nationality (₹10-₹100)',
      'tips': 'Apply at least 4 days before travel'
    },
    'currency': {
      'description':
          'Indian currency is the Rupee (₹). Current exchange rate is approximately ₹75-80 per US dollar.',
      'exchange': 'Best to exchange at airports/banks. ATMs widely available.',
      'cards': 'Major credit cards accepted in most establishments',
      'tips': 'Carry small denominations for tips and small purchases'
    },
    'transport': {
      'description':
          'India has diverse transport options from luxury trains to auto-rickshaws.',
      'trains': 'Book via IRCTC website or app',
      'taxis': 'Use Ola/Uber or prepaid taxi counters',
      'metro': 'Available in Delhi, Mumbai, Bangalore, Kolkata',
      'tips': 'For long distances, prefer trains or flights'
    },
  };

  @override
  void initState() {
    super.initState();
    _addBotMessage(
        "Namaste! 👋 I'm your personal tourist guide assistant. How can I help you today?",
        initial: true);
  }

  void _addBotMessage(String message, {bool initial = false}) {
    setState(() {
      _messages.add(ChatMessage(
        message: message,
        isUser: false,
        quickReplies: initial
            ? _buildInitialQuickReplies()
            : _buildFollowUpQuickReplies(),
      ));
      _scrollToBottom();
    });
  }

  List<QuickReply> _buildInitialQuickReplies() {
    return [
      QuickReply(text: '📍 Top Attractions', value: 'attractions'),
      QuickReply(text: '🕐 Timings', value: 'timings'),
      QuickReply(text: '🎟️ Tickets', value: 'tickets'),
      QuickReply(text: '🍲 Local Food', value: 'food'),
      QuickReply(text: '🚖 Transport', value: 'transport'),
    ];
  }

  List<QuickReply> _buildFollowUpQuickReplies() {
    return [
      QuickReply(text: 'Yes', value: 'yes'),
      QuickReply(text: 'No', value: 'no'),
      QuickReply(text: 'More info', value: 'more'),
      QuickReply(text: 'Show map', value: 'map'),
      QuickReply(text: 'Nearby places', value: 'nearby'),
    ];
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSubmitted(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        message: text,
        isUser: true,
      ));
    });

    _messageController.clear();
    _scrollToBottom();

    // Show typing indicator
    setState(() {
      _isTyping = true;
    });

    // Simulate typing delay
    await Future.delayed(Duration(milliseconds: 800));

    // Process the user's message and generate a response
    String response = await _generateResponse(text.toLowerCase());

    // Hide typing indicator
    setState(() {
      _isTyping = false;
    });

    _addBotMessage(response);
  }

  void _handleQuickReply(String value) async {
    String response = '';

    if (value == 'yes' && _lastTopicAsked != null) {
      response = _getDetailedInfo(_lastTopicAsked!);
    } else if (value == 'more' && _lastTopicAsked != null) {
      response = _getAdditionalInfo(_lastTopicAsked!);
    } else if (value == 'no') {
      response = 'Okay, what else would you like to know about?';
    } else if (value == 'map') {
      response =
          'Here\'s the map for $_lastTopicAsked: [Map would appear here]';
    } else if (value == 'nearby') {
      response = _getNearbyPlaces(_lastTopicAsked!);
    } else {
      response = await _generateResponse(value);
    }

    setState(() {
      _messages.add(ChatMessage(
        message: value,
        isUser: true,
        isQuickReply: true,
      ));
    });

    setState(() {
      _isTyping = true;
    });

    await Future.delayed(Duration(milliseconds: 500));

    setState(() {
      _isTyping = false;
    });

    _addBotMessage(response);
  }

  Future<String> _generateResponse(String message) async {
    // Handle short replies based on context
    if (message == 'yes' && _lastTopicAsked != null) {
      return _getDetailedInfo(_lastTopicAsked!);
    }

    if (message == 'tell me more' && _lastTopicAsked != null) {
      return _getAdditionalInfo(_lastTopicAsked!);
    }

    // Check for location queries
    for (String location in _touristDatabase.keys) {
      if (message.contains(location)) {
        _lastTopicAsked = location;
        return '''
About ${location.toUpperCase()}:
${_touristDatabase[location]!['description']}

Would you like to know about:
- Timings
- Ticket prices
- Best time to visit
- Travel tips
''';
      }
    }

    // Handle category queries
    if (message.contains('attractions') || message == 'attractions') {
      _lastTopicAsked = 'attractions';
      return '''
Here are top attractions in India:
🏰 Monuments:
- Taj Mahal, Agra
- Red Fort, Delhi
- Gateway of India, Mumbai
- Hawa Mahal, Jaipur

⛱️ Beaches:
- Baga Beach, Goa
- Juhu Beach, Mumbai
- Radhanagar Beach, Andamans

⛰️ Nature:
- Backwaters, Kerala
- Himalayas, North India
- Dudhsagar Falls, Goa

Which attraction interests you?
''';
    }

    if (message.contains('timings') || message == 'timings') {
      if (_lastTopicAsked != null &&
          _touristDatabase.containsKey(_lastTopicAsked)) {
        return 'Timings for $_lastTopicAsked: ${_touristDatabase[_lastTopicAsked]!['timings']}';
      }
      return 'Most tourist sites are open 9 AM to 5 PM. Could you specify which location?';
    }

    if (message.contains('tickets') || message == 'tickets') {
      if (_lastTopicAsked != null &&
          _touristDatabase.containsKey(_lastTopicAsked)) {
        return 'Ticket prices for $_lastTopicAsked: ${_touristDatabase[_lastTopicAsked]!['tickets']}';
      }
      return 'Ticket prices vary by location. For most monuments: ₹10-50 for Indians, ₹250-1000 for foreigners. Which location?';
    }

    if (message.contains('food') || message == 'food') {
      _lastTopicAsked = 'food';
      return '''
Indian cuisine is diverse! Must-try foods:
🍛 North India: Butter Chicken, Naan, Chole Bhature
🍲 South India: Dosa, Idli, Vada, Biryani
🍢 West India: Vada Pav, Dhokla, Bhelpuri
🍤 East India: Rosogolla, Momos, Fish Curry

Want recommendations for a specific city?
''';
    }

    if (message.contains('transport') || message == 'transport') {
      _lastTopicAsked = 'transport';
      return '''
Transport options in India:
🚕 Taxis/Ola/Uber - Available in most cities
🚇 Metro - Delhi, Mumbai, Bangalore, Kolkata
🚌 Buses - State-run and private options
🚆 Trains - Extensive network (book via IRCTC)
🛺 Auto-rickshaws - Common for short distances

Need info for a specific city?
''';
    }

    if (message.contains('visa') || message == 'visa') {
      _lastTopicAsked = 'visa';
      return '''
India Visa Information:
📝 ${_touristDatabase['visa']!['description']}
⏳ ${_touristDatabase['visa']!['duration']}
💵 ${_touristDatabase['visa']!['cost']}
💡 ${_touristDatabase['visa']!['tips']}

Apply at: ${_touristDatabase['visa']!['process']}
''';
    }

    if (message.contains('currency') || message == 'currency') {
      _lastTopicAsked = 'currency';
      return '''
Currency Information:
💰 ${_touristDatabase['currency']!['description']}
🏦 ${_touristDatabase['currency']!['exchange']}
💳 ${_touristDatabase['currency']!['cards']}
💡 ${_touristDatabase['currency']!['tips']}
''';
    }

    // Default response
    _lastTopicAsked = null;
    return '''
I'm happy to help with:
📍 Attractions - Top tourist spots
🕐 Timings - Opening hours
🎟️ Tickets - Entry fees
🍲 Food - Local cuisine
🚖 Transport - Getting around
💱 Currency - Money exchange
🧳 Visa - Entry requirements

What would you like to know?
''';
  }

  String _getDetailedInfo(String location) {
    if (_touristDatabase.containsKey(location)) {
      return '''
Detailed info about ${location.toUpperCase()}:
⏰ Timings: ${_touristDatabase[location]!['timings']}
💰 Tickets: ${_touristDatabase[location]!['tickets']}
🌤 Best time: ${_touristDatabase[location]!['best time']}
💡 Tips: ${_touristDatabase[location]!['tips']}

Would you like to see a map or nearby places?
''';
    }
    return 'I don\'t have more information about $location. Ask about another place?';
  }

  String _getAdditionalInfo(String location) {
    if (_touristDatabase.containsKey(location)) {
      return '''
More about visiting ${location.toUpperCase()}:
1. Arrive early to avoid crowds
2. Hire a guide for better experience
3. Check weather before visiting
4. Carry water and sun protection
5. Respect local customs and dress codes

Would you like to know about nearby attractions?
''';
    }
    return 'I don\'t have additional info about $location. Ask something else?';
  }

  String _getNearbyPlaces(String location) {
    if (_touristDatabase.containsKey(location) &&
        _touristDatabase[location]!.containsKey('nearby')) {
      return '''
Nearby places to visit from ${location.toUpperCase()}:
${_touristDatabase[location]!['nearby']}

Would you like details about any of these?
''';
    }
    return 'I don\'t have nearby places info for $location. Ask about another place?';
  }

  @override
  Widget build(BuildContext context) {
    // Get the screen width to determine layout type
    double screenWidth = MediaQuery.of(context).size.width;
    bool isDesktopMode = screenWidth > 700;

    return Scaffold(
      appBar: AppBar(
        title: Text('Tourist Guide Assistant'),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFD6C2), // Peach
                  Color(0xFFFF8C82), // Coral
                  Color(0xFFCE93D8), // Warm Purple
                  Color(0xFF7E57C2), // Deep Purple
                ],
              ),
            ),
            child: isDesktopMode
                ? _buildDesktopLayout(constraints)
                : _buildMobileLayout(),
          );
        },
      ),
    );
  }

  // Layout for desktop or larger screens
  Widget _buildDesktopLayout(BoxConstraints constraints) {
    return Row(
      children: [
        // Sidebar for desktop mode - can contain filters, settings, etc.
        Container(
          width: constraints.maxWidth * 0.25, // 25% of the screen width
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: Offset(2, 0),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Popular Destinations',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                SizedBox(height: 16),
                _buildSidebarItem('Delhi', Icons.location_city),
                _buildSidebarItem('Mumbai', Icons.beach_access),
                _buildSidebarItem('Agra', Icons.account_balance),
                _buildSidebarItem('Jaipur', Icons.fort),
                _buildSidebarItem('Goa', Icons.water),
                Divider(height: 32),
                Text(
                  'Quick Info',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                SizedBox(height: 16),
                _buildSidebarItem('Visa Requirements', Icons.card_membership),
                _buildSidebarItem('Currency Exchange', Icons.currency_rupee),
                _buildSidebarItem('Local Transport', Icons.directions_bus),
                _buildSidebarItem('Weather', Icons.wb_sunny),
                Expanded(child: SizedBox()),
                // A footer info section
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    '© 2025 Tourist Guide App',
                    style: TextStyle(
                      color: Colors.deepPurple,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Main chat area
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.all(16.0),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < _messages.length) {
                      return _messages[index];
                    } else {
                      return _buildTypingIndicator();
                    }
                  },
                ),
              ),
              _buildInputArea(),
            ],
          ),
        ),
      ],
    );
  }

  // Layout for mobile screens
  Widget _buildMobileLayout() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.all(8.0),
            itemCount: _messages.length + (_isTyping ? 1 : 0),
            itemBuilder: (context, index) {
              if (index < _messages.length) {
                return _messages[index];
              } else {
                return _buildTypingIndicator();
              }
            },
          ),
        ),
        _buildInputArea(),
      ],
    );
  }

  // Sidebar item for desktop layout
  Widget _buildSidebarItem(String title, IconData icon) {
    return InkWell(
      onTap: () => _handleSubmitted(title.toLowerCase()),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Icon(icon, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: Colors.deepPurple.shade800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            backgroundColor: Colors.deepPurple,
            child: Icon(Icons.assistant, color: Colors.white, size: 20),
            radius: 16,
          ),
          SizedBox(width: 8),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TypingDot(delay: 0),
                SizedBox(width: 4),
                TypingDot(delay: 200),
                SizedBox(width: 4),
                TypingDot(delay: 400),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            children: [
              if (_messages.length > 1) _buildQuickReplyChips(),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Ask about attractions, timings, etc...',
                            border: InputBorder.none,
                          ),
                          onSubmitted: _handleSubmitted,
                          // Make multiline for better input on desktop
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.deepPurple,
                    child: IconButton(
                      icon: Icon(Icons.send, color: Colors.white),
                      onPressed: () =>
                          _handleSubmitted(_messageController.text),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickReplyChips() {
    final lastBotMessage = _messages.lastWhere((msg) => !msg.isUser,
        orElse: () => ChatMessage(message: '', isUser: false));

    if (lastBotMessage.quickReplies.isEmpty) return SizedBox();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: lastBotMessage.quickReplies
            .map((reply) => Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(reply.text),
                    backgroundColor: Colors.deepPurple.withOpacity(0.1),
                    onPressed: () => _handleQuickReply(reply.value),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class ChatMessage extends StatelessWidget {
  final String message;
  final bool isUser;
  final bool isQuickReply;
  final List<QuickReply> quickReplies;

  const ChatMessage({
    Key? key,
    required this.message,
    required this.isUser,
    this.isQuickReply = false,
    this.quickReplies = const [],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Get screen width to adjust message bubble size
    double screenWidth = MediaQuery.of(context).size.width;
    double maxBubbleWidth = screenWidth > 700
        ? screenWidth * 0.5 // 50% of screen on desktop
        : screenWidth * 0.75; // 75% of screen on mobile

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (isQuickReply)
            Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text(
                'You selected:',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser)
                CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.assistant, color: Colors.white, size: 20),
                  radius: 16,
                ),
              SizedBox(width: 8),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Colors.deepPurple
                          : Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isUser ? 15 : 0),
                        topRight: Radius.circular(isUser ? 0 : 15),
                        bottomLeft: Radius.circular(15),
                        bottomRight: Radius.circular(15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8),
              if (isUser)
                CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.person, color: Colors.white, size: 20),
                  radius: 16,
                ),
            ],
          ),
          if (quickReplies.isNotEmpty && !isUser)
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Quick replies:',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class QuickReply {
  final String text;
  final String value;

  QuickReply({required this.text, required this.value});
}

class TypingDot extends StatefulWidget {
  final int delay;

  const TypingDot({Key? key, required this.delay}) : super(key: key);

  @override
  _TypingDotState createState() => _TypingDotState();
}

class _TypingDotState extends State<TypingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.6 + _animation.value * 0.4),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}

// Additional locations data for expanded database
class LocationsDatabase {
  static Map<String, Map<String, String>> getAdditionalLocations() {
    return {
      // Kolkata attractions
      'victoria memorial': {
        'description':
            'Victoria Memorial is a large marble building in Kolkata, built between 1906 and 1921 in memory of Queen Victoria.',
        'timings': '10:00 AM to 5:00 PM, closed on Mondays',
        'tickets': '₹30 for Indians, ₹500 for foreigners',
        'best time': 'October to March',
        'tips': 'Visit the museum inside for historical artifacts',
        'nearby': 'Howrah Bridge, Indian Museum'
      },
      'howrah bridge': {
        'description':
            'Howrah Bridge is a cantilever bridge with a suspended span over the Hooghly River in Kolkata. It\'s one of the busiest bridges in the world.',
        'timings': 'Open 24 hours',
        'tickets': 'Free',
        'best time': 'Early morning or evening',
        'tips': 'Great for photography, especially at sunset',
        'nearby': 'Mullick Ghat Flower Market, Dakshineswar Kali Temple'
      },

      // Varanasi attractions
      'kashi vishwanath temple': {
        'description':
            'Kashi Vishwanath Temple is one of the most famous Hindu temples dedicated to Lord Shiva, located in Varanasi.',
        'timings': '3:00 AM to 11:00 PM',
        'tickets': 'Free, but offerings are appreciated',
        'best time': 'November to February',
        'tips': 'Visit early morning to avoid crowds',
        'nearby': 'Dashashwamedh Ghat, Sankat Mochan Hanuman Temple'
      },
      'dashashwamedh ghat': {
        'description':
            'Dashashwamedh Ghat is the main ghat in Varanasi, known for its spectacular Ganga Aarti ceremony.',
        'timings': 'Ghat open 24 hours, Aarti at 6:45 PM daily',
        'tickets': 'Free viewing, paid seating available',
        'best time': 'Evening for Aarti ceremony',
        'tips': 'Arrive early to get a good viewing spot',
        'nearby': 'Kashi Vishwanath Temple, Manikarnika Ghat'
      },

      // Goa attractions
      'baga beach': {
        'description':
            'Baga Beach is a popular beach in North Goa, known for its nightlife, water sports, and scenic beauty.',
        'timings': 'Open 24 hours',
        'tickets': 'Free access, water sports have separate charges',
        'best time': 'November to February',
        'tips': 'Try water sports like parasailing and jet skiing',
        'nearby': 'Calangute Beach, Anjuna Flea Market'
      },
      'dudhsagar falls': {
        'description':
            'Dudhsagar Falls is a four-tiered waterfall located on the Mandovi River in Goa, among the tallest in India.',
        'timings': '9:00 AM to 5:00 PM',
        'tickets': '₹400 for entry + jeep ride',
        'best time': 'June to September (monsoon)',
        'tips': 'Wear comfortable shoes for trekking',
        'nearby': 'Bhagwan Mahavir Wildlife Sanctuary, Mollem National Park'
      },

      // Additional general categories
      'safety': {
        'description':
            'India is generally safe for tourists, but take normal precautions.',
        'tips':
            'Avoid isolated areas at night, keep valuables secure, use registered taxis',
        'emergency': 'Police: 100, Ambulance: 108, Tourist Police: 1363',
        'women travelers':
            'Consider joining group tours, dress modestly in religious places',
        'health': 'Drink bottled water, carry basic medications'
      },
      'weather': {
        'description':
            'India has diverse climate zones from Himalayan cold to tropical south.',
        'summer': 'March to June (very hot, 30-45°C)',
        'monsoon': 'July to September (heavy rainfall in most regions)',
        'winter': 'October to February (pleasant, 10-25°C, colder in north)',
        'best time': 'October to March for most regions'
      },
      'festivals': {
        'description':
            'India celebrates numerous festivals throughout the year.',
        'holi': 'Festival of colors (February/March)',
        'diwali': 'Festival of lights (October/November)',
        'navratri': 'Nine nights of dance and worship (September/October)',
        'pongal': 'Harvest festival in South India (January)',
        'tips': 'Research local customs before participating'
      }
    };
  }
}

// Helper class for managing conversation state
class ConversationManager {
  final String lastQuery;
  final String lastResponse;
  final String? currentTopic;
  final List<String> suggestedFollowUps;

  ConversationManager({
    required this.lastQuery,
    required this.lastResponse,
    this.currentTopic,
    this.suggestedFollowUps = const [],
  });

  ConversationManager copyWith({
    String? lastQuery,
    String? lastResponse,
    String? currentTopic,
    List<String>? suggestedFollowUps,
  }) {
    return ConversationManager(
      lastQuery: lastQuery ?? this.lastQuery,
      lastResponse: lastResponse ?? this.lastResponse,
      currentTopic: currentTopic ?? this.currentTopic,
      suggestedFollowUps: suggestedFollowUps ?? this.suggestedFollowUps,
    );
  }
}

// Extended features that could be added for future expansion
class ExtendedFeatures {
  // API integration for real-time data
  static Future<String> fetchWeatherData(String location) async {
    // This would be implemented with an actual API
    await Future.delayed(Duration(seconds: 1));
    return 'Current weather in $location: 28°C, Sunny';
  }

  // Language translation capability
  static String translateText(String text, String targetLanguage) {
    // Placeholder for translation functionality
    return 'Translated text would appear here';
  }

  // Currency conversion
  static String convertCurrency(
      double amount, String fromCurrency, String toCurrency) {
    Map<String, double> rates = {
      'USD': 75.0, // USD to INR
      'EUR': 85.0, // EUR to INR
      'GBP': 100.0, // GBP to INR
    };

    if (fromCurrency == 'INR') {
      return '${amount / rates[toCurrency]!} $toCurrency';
    } else if (toCurrency == 'INR') {
      return '${amount * rates[fromCurrency]!} $toCurrency';
    }

    return 'Conversion from $fromCurrency to $toCurrency not available';
  }
}
