# MyChurch App - Models Documentation

This directory contains all the data models for the MyChurch application, following the class diagram specifications.

## Overview

The application uses a robust, immutable model architecture with the following features:
- Automatic UUID generation for unique identifiers
- Immutable data structures with `copyWith` methods
- JSON serialization/deserialization support
- Comprehensive equality and hash code implementations
- Type-safe date/time handling
- Clear separation of concerns

## Models

### 1. Church (`church.dart`)
Represents a church organization in the system.

**Properties:**
- `id`: Unique identifier (UUID)
- `name`: Church name
- `address`: Physical address
- `phone`: Contact phone number
- `email`: Contact email
- `location`: City/location information
- `createdAt`: Creation timestamp
- `updatedAt`: Last update timestamp

**Methods:**
- `publishInfo()`: Publishes church information
- `initiateQuest()`: Creates a new quest/campaign

### 2. User (`user.dart`)
Represents a user/member in the system.

**Properties:**
- `id`: Unique identifier (UUID)
- `name`: User's full name
- `email`: Email address
- `phone`: Phone number
- `role`: User role (member, admin, superadmin)
- `createdAt`: Account creation timestamp
- `updatedAt`: Last update timestamp

**Methods:**
- `subscribeToChurch()`: Subscribe to a church
- `contribute()`: Make a contribution to a quest
- `viewHistory()`: View contribution history

### 3. Quest (`quest.dart`)
Represents a fundraising campaign or church event.

**Properties:**
- `id`: Unique identifier (UUID)
- `churchId`: Associated church ID
- `type`: Quest type (fundraising, event, mission)
- `description`: Detailed description
- `amount`: Target amount
- `createdAt`: Creation timestamp
- `updatedAt`: Last update timestamp
- `repeatedAt`: Optional recurring schedule

### 4. Publication (`publication.dart`)
Represents announcements or content published by churches.

**Properties:**
- `id`: Unique identifier (UUID)
- `churchId`: Publishing church ID
- `title`: Publication title
- `content`: Publication content/body
- `createdAt`: Publication timestamp
- `updatedAt`: Last update timestamp

### 5. Subscription (`subscription.dart`)
Links users to churches they follow.

**Properties:**
- `id`: Unique identifier (UUID)
- `userId`: Subscribed user ID
- `churchId`: Subscribed church ID
- `subscribedAt`: Subscription timestamp

### 6. Notification (`notification.dart`)
System notifications sent to users.

**Properties:**
- `id`: Unique identifier (UUID)
- `subscriptionId`: Related subscription (optional)
- `title`: Notification title
- `message`: Notification content
- `sentAt`: Sent timestamp
- `isRead`: Read status

**Methods:**
- `markAsRead()`: Marks notification as read

### 7. Contribution (`contribution.dart`)
Represents a financial contribution to a quest.

**Properties:**
- `id`: Unique identifier (UUID)
- `userId`: Contributing user ID
- `questId`: Target quest ID
- `amount`: Contribution amount
- `date`: Contribution timestamp

### 8. Transaction (`transaction.dart`)
Represents a financial transaction with commission handling.

**Properties:**
- `id`: Unique identifier (UUID)
- `contributionId`: Related contribution ID
- `amount`: Total transaction amount
- `churchNetAmount`: Amount to church (after commission)
- `iasAmount`: Platform commission
- `createdAt`: Transaction timestamp

**Methods:**
- `fromContribution()`: Factory constructor with commission calculation
- `commissionPercentage`: Getter for commission percentage

### 9. PaymentService (`payment_service.dart`)
Handles payment processing integration.

**Properties:**
- `id`: Unique identifier (UUID)
- `provider`: Payment provider name (Stripe, PayPal, etc.)

**Methods:**
- `processPayment()`: Processes a payment transaction
- `getPaymentStatus()`: Retrieves payment status

### 10. SuperAdmin (`super_admin.dart`)
Represents system administrators with elevated privileges.

**Properties:**
- `id`: Unique identifier (UUID)
- `userId`: Associated user account ID

**Methods:**
- `validateChurch()`: Validates and approves churches
- `manageDirectory()`: Manages church directory

### 11. IAS (`ias.dart`)
Internal Administration System for platform management.

**Properties:**
- `id`: Unique identifier (UUID)
- `name`: IAS/Platform name

**Methods:**
- `calculateCommission()`: Calculates standard commission (5%)
- `calculateCommissionWithRate()`: Calculates custom commission
- `calculateNetAmount()`: Calculates net after commission
- `getCommissionBreakdown()`: Returns detailed breakdown

## Usage

### Importing Models

Import all models at once:
```dart
import 'package:mychurch/models/models.dart';
```

Or import individual models:
```dart
import 'package:mychurch/models/church.dart';
import 'package:mychurch/models/user.dart';
```

### Creating Instances

```dart
// Create a new church
final church = Church(
  name: 'Grace Community Church',
  address: '123 Main St',
  phone: '+1234567890',
  email: 'contact@gracechurch.com',
  location: 'New York',
);

// Create a user
final user = User(
  name: 'John Doe',
  email: 'john@example.com',
  phone: '+1234567890',
  role: 'member',
);

// Create a quest
final quest = Quest(
  churchId: church.id,
  type: 'fundraising',
  description: 'Building fund for new community center',
  amount: 50000.0,
);
```

### Using CopyWith

```dart
final updatedChurch = church.copyWith(
  phone: '+9876543210',
  updatedAt: DateTime.now(),
);
```

### JSON Serialization

```dart
// To JSON
final json = church.toJson();

// From JSON
final churchFromJson = Church.fromJson(json);
```

### Transaction with Commission

```dart
// Create transaction with automatic commission calculation
final transaction = Transaction.fromContribution(
  contributionId: contribution.id,
  amount: 1000.0,
  commissionRate: 0.05, // 5%
);

print('Church receives: ${transaction.churchNetAmount}'); // 950.0
print('Platform commission: ${transaction.iasAmount}'); // 50.0
```

### IAS Commission Calculations

```dart
final ias = IAS(name: 'MyChurch Platform');

// Calculate commission (5% default)
final commission = ias.calculateCommission(1000.0); // 50.0

// Get detailed breakdown
final breakdown = ias.getCommissionBreakdown(1000.0);
// {
//   'totalAmount': 1000.0,
//   'commission': 50.0,
//   'netAmount': 950.0,
//   'commissionPercentage': 5.0
// }
```

## Architecture Notes

### Immutability
All models are immutable. Use `copyWith()` to create modified versions.

### UUID Generation
Each model automatically generates a UUID if no ID is provided. This uses the `uuid` package.

### Timestamps
DateTime fields are automatically set to `DateTime.now()` if not provided.

### Validation
While basic type safety is enforced, you may want to add validation layers in your business logic or use packages like `freezed` for more advanced validation.

## Future Enhancements

Consider implementing:
1. **Validation Layer**: Add input validation using packages like `formz` or `dartz`
2. **Code Generation**: Use `freezed` and `json_serializable` for automatic code generation
3. **Repository Pattern**: Create repository classes to handle CRUD operations
4. **State Management**: Integrate with Riverpod, Bloc, or Provider
5. **Database Integration**: Add SQLite/Hive for local storage or Firebase for cloud
6. **API Integration**: Create service classes to sync with backend APIs

## Testing

Each model includes proper equality operators and hash codes, making them easy to test:

```dart
test('Church equality works correctly', () {
  final church1 = Church(
    id: '123',
    name: 'Test Church',
    address: 'Test Address',
    phone: '1234',
    email: 'test@test.com',
    location: 'Test',
  );

  final church2 = Church(
    id: '123',
    name: 'Test Church',
    address: 'Test Address',
    phone: '1234',
    email: 'test@test.com',
    location: 'Test',
  );

  expect(church1, equals(church2));
});
```

## Dependencies

- `uuid: ^4.5.1` - For UUID generation
- `intl: ^0.19.0` - For date/time formatting (optional)
- `json_annotation: ^4.9.0` - For JSON serialization annotations (if using code generation)

---

**Note**: These models provide the foundation for your application. You'll need to implement the actual business logic in service/repository layers and integrate with your chosen state management solution.
