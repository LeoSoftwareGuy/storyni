import 'package:flutter/foundation.dart';

/// Credits GeoNames (CC BY 4.0) for the offline place list (#487) in the
/// app's licenses page. Call once at startup.
void registerPlaceListLicense() {
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(
        ['GeoNames'],
        'Place names and coordinates: GeoNames (https://www.geonames.org), '
        'licensed under the Creative Commons Attribution 4.0 License '
        '(https://creativecommons.org/licenses/by/4.0/). Reduced to cities '
        'with 15,000+ people and country names in English and Russian.',
      ),
    ),
  );
}
