# Test Directory Documentation

This directory contains comprehensive unit tests for the Muse EEG Flutter application. All tests are written using Flutter's testing framework and follow best practices for testing Dart/Flutter code.

## 📁 Directory Structure

```
test/
├── README.md                           # This file
├── models/                             # Data model tests
│   ├── muse_device_test.dart          # MuseDevice model tests
│   ├── muse_data_test.dart            # MuseData model tests
│   └── muse_status_test.dart          # MuseStatus model tests
└── services/                           # Service layer tests
    └── muse_platform_channel_test.dart # Platform channel service tests
```

## 🧪 Test Coverage

### **Data Models (24 tests)**
- **MuseDevice**: 6 tests covering construction, serialization, and edge cases
- **MuseData**: 8 tests covering EEG data handling, timestamps, and optional fields
- **MuseStatus**: 10 tests covering connection states, serialization, and validation

### **Services (12 tests)**
- **MusePlatformChannel**: 12 tests covering singleton pattern, method channels, event channels, and error handling

### **Total Test Count: 36 tests**

## 🚀 Running Tests

### **Run All Tests**
```bash
flutter test
```

### **Run Specific Test Files**
```bash
# Run only model tests
flutter test test/models/

# Run only service tests
flutter test test/services/

# Run specific test file
flutter test test/models/muse_device_test.dart
```

### **Run Tests with Coverage**
```bash
flutter test --coverage
```

### **Run Tests in Watch Mode**
```bash
flutter test --watch
```

## 📋 Test Categories

### **1. Model Tests (`test/models/`)**

#### **MuseDevice Tests**
- ✅ Constructor validation (required vs. optional parameters)
- ✅ Serialization/deserialization (`toMap`/`fromMap`)
- ✅ Edge case handling (null values, missing fields)
- ✅ String representation

#### **MuseData Tests**
- ✅ EEG data handling (4 channels)
- ✅ Timestamp management
- ✅ Optional fields (accelerometer, battery, artifacts)
- ✅ Type conversion handling
- ✅ Empty data scenarios

#### **MuseStatus Tests**
- ✅ Connection state enum validation
- ✅ Status object construction
- ✅ Serialization/deserialization
- ✅ Invalid state handling
- ✅ Missing field defaults

### **2. Service Tests (`test/services/`)**

#### **MusePlatformChannel Tests**
- ✅ Singleton pattern validation
- ✅ MethodChannel error handling (all 7 methods)
- ✅ EventChannel stream setup validation
- ✅ Platform exception handling
- ✅ Default return values on errors

## 🎯 Testing Strategy

### **Unit Testing Approach**
- **Isolation**: Each test focuses on a single unit of functionality
- **Mocking**: Platform channels are mocked to test error scenarios
- **Edge Cases**: Comprehensive testing of null handling and missing data
- **Serialization**: Full round-trip testing of data models

### **Test Naming Convention**
- **Descriptive names**: `test('should handle missing optional fields in fromMap')`
- **Behavior-focused**: Tests describe what the code should do, not how it does it
- **Grouped logically**: Related tests are grouped using `group()` blocks

### **Assertion Patterns**
- **Exact matching**: `expect(result, equals(expected))`
- **Type checking**: `expect(stream, isA<Stream<MuseDevice>>())`
- **Null handling**: `expect(value, isNull)` or `expect(value, isNotNull)`
- **Collection validation**: `expect(list, isEmpty)` or `expect(list, hasLength(4))`

## 🔧 Test Setup Requirements

### **Flutter Binding Initialization**
Platform channel tests require Flutter binding initialization:
```dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // ... test code
}
```

### **Dependencies**
All tests use the standard Flutter testing dependencies:
- `flutter_test` - Core testing framework
- `flutter/services.dart` - For platform channel mocking

## 📊 Test Results

### **Current Status: ✅ All Tests Passing**
- **Models**: 24/24 tests passing
- **Services**: 12/12 tests passing
- **Total**: 36/36 tests passing

### **Last Test Run**
```bash
$ flutter test
00:02 +36: All tests passed!
```

## 🚨 Common Issues & Solutions

### **Binding Not Initialized Error**
```
Binding has not yet been initialized.
The "instance" getter on the TestDefaultBinaryMessengerBinding binding mixin is only available once that binding is initialized.
```
**Solution**: Add `TestWidgetsFlutterBinding.ensureInitialized();` at the start of test files that use platform channels.

### **Platform Channel Mocking Issues**
If platform channel tests fail, ensure:
1. Flutter binding is initialized
2. Mock handlers are set up before calling methods
3. Tests clean up mock handlers after use

## 📝 Adding New Tests

### **For New Models**
1. Create test file in `test/models/`
2. Follow naming convention: `{model_name}_test.dart`
3. Test constructor, serialization, and edge cases
4. Add to this README under Test Coverage

### **For New Services**
1. Create test file in `test/services/`
2. Follow naming convention: `{service_name}_test.dart`
3. Test public methods and error handling
4. Mock platform channels appropriately
5. Add to this README under Test Coverage

### **Test Template**
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/path/to/your/class.dart';

void main() {
  group('YourClass', () {
    test('should do something specific', () {
      // Arrange
      // Act
      // Assert
    });
  });
}
```

## 🔄 Maintenance

This README is automatically updated whenever:
- New test files are added
- Test counts change
- Test categories are modified
- Test strategies are updated

**Last Updated**: After implementing comprehensive test suite for Phase 2, Step 4
**Next Update**: When moving to Phase 2, Step 5 (Native SDK Integration)
