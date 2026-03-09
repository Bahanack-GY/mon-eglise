# MyChurch App - Components Documentation

This directory contains reusable UI components for the MyChurch application.

## Available Components

### HomeHeader

A clean and modern home page header component that displays a personalized greeting with the user's name, profile picture, and notification bell.

#### Features
- Personalized greeting with user's name ("Hello, [Name]!")
- Circular profile picture with border
- Fallback to initials-based avatar if no image provided
- Notification bell icon with optional badge
- Unread notification counter (shows "9+" for counts over 9)
- Responsive and adaptive design
- Clean shadow effect for visual depth

#### Properties

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| `userName` | `String` | Yes | The user's name to display in the greeting |
| `profileImageUrl` | `String?` | No | URL or path to the user's profile image |
| `onNotificationTap` | `VoidCallback?` | No | Callback function when notification icon is tapped |
| `unreadCount` | `int?` | No | Number of unread notifications to display in badge |

#### Usage

```dart
import 'package:mychurch/components/home_header.dart';

HomeHeader(
  userName: 'Siyam Ahamed',
  profileImageUrl: 'https://example.com/profile.jpg',
  onNotificationTap: () {
    Navigator.pushNamed(context, '/notifications');
  },
  unreadCount: 5,
)
```

#### Examples

**Basic usage:**
```dart
HomeHeader(
  userName: 'John Doe',
)
```

**With notification badge:**
```dart
HomeHeader(
  userName: 'John Doe',
  onNotificationTap: () {
    print('Notifications tapped');
  },
  unreadCount: 3,
)
```

**With profile image:**
```dart
HomeHeader(
  userName: 'John Doe',
  profileImageUrl: 'https://example.com/avatar.jpg',
  onNotificationTap: () => _handleNotifications(),
  unreadCount: 10,
)
```

#### Design Specifications

- **Greeting Font Size**: 14px (light gray) + 18px (name, semi-bold)
- **Profile Picture Size**: 44x44px circular with 2px border
- **Notification Icon Size**: 24px
- **Badge Color**: Red with white text
- **Badge Text**: Shows count up to 9, then "9+"
- **Shadow**: Subtle elevation with black 5% opacity, 4px blur

---

### CustomBottomNavBar

A custom bottom navigation bar with a green color scheme, following Material Design principles.

#### Features
- 5 navigation items: Home, Search, Analytics, History, and Profile
- Smooth icon transitions between selected and unselected states
- Green primary color theme (#4CAF50)
- Elevated shadow effect for visual depth
- Responsive to user interactions
- Safe area padding for notched devices

#### Properties

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| `currentIndex` | `int` | Yes | The currently selected navigation item index (0-4) |
| `onTap` | `Function(int)` | Yes | Callback function when a navigation item is tapped |

#### Usage

```dart
import 'package:mychurch/components/custom_bottom_nav_bar.dart';

class MyPage extends StatefulWidget {
  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildBody() {
    // Return different content based on _currentIndex
    switch (_currentIndex) {
      case 0:
        return HomePage();
      case 1:
        return SearchPage();
      case 2:
        return AnalyticsPage();
      case 3:
        return HistoryPage();
      case 4:
        return ProfilePage();
      default:
        return HomePage();
    }
  }
}
```

#### Navigation Items

The bottom navigation bar includes the following items:

1. **Home** (Index 0)
   - Icon: `Icons.home_outlined` / `Icons.home` (selected)
   - Purpose: Navigate to the main home screen

2. **Search** (Index 1)
   - Icon: `Icons.search_outlined` / `Icons.search` (selected)
   - Purpose: Search for churches, quests, or content

3. **Analytics** (Index 2)
   - Icon: `Icons.analytics_outlined` / `Icons.analytics` (selected)
   - Purpose: View contribution analytics and statistics

4. **History** (Index 3)
   - Icon: `Icons.history_outlined` / `Icons.history` (selected)
   - Purpose: View contribution and activity history

5. **Profile** (Index 4)
   - Icon: `Icons.person_outline` / `Icons.person` (selected)
   - Purpose: Access user profile and settings

#### Customization

To customize the colors or styling:

```dart
// In custom_bottom_nav_bar.dart, modify these values:

final primaryGreen = const Color(0xFF4CAF50); // Change primary color
final inactiveGray = const Color(0xFF9E9E9E); // Change inactive color

// Adjust spacing:
padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),

// Modify icon size:
size: 24, // Change icon size

// Adjust label font size:
fontSize: 12, // Change label font size
```

#### Example Implementation

See [bottom_nav_example.dart](bottom_nav_example.dart) for a complete working example with page navigation.

#### Design Specifications

- **Primary Color**: Green (#4CAF50)
- **Inactive Color**: Gray (#9E9E9E)
- **Icon Size**: 24px
- **Label Font Size**: 12px
- **Selected Font Weight**: 600 (Semi-bold)
- **Inactive Font Weight**: 400 (Regular)
- **Shadow**: Black with 10% opacity, 10px blur, -2px vertical offset

#### Accessibility

The component includes:
- Clear visual feedback for selected state
- Sufficient touch target size (Material Design guidelines)
- Semantic labels for screen readers
- Color contrast for visibility

#### Best Practices

1. **State Management**: Store `currentIndex` in a state management solution for larger apps (Riverpod, Bloc, Provider)

2. **Page Persistence**: Use `IndexedStack` to preserve state across navigation:
   ```dart
   IndexedStack(
     index: _currentIndex,
     children: _pages,
   )
   ```

3. **Deep Linking**: Integrate with navigation packages like `go_router` for URL-based navigation

4. **Animation**: Add page transition animations for smoother UX:
   ```dart
   AnimatedSwitcher(
     duration: const Duration(milliseconds: 300),
     child: _pages[_currentIndex],
   )
   ```

## Future Components

Consider adding these components:
- Custom app bar
- Church card widget
- Quest/campaign card
- Contribution form
- Profile avatar
- Notification badge
- Loading indicators
- Error screens
- Empty state widgets

---

**Note**: This component is designed to be flexible and reusable across the application. Feel free to extend or modify it based on your specific needs.
