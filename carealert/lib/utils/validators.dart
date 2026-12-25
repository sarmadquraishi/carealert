/// Form checks used by login, register, animals, and care logs.
class Validators {
  static const maxUsername = 40;
  static const maxPassword = 72;
  static const maxFullName = 80;
  static const maxAnimalName = 60;
  static const maxSpecies = 40;
  static const maxBreed = 40;
  static const maxEnclosure = 40;
  static const maxNotes = 500;
  static const maxDetails = 500;

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? maxLength(String? value, int max, String label) {
    if (value != null && value.trim().length > max) {
      return '$label must be $max characters or fewer';
    }
    return null;
  }

  static String? username(String? value) {
    final missing = requiredField(value, 'Username');
    if (missing != null) return missing;
    if (value!.trim().length < 3) {
      return 'Username must be at least 3 characters';
    }
    return maxLength(value, maxUsername, 'Username');
  }

  static String? password(String? value) {
    final missing = requiredField(value, 'Password');
    if (missing != null) return missing;
    return maxLength(value, maxPassword, 'Password');
  }

  static String? newPassword(String? value) {
    final missing = requiredField(value, 'Password');
    if (missing != null) return missing;
    if (value!.length < 8) {
      return 'Password must be at least 8 characters';
    }
    final tooLong = maxLength(value, maxPassword, 'Password');
    if (tooLong != null) return tooLong;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasNumber = RegExp(r'[0-9]').hasMatch(value);
    if (!hasLetter || !hasNumber) {
      return 'Password must include a letter and a number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final missing = Validators.newPassword(value);
    if (missing != null) return missing;
    if (value != password) return 'Passwords do not match';
    return null;
  }

  static String? fullName(String? value) {
    final missing = requiredField(value, 'Full name');
    if (missing != null) return missing;
    return maxLength(value, maxFullName, 'Full name');
  }

  static String? animalName(String? value) {
    final missing = requiredField(value, 'Animal name');
    if (missing != null) return missing;
    return maxLength(value, maxAnimalName, 'Animal name');
  }

  static String? species(String? value) {
    final missing = requiredField(value, 'Species');
    if (missing != null) return missing;
    return maxLength(value, maxSpecies, 'Species');
  }

  static String? breed(String? value) => maxLength(value, maxBreed, 'Breed');

  static String? enclosure(String? value) {
    final missing = requiredField(value, 'Enclosure');
    if (missing != null) return missing;
    return maxLength(value, maxEnclosure, 'Enclosure');
  }

  static String? notes(String? value) => maxLength(value, maxNotes, 'Notes');

  static String? careDetails(String? value) {
    final missing = requiredField(value, 'Details');
    if (missing != null) return missing;
    return maxLength(value, maxDetails, 'Details');
  }

  static String? temperature(String? value, {required bool required}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'Temperature is required' : null;
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid temperature';
    if (parsed < 30 || parsed > 45) {
      return 'Temperature must be between 30 and 45 C';
    }
    return null;
  }
}
