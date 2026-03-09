# FQuery Usage Guide

## Installation
FQuery is already installed in your project. It works with Flutter Hooks for state management.

## Basic Concepts

### 1. Convert Widget to HookWidget
```dart
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fquery/fquery.dart';

class MyPage extends HookWidget {  // Use HookWidget instead of StatelessWidget
  const MyPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Your fquery hooks go here
  }
}
```

### 2. Use Query (GET requests)
```dart
final churchesQuery = useQuery(
  ['churches'],  // Query key as list
  () async {
    final response = await ApiService().getChurches();
    if (response['success']) {
      return response['data']['churches'];
    }
    throw Exception(response['message']);
  },
  context: context,  // Required
);

// Check status
if (churchesQuery.isLoading) {
  return CircularProgressIndicator();
}

if (churchesQuery.isError) {
  return Text('Error: ${churchesQuery.error}');
}

// Use data
final churches = churchesQuery.data as List;
```

### 3. Use Mutation (POST/PUT/DELETE requests)
```dart
final followMutation = useMutation(
  (String churchId) async {
    final response = await ApiService().followChurch(churchId);
    if (response['success']) {
      return response['data'];
    }
    throw Exception(response['message']);
  },
  context: context,
  onSuccess: (data, variables) {
    // Refetch queries
    queryClient(context).invalidateQueries(['churches']);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Success!')),
    );
  },
);

// Use mutation
ElevatedButton(
  onPressed: () => followMutation.mutate('church-id'),
  child: Text('Follow'),
)
```

### 4. Query with Parameters
```dart
final churchQuery = useQuery(
  ['church', churchId],  // Include parameters in key
  () async {
    final response = await ApiService().getChurch(churchId);
    if (response['success']) {
      return response['data']['church'];
    }
    throw Exception(response['message']);
  },
  context: context,
);
```

### 5. Pagination Example
```dart
final page = useState(1);

final questsQuery = useQuery(
  ['quests', page.value],
  () async {
    final response = await ApiService().getQuests(
      filters: {'page': page.value.toString()},
    );
    if (response['success']) {
      return response['data']['quests'];
    }
    throw Exception(response['message']);
  },
  context: context,
);

// Next page
ElevatedButton(
  onPressed: () => page.value++,
  child: Text('Next Page'),
)
```

## Real Examples

### Login Page Example
```dart
class LoginPageWithFQuery extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final email = useState('');
    final password = useState('');

    final loginMutation = useMutation(
      (Map<String, String> creds) async {
        final response = await ApiService().login(
          creds['email']!,
          creds['password']!,
        );
        if (response['success']) {
          return response['data'];
        }
        throw Exception(response['message']);
      },
      context: context,
      onSuccess: (data, variables) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        );
      },
    );

    return Scaffold(
      body: Column(
        children: [
          TextField(
            onChanged: (value) => email.value = value,
          ),
          TextField(
            onChanged: (value) => password.value = value,
            obscureText: true,
          ),
          ElevatedButton(
            onPressed: () => loginMutation.mutate({
              'email': email.value,
              'password': password.value,
            }),
            child: Text('Login'),
          ),
        ],
      ),
    );
  }
}
```

### Churches List Example
```dart
class ChurchesListPage extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final churchesQuery = useQuery(
      ['churches'],
      () async {
        final response = await ApiService().getChurches();
        if (response['success']) {
          return response['data']['churches'];
        }
        throw Exception(response['message']);
      },
      context: context,
    );

    if (churchesQuery.isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (churchesQuery.isError) {
      return Center(child: Text('Error: ${churchesQuery.error}'));
    }

    final churches = churchesQuery.data as List;

    return ListView.builder(
      itemCount: churches.length,
      itemBuilder: (context, index) {
        return ListTile(
          title: Text(churches[index]['name']),
        );
      },
    );
  }
}
```

## Benefits of FQuery
1. **Automatic Caching** - Data is cached automatically
2. **Background Updates** - Refetches data when stale
3. **Loading States** - Easy access to loading/error states
4. **Optimistic Updates** - Update UI before server responds
5. **Query Invalidation** - Refresh data when mutations succeed

## API Service Integration
Your `ApiService` is already set up. Just wrap the API calls with useQuery/useMutation hooks.
