class Doctor {
  final String id;
  final String name;
  final String specialty;
  final List<DateTime> slots;

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.slots,
  });
}

class Hospital {
  final String id;
  final String name;
  final String description;
  final double rating;
  final List<String> services;
  final List<Doctor> doctors;
  final double distanceKm;
  final bool openNow;
  final double latitude;
  final double longitude;

  const Hospital({
    required this.id,
    required this.name,
    required this.description,
    required this.rating,
    required this.services,
    required this.doctors,
    required this.distanceKm,
    required this.openNow,
    required this.latitude,
    required this.longitude,
  });
}
