class ApiConstants {
  // Auth Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String registerUser = '/auth/register/user';
  static const String registerSpecialist = '/auth/register/specialist';
  static const String registerSalon = '/auth/register/salon';
  static const String activateSpecialist = '/auth/activate-specialist';
  static const String activateSalon = '/auth/activate-salon';
  static const String selectRole = '/auth/select-role';

  // Salons Endpoints
  static const String salons = '/salons';
  static const String closestSalons = '/salons/closest';
  static const String salonDashboard = '/salons/dashboard';
  static const String salonStaff = '/salons/staff';
  static const String salonBranches = '/salons/branches';

  // Specialists Endpoints
  static const String specialists = '/specialists';
  static const String featuredSpecialists = '/specialists/featured';
  static const String closestSpecialists = '/specialists/closest';

  // Bookings Endpoints
  static const String bookings = '/bookings';
  static const String specialistBookings = '/bookings/specialist';
  static const String salonBookings = '/salons/bookings';

  // Favorites Endpoints
  static const String favoriteIds = '/favorites/ids';
  static const String favoriteSalons = '/favorites/salons';
  static const String favoriteSpecialists = '/favorites/specialists';

  // Categories & Services Endpoints
  static const String serviceCategories = '/service-categories';

  // Onboarding & Support Endpoints
  static const String onboarding = '/onboarding';
  static const String letters = '/letters';
  static const String myLetters = '/users/my-letters';

  // Helper Methods for Dynamic Endpoints
  static String salonDetails(String salonId) => '/salons/$salonId';
  static String specialistDetails(String specialistId) => '/specialists/$specialistId';
  static String bookingDetails(String bookingId) => '/bookings/$bookingId';
  static String staffStatus(String staffId) => '/salons/staff/$staffId/status';
  static String staffDetails(String staffId) => '/salons/staff/$staffId';
  static String activateStaff(String staffId) => '/salons/staff/$staffId/activate';
  static String toggleFavoriteSalon(String salonId) => '/favorites/salons/$salonId/toggle';
  static String toggleFavoriteSpecialist(String specialistId) => '/favorites/specialists/$specialistId/toggle';
}
