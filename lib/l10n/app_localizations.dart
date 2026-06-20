import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_name': 'CoRoute',
      'welcome': 'Welcome',
      'get_started': 'Get Started',
      'continue_without_login': 'Continue without login',
      'sign_in': 'Sign In',
      'sign_up': 'Sign Up',
      'login': 'Login',
      'logout': 'Logout',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'close': 'Close',
      'next': 'Next',
      'back': 'Back',
      'submit': 'Submit',
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      'ok': 'OK',
      'welcome_title': 'Share rides easily with CoRoute',
      'welcome_subtitle':
          'Share your rides daily while commuting to save money and reduce pollution',
      'already_have_account': 'Already have an account? Sign In',
      'good_morning': 'Good Morning',
      'good_afternoon': 'Good Afternoon',
      'good_evening': 'Good Evening',
      'where_to_go': 'Where do you want to go?',
      'search_rides': 'Search Rides',
      'profile': 'Profile',
      'edit_profile': 'Edit Profile',
      'my_vehicles': 'My Vehicles',
      'language': 'Language',
      'select_language': 'Select Language',
      'notifications': 'Notifications',
      'settings': 'Settings',
      'about': 'About',
      'complete_profile': 'Complete Your Profile',
      'profile_incomplete':
          'Please complete your profile before adding vehicles',
      'post_ride': 'Post a Ride',
      'departure_location': 'Departure Location',
      'destination': 'Destination',
      'add_stop': 'Add stop',
      'when': 'When?',
      'date': 'Date',
      'time': 'Time',
      'seats_price': 'Seats & Price',
      'available_seats': 'Available Seats',
      'price_per_seat': 'Price per Seat',
      'recommended_price': 'Recommended Price (System Calculated)',
      'max_allowed_price': 'Maximum allowed',
      'distance': 'Distance',
      'vehicle': 'Vehicle',
      'change': 'Change',
      'additional_details': 'Additional Details',
      'estimated_earnings': 'Estimated earnings',
      'publish': 'Publish',
      'age_restriction_post':
          'You must be at least 18 years old to post a ride',
      'age_restriction_book':
          'You must be at least 18 years old to book a ride',
      'currently_age': 'You are currently {age} years old',
      'book_ride': 'Book Ride',
      'booking_request_sent': 'Booking request sent successfully!',
      'please_login': 'Please sign in to book a ride',
      'complete_profile_booking':
          'Please complete your profile before booking a ride',
      'no_vehicles': 'No Vehicles',
      'add_first_vehicle': 'Add your first vehicle to start sharing rides',
      'add_vehicle': 'Add Vehicle',
      'english': 'English',
      'hindi': 'Hindi',
      'french': 'French',
      'german': 'German',
      'spanish': 'Spanish',
    },
    'hi': {
      'app_name': 'CoRoute',
      'welcome': 'स्वागत है',
      'get_started': 'शुरू करें',
      'continue_without_login': 'लॉगिन के बिना जारी रखें',
      'sign_in': 'साइन इन करें',
      'sign_up': 'साइन अप करें',
      'login': 'लॉगिन',
      'logout': 'लॉगआउट',
      'save': 'सहेजें',
      'cancel': 'रद्द करें',
      'delete': 'हटाएं',
      'edit': 'संपादित करें',
      'close': 'बंद करें',
      'next': 'अगला',
      'back': 'वापस',
      'submit': 'जमा करें',
      'loading': 'लोड हो रहा है...',
      'error': 'त्रुटि',
      'success': 'सफल',
      'ok': 'ठीक है',
      'welcome_title': 'CoRoute के साथ आसानी से सवारी साझा करें',
      'welcome_subtitle':
          'पैसे बचाने और प्रदूषण कम करने के लिए दैनिक आवागमन के दौरान अपनी सवारी साझा करें',
      'already_have_account': 'पहले से खाता है? साइन इन करें',
      'good_morning': 'सुप्रभात',
      'good_afternoon': 'नमस्कार',
      'good_evening': 'शुभ संध्या',
      'where_to_go': 'आप कहाँ जाना चाहते हैं?',
      'search_rides': 'सवारी खोजें',
      'profile': 'प्रोफ़ाइल',
      'edit_profile': 'प्रोफ़ाइल संपादित करें',
      'my_vehicles': 'मेरे वाहन',
      'language': 'भाषा',
      'select_language': 'भाषा चुनें',
      'notifications': 'सूचनाएं',
      'settings': 'सेटिंग्स',
      'about': 'के बारे में',
      'complete_profile': 'अपनी प्रोफ़ाइल पूरी करें',
      'profile_incomplete':
          'वाहन जोड़ने से पहले कृपया अपनी प्रोफ़ाइल पूरी करें',
      'post_ride': 'सवारी पोस्ट करें',
      'departure_location': 'प्रस्थान स्थान',
      'destination': 'गंतव्य',
      'add_stop': 'स्टॉप जोड़ें',
      'when': 'कब?',
      'date': 'तारीख',
      'time': 'समय',
      'seats_price': 'सीटें और कीमत',
      'available_seats': 'उपलब्ध सीटें',
      'price_per_seat': 'प्रति सीट कीमत',
      'recommended_price': 'अनुशंसित कीमत (सिस्टम गणना)',
      'max_allowed_price': 'अधिकतम अनुमत',
      'distance': 'दूरी',
      'vehicle': 'वाहन',
      'change': 'बदलें',
      'additional_details': 'अतिरिक्त विवरण',
      'estimated_earnings': 'अनुमानित कमाई',
      'publish': 'प्रकाशित करें',
      'age_restriction_post':
          'सवारी पोस्ट करने के लिए आपकी आयु कम से कम 18 वर्ष होनी चाहिए',
      'age_restriction_book':
          'सवारी बुक करने के लिए आपकी आयु कम से कम 18 वर्ष होनी चाहिए',
      'currently_age': 'आप वर्तमान में {age} वर्ष के हैं',
      'book_ride': 'सवारी बुक करें',
      'booking_request_sent': 'बुकिंग अनुरोध सफलतापूर्वक भेजा गया!',
      'please_login': 'कृपया सवारी बुक करने के लिए साइन इन करें',
      'complete_profile_booking':
          'सवारी बुक करने से पहले कृपया अपनी प्रोफ़ाइल पूरी करें',
      'no_vehicles': 'कोई वाहन नहीं',
      'add_first_vehicle':
          'सवारी साझा करना शुरू करने के लिए अपना पहला वाहन जोड़ें',
      'add_vehicle': 'वाहन जोड़ें',
      'english': 'अंग्रेजी',
      'hindi': 'हिंदी',
      'french': 'फ्रेंच',
      'german': 'जर्मन',
      'spanish': 'स्पेनिश',
    },
    'fr': {
      'app_name': 'CoRoute',
      'welcome': 'Bienvenue',
      'get_started': 'Commencer',
      'continue_without_login': 'Continuer sans connexion',
      'sign_in': 'Se connecter',
      'sign_up': 'S\'inscrire',
      'login': 'Connexion',
      'logout': 'Déconnexion',
      'save': 'Enregistrer',
      'cancel': 'Annuler',
      'delete': 'Supprimer',
      'edit': 'Modifier',
      'close': 'Fermer',
      'next': 'Suivant',
      'back': 'Retour',
      'submit': 'Soumettre',
      'loading': 'Chargement...',
      'error': 'Erreur',
      'success': 'Succès',
      'ok': 'OK',
      'welcome_title': 'Partagez facilement des trajets avec CoRoute',
      'welcome_subtitle':
          'Partagez vos trajets quotidiens lors de vos déplacements pour économiser de l\'argent et réduire la pollution',
      'already_have_account': 'Vous avez déjà un compte? Se connecter',
      'good_morning': 'Bonjour',
      'good_afternoon': 'Bon après-midi',
      'good_evening': 'Bonsoir',
      'where_to_go': 'Où voulez-vous aller?',
      'search_rides': 'Rechercher des trajets',
      'profile': 'Profil',
      'edit_profile': 'Modifier le profil',
      'my_vehicles': 'Mes véhicules',
      'language': 'Langue',
      'select_language': 'Sélectionner la langue',
      'notifications': 'Notifications',
      'settings': 'Paramètres',
      'about': 'À propos',
      'complete_profile': 'Complétez votre profil',
      'profile_incomplete':
          'Veuillez compléter votre profil avant d\'ajouter des véhicules',
      'post_ride': 'Publier un trajet',
      'departure_location': 'Lieu de départ',
      'destination': 'Destination',
      'add_stop': 'Ajouter un arrêt',
      'when': 'Quand?',
      'date': 'Date',
      'time': 'Heure',
      'seats_price': 'Places et prix',
      'available_seats': 'Places disponibles',
      'price_per_seat': 'Prix par place',
      'recommended_price': 'Prix recommandé (calculé par le système)',
      'max_allowed_price': 'Prix maximum autorisé',
      'distance': 'Distance',
      'vehicle': 'Véhicule',
      'change': 'Changer',
      'additional_details': 'Détails supplémentaires',
      'estimated_earnings': 'Gains estimés',
      'publish': 'Publier',
      'age_restriction_post':
          'Vous devez avoir au moins 18 ans pour publier un trajet',
      'age_restriction_book':
          'Vous devez avoir au moins 18 ans pour réserver un trajet',
      'currently_age': 'Vous avez actuellement {age} ans',
      'book_ride': 'Réserver un trajet',
      'booking_request_sent': 'Demande de réservation envoyée avec succès!',
      'please_login': 'Veuillez vous connecter pour réserver un trajet',
      'complete_profile_booking':
          'Veuillez compléter votre profil avant de réserver un trajet',
      'no_vehicles': 'Aucun véhicule',
      'add_first_vehicle':
          'Ajoutez votre premier véhicule pour commencer à partager des trajets',
      'add_vehicle': 'Ajouter un véhicule',
      'english': 'Anglais',
      'hindi': 'Hindi',
      'french': 'Français',
      'german': 'Allemand',
      'spanish': 'Espagnol',
    },
    'de': {
      'app_name': 'CoRoute',
      'welcome': 'Willkommen',
      'get_started': 'Loslegen',
      'continue_without_login': 'Ohne Anmeldung fortfahren',
      'sign_in': 'Anmelden',
      'sign_up': 'Registrieren',
      'login': 'Anmeldung',
      'logout': 'Abmelden',
      'save': 'Speichern',
      'cancel': 'Abbrechen',
      'delete': 'Löschen',
      'edit': 'Bearbeiten',
      'close': 'Schließen',
      'next': 'Weiter',
      'back': 'Zurück',
      'submit': 'Einreichen',
      'loading': 'Laden...',
      'error': 'Fehler',
      'success': 'Erfolg',
      'ok': 'OK',
      'welcome_title': 'Teilen Sie Fahrten einfach mit CoRoute',
      'welcome_subtitle':
          'Teilen Sie Ihre täglichen Fahrten beim Pendeln, um Geld zu sparen und die Umweltverschmutzung zu reduzieren',
      'already_have_account': 'Haben Sie bereits ein Konto? Anmelden',
      'good_morning': 'Guten Morgen',
      'good_afternoon': 'Guten Tag',
      'good_evening': 'Guten Abend',
      'where_to_go': 'Wohin möchten Sie gehen?',
      'search_rides': 'Fahrten suchen',
      'profile': 'Profil',
      'edit_profile': 'Profil bearbeiten',
      'my_vehicles': 'Meine Fahrzeuge',
      'language': 'Sprache',
      'select_language': 'Sprache auswählen',
      'notifications': 'Benachrichtigungen',
      'settings': 'Einstellungen',
      'about': 'Über',
      'complete_profile': 'Vervollständigen Sie Ihr Profil',
      'profile_incomplete':
          'Bitte vervollständigen Sie Ihr Profil, bevor Sie Fahrzeuge hinzufügen',
      'post_ride': 'Fahrt veröffentlichen',
      'departure_location': 'Abfahrtsort',
      'destination': 'Ziel',
      'add_stop': 'Haltestelle hinzufügen',
      'when': 'Wann?',
      'date': 'Datum',
      'time': 'Uhrzeit',
      'seats_price': 'Sitze und Preis',
      'available_seats': 'Verfügbare Sitze',
      'price_per_seat': 'Preis pro Sitz',
      'recommended_price': 'Empfohlener Preis (vom System berechnet)',
      'max_allowed_price': 'Maximal erlaubter Preis',
      'distance': 'Entfernung',
      'vehicle': 'Fahrzeug',
      'change': 'Ändern',
      'additional_details': 'Zusätzliche Details',
      'estimated_earnings': 'Geschätzter Verdienst',
      'publish': 'Veröffentlichen',
      'age_restriction_post':
          'Sie müssen mindestens 18 Jahre alt sein, um eine Fahrt zu veröffentlichen',
      'age_restriction_book':
          'Sie müssen mindestens 18 Jahre alt sein, um eine Fahrt zu buchen',
      'currently_age': 'Sie sind derzeit {age} Jahre alt',
      'book_ride': 'Fahrt buchen',
      'booking_request_sent': 'Buchungsanfrage erfolgreich gesendet!',
      'please_login': 'Bitte melden Sie sich an, um eine Fahrt zu buchen',
      'complete_profile_booking':
          'Bitte vervollständigen Sie Ihr Profil, bevor Sie eine Fahrt buchen',
      'no_vehicles': 'Keine Fahrzeuge',
      'add_first_vehicle':
          'Fügen Sie Ihr erstes Fahrzeug hinzu, um mit dem Teilen von Fahrten zu beginnen',
      'add_vehicle': 'Fahrzeug hinzufügen',
      'english': 'Englisch',
      'hindi': 'Hindi',
      'french': 'Französisch',
      'german': 'Deutsch',
      'spanish': 'Spanisch',
    },
    'es': {
      'app_name': 'CoRoute',
      'welcome': 'Bienvenido',
      'get_started': 'Comenzar',
      'continue_without_login': 'Continuar sin iniciar sesión',
      'sign_in': 'Iniciar sesión',
      'sign_up': 'Registrarse',
      'login': 'Iniciar sesión',
      'logout': 'Cerrar sesión',
      'save': 'Guardar',
      'cancel': 'Cancelar',
      'delete': 'Eliminar',
      'edit': 'Editar',
      'close': 'Cerrar',
      'next': 'Siguiente',
      'back': 'Atrás',
      'submit': 'Enviar',
      'loading': 'Cargando...',
      'error': 'Error',
      'success': 'Éxito',
      'ok': 'OK',
      'welcome_title': 'Comparte viajes fácilmente con CoRoute',
      'welcome_subtitle':
          'Comparte tus viajes diarios mientras te desplazas para ahorrar dinero y reducir la contaminación',
      'already_have_account': '¿Ya tienes una cuenta? Iniciar sesión',
      'good_morning': 'Buenos días',
      'good_afternoon': 'Buenas tardes',
      'good_evening': 'Buenas noches',
      'where_to_go': '¿A dónde quieres ir?',
      'search_rides': 'Buscar viajes',
      'profile': 'Perfil',
      'edit_profile': 'Editar perfil',
      'my_vehicles': 'Mis vehículos',
      'language': 'Idioma',
      'select_language': 'Seleccionar idioma',
      'notifications': 'Notificaciones',
      'settings': 'Configuración',
      'about': 'Acerca de',
      'complete_profile': 'Completa tu perfil',
      'profile_incomplete':
          'Por favor completa tu perfil antes de agregar vehículos',
      'post_ride': 'Publicar un viaje',
      'departure_location': 'Lugar de salida',
      'destination': 'Destino',
      'add_stop': 'Agregar parada',
      'when': '¿Cuándo?',
      'date': 'Fecha',
      'time': 'Hora',
      'seats_price': 'Asientos y precio',
      'available_seats': 'Asientos disponibles',
      'price_per_seat': 'Precio por asiento',
      'recommended_price': 'Precio recomendado (calculado por el sistema)',
      'max_allowed_price': 'Precio máximo permitido',
      'distance': 'Distancia',
      'vehicle': 'Vehículo',
      'change': 'Cambiar',
      'additional_details': 'Detalles adicionales',
      'estimated_earnings': 'Ganancias estimadas',
      'publish': 'Publicar',
      'age_restriction_post':
          'Debes tener al menos 18 años para publicar un viaje',
      'age_restriction_book':
          'Debes tener al menos 18 años para reservar un viaje',
      'currently_age': 'Actualmente tienes {age} años',
      'book_ride': 'Reservar viaje',
      'booking_request_sent': '¡Solicitud de reserva enviada con éxito!',
      'please_login': 'Por favor inicia sesión para reservar un viaje',
      'complete_profile_booking':
          'Por favor completa tu perfil antes de reservar un viaje',
      'no_vehicles': 'Sin vehículos',
      'add_first_vehicle':
          'Agrega tu primer vehículo para comenzar a compartir viajes',
      'add_vehicle': 'Agregar vehículo',
      'english': 'Inglés',
      'hindi': 'Hindi',
      'french': 'Francés',
      'german': 'Alemán',
      'spanish': 'Español',
    },
  };

  String translate(String key, [Map<String, String>? params]) {
    final translations =
        _localizedValues[locale.languageCode] ?? _localizedValues['en']!;
    String value = translations[key] ?? key;

    // Replace parameters
    if (params != null) {
      params.forEach((paramKey, paramValue) {
        value = value.replaceAll('{$paramKey}', paramValue);
      });
    }

    return value;
  }

  // Getters for common translations
  String get appName => translate('app_name');
  String get welcome => translate('welcome');
  String get getStarted => translate('get_started');
  String get continueWithoutLogin => translate('continue_without_login');
  String get signIn => translate('sign_in');
  String get signUp => translate('sign_up');
  String get login => translate('login');
  String get logout => translate('logout');
  String get save => translate('save');
  String get cancel => translate('cancel');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get close => translate('close');
  String get next => translate('next');
  String get back => translate('back');
  String get submit => translate('submit');
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get ok => translate('ok');

  // Welcome Screen
  String get welcomeTitle => translate('welcome_title');
  String get welcomeSubtitle => translate('welcome_subtitle');
  String get alreadyHaveAccount => translate('already_have_account');

  // Home Screen
  String get goodMorning => translate('good_morning');
  String get goodAfternoon => translate('good_afternoon');
  String get goodEvening => translate('good_evening');
  String get whereToGo => translate('where_to_go');
  String get searchRides => translate('search_rides');

  // Profile
  String get profile => translate('profile');
  String get editProfile => translate('edit_profile');
  String get myVehicles => translate('my_vehicles');
  String get language => translate('language');
  String get selectLanguage => translate('select_language');
  String get notifications => translate('notifications');
  String get settings => translate('settings');
  String get about => translate('about');
  String get completeProfile => translate('complete_profile');
  String get profileIncomplete => translate('profile_incomplete');

  // Post Ride
  String get postRide => translate('post_ride');
  String get departureLocation => translate('departure_location');
  String get destination => translate('destination');
  String get addStop => translate('add_stop');
  String get when => translate('when');
  String get date => translate('date');
  String get time => translate('time');
  String get seatsPrice => translate('seats_price');
  String get availableSeats => translate('available_seats');
  String get pricePerSeat => translate('price_per_seat');
  String get recommendedPrice => translate('recommended_price');
  String get maxAllowedPrice => translate('max_allowed_price');
  String get distance => translate('distance');
  String get vehicle => translate('vehicle');
  String get change => translate('change');
  String get additionalDetails => translate('additional_details');
  String get estimatedEarnings => translate('estimated_earnings');
  String get publish => translate('publish');
  String ageRestrictionPost(int age) => translate('age_restriction_post');
  String ageRestrictionBook(int age) => translate('age_restriction_book');
  String currentlyAge(int age) =>
      translate('currently_age', {'age': age.toString()});

  // Booking
  String get bookRide => translate('book_ride');
  String get bookingRequestSent => translate('booking_request_sent');
  String get pleaseLogin => translate('please_login');
  String get completeProfileBooking => translate('complete_profile_booking');

  // Vehicles
  String get noVehicles => translate('no_vehicles');
  String get addFirstVehicle => translate('add_first_vehicle');
  String get addVehicle => translate('add_vehicle');

  // Languages
  String get english => translate('english');
  String get hindi => translate('hindi');
  String get french => translate('french');
  String get german => translate('german');
  String get spanish => translate('spanish');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'hi', 'fr', 'de', 'es'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
