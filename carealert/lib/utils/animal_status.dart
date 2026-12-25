/// Stored animal status values stay healthy/recovering/critical.
/// The clinic UI shows Stable for healthy animals.
String displayAnimalStatus(String status) {
  switch (status) {
    case 'recovering':
      return 'Recovering';
    case 'critical':
      return 'Critical';
    default:
      return 'Stable';
  }
}
