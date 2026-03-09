import '../services/api_service.dart';

/// API Usage Examples
/// This file shows how to use the ApiService in your app

class ApiExamples {
  final ApiService _api = ApiService();

  /// Example: Login
  Future<void> exampleLogin(String email, String password) async {
    final response = await _api.login(email, password);

    if (response['success']) {
      // Login successful
      final userData = response['data']['user'];
      print('Logged in as: ${userData['name']}');
      // Navigate to home page
    } else {
      // Login failed
      print('Login failed: ${response['message']}');
      // Show error message to user
    }
  }

  /// Example: Register
  Future<void> exampleRegister({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _api.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );

    if (response['success']) {
      // Registration successful
      print('Registered successfully');
      // Navigate to church search page
    } else {
      // Registration failed
      print('Registration failed: ${response['message']}');
    }
  }

  /// Example: Get user profile
  Future<void> exampleGetProfile() async {
    final response = await _api.getProfile();

    if (response['success']) {
      final user = response['data']['user'];
      print('User: ${user['name']}');
    }
  }

  /// Example: Get churches
  Future<void> exampleGetChurches() async {
    final response = await _api.getChurches(
      filters: {'search': 'Grace', 'location': 'New York'},
    );

    if (response['success']) {
      final churches = response['data']['churches'] as List;
      for (var church in churches) {
        print('Church: ${church['name']}');
      }
    }
  }

  /// Example: Follow church
  Future<void> exampleFollowChurch(String churchId) async {
    final response = await _api.followChurch(churchId);

    if (response['success']) {
      print('Followed church successfully');
    }
  }

  /// Example: Get quests
  Future<void> exampleGetQuests() async {
    final response = await _api.getQuests(
      filters: {'church_id': '123', 'status': 'active'},
    );

    if (response['success']) {
      final quests = response['data']['quests'] as List;
      for (var quest in quests) {
        print('Quest: ${quest['title']}');
      }
    }
  }

  /// Example: Contribute to quest
  Future<void> exampleContribute(String questId, double amount) async {
    final response = await _api.contributeToQuest(questId, amount);

    if (response['success']) {
      print('Contribution successful');
      final contribution = response['data']['contribution'];
      print('Contribution ID: ${contribution['id']}');
    }
  }

  /// Example: Get user contributions
  Future<void> exampleGetContributions() async {
    final response = await _api.getContributions();

    if (response['success']) {
      final contributions = response['data']['contributions'] as List;
      for (var contribution in contributions) {
        print('Contributed: ${contribution['amount']} FCFA');
      }
    }
  }

  /// Example: Logout
  Future<void> exampleLogout() async {
    final response = await _api.logout();

    if (response['success']) {
      print('Logged out successfully');
      // Navigate to login page
    }
  }
}
