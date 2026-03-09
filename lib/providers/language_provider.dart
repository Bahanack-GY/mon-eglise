import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

/// Language Provider
/// Manages app language (French/English) with French as default
class LanguageProvider with ChangeNotifier {
  String _currentLanguage = 'fr'; // French as default

  String get currentLanguage => _currentLanguage;

  /// Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      // Profile Page
      'profile': 'Profile',
      'settings': 'Settings',
      'account': 'Account',
      'support': 'Support',
      'language': 'Language',
      'theme': 'Theme',
      'my_church': 'My Church',
      'notifications': 'Notifications',
      'manage_notifications': 'Manage notifications',
      'privacy_security': 'Privacy & Security',
      'manage_privacy': 'Manage privacy settings',
      'help_support': 'Help & Support',
      'get_help': 'Get help',
      'about': 'About',
      'logout': 'Logout',
      'verified_member': 'Verified Member',
      'coming_soon': 'Coming soon',
      'user_details': 'Edit My Information',
      'profile_settings': 'Profile Settings',
      'change_password': 'Change Password',

      // Notifications Page
      'mark_all_read': 'Mark All Read',
      'no_notifications': 'No Notifications',
      'notifications_empty_message': 'You\'re all caught up!',
      'all_marked_read': 'All notifications marked as read',
      'failed_to_load_notifications': 'Failed to load notifications',
      'error_loading_notifications': 'Error loading notifications',
      'failed_to_mark_read': 'Failed to mark as read',
      'failed_to_mark_all_read': 'Failed to mark all as read',
      'notification_details': 'Notification Details',
      'sent_at': 'Sent at',
      // Time-related strings
      'just_now': 'Just now',
      'ago': 'ago',
      'day': 'day',
      'days': 'days',
      'hour': 'hour',
      'hours': 'hours',
      'minute': 'minute',
      'minutes': 'minutes',

      // User Details Page
      'full_name': 'Full Name',
      'email': 'Email',
      'phone': 'Phone',
      'address': 'Address',
      'date_of_birth': 'Date of Birth',
      'member_since': 'Member Since',
      'edit_profile': 'Edit Profile',

      // Profile Settings Page
      'content_preferences': 'Content Preferences',
      'my_documents': 'My Documents',
      'upload_document': 'Upload Document',
      'document_title': 'Document Title',
      'document_type': 'Document Type',
      'select_file_instruction': 'Select a file or take a photo',
      'file_selected': 'File selected',
      'upload_success': 'Document uploaded successfully',

      // Document Types
      'baptism_certificate': 'Baptism Certificate',
      'marriage_certificate': 'Marriage Certificate',
      'dedication_certificate': 'Dedication Certificate',
      'membership_certificate': 'Membership Certificate',
      'confirmation_certificate': 'Confirmation Certificate',
      'ordination_certificate': 'Ordination Certificate',
      'birth_certificate': 'Birth Certificate',
      'death_certificate': 'Death Certificate',
      'other': 'Other',

      'app_preferences': 'App Preferences',
      'email_notifications': 'Email Notifications',
      'receive_email_updates': 'Receive updates via email',
      'push_notifications': 'Push Notifications',
      'receive_push_alerts': 'Receive alerts on your device',
      'contribution_reminders': 'Contribution Reminders',
      'remind_contributions': 'Remind me to contribute',
      'quest_updates': 'Quest Updates',
      'notify_quest_milestones': 'Notify about quest milestones',
      'announcement_alerts': 'Announcement Alerts',
      'notify_new_announcements': 'Alert me of new announcements',
      'save_settings': 'Save Settings',
      'settings_saved': 'Settings saved successfully',

      // Change Password Page
      'current_password': 'Current Password',
      'new_password': 'New Password',
      'confirm_password': 'Confirm Password',
      'update_password': 'Update Password',
      'password_requirements': 'Password must be at least 6 characters long',
      'field_required': 'This field is required',
      'password_too_short': 'Password is too short',
      'passwords_dont_match': 'Passwords don\'t match',
      'password_updated': 'Password updated successfully',
      'password_update_failed': 'Password update failed',
      'updating': 'Updating...',

      // Login Page
      'welcome_back': 'Welcome Back!',
      'login_subtitle': 'Sign in to continue your journey',
      'email_hint': 'Enter your email',
      'password_hint': 'Enter your password',
      'email_required': 'Email is required',
      'email_invalid': 'Please enter a valid email',
      'password_required': 'Password is required',
      'remember_me': 'Remember me',
      'forgot_password': 'Forgot Password?',
      'login': 'Login',
      'or': 'OR',
      'no_account': 'Don\'t have an account?',
      'register': 'Register',

      // Register Page
      'create_account': 'Create Account',
      'register_subtitle': 'Fill in your details to get started',
      'name_hint': 'Enter your full name',
      'phone_hint': 'Enter your phone number',
      'confirm_password_hint': 'Re-enter your password',
      'name_required': 'Name is required',
      'phone_required': 'Phone number is required',
      'accept_terms': 'I accept the Terms & Conditions',
      'must_accept_terms': 'You must accept the Terms & Conditions',
      'already_have_account': 'Already have an account?',

      // Church Search Page
      'find_your_church': 'Find Your Church',
      'search_subtitle': 'Search and follow a church near you',
      'search_churches': 'Search for churches...',
      'no_results_found': 'No Results Found',
      'no_results_found_message':
          'No churches match your search. Try different keywords.',
      'locating': 'Finding your location...',
      'nearby_churches': 'Nearby Churches',
      'found': 'found',
      'members': 'members',
      'follow': 'Follow',
      'skip_for_now': 'Skip for now',
      'all': 'All',
      'churches': 'Churches',
      'prayer_groups': 'Prayer Groups',

      // Church Selection Page
      'select_church': 'Select Your Church',
      'select_church_subtitle':
          'Choose a church to join and see their announcements and quests',
      'search_church': 'Search by name or location...',
      'join_church': 'Join Church',
      'church_joined_success': 'Successfully joined church!',
      'no_churches_available': 'No churches available',
      'no_churches_found': 'No churches found',
      'no_church_subscribed': 'Tap to find and follow a church',
      'clear_search': 'Clear Search',
      'unknown_church': 'Unknown Church',
      'unknown_location': 'Unknown Location',
      'email_exists': 'Email address already exists',
      'retry': 'Retry',

      // Language Dialog
      'select_language': 'Select Language',

      // Theme Dialog
      'select_theme': 'Select Theme',
      'light_theme': 'Light',
      'dark_theme': 'Dark',
      'system_theme': 'System',

      // Logout Dialog
      'logout_confirmation': 'Are you sure you want to logout?',
      'cancel': 'Cancel',
      'logged_out': 'Logged out successfully',

      // Home Header
      'hello': 'Hello',

      // Home Page
      'announcements': 'Announcements',
      'quests': 'Quests',

      // Bottom Navigation
      'home': 'Home',
      'my_contributions': 'My Contributions',
      'activities': 'Activities',

      // Contributions Page
      'total_given': 'Total Given',
      'contributions': 'Contributions',
      'completed': 'Completed',
      'pending': 'Pending',
      'prayer': 'Prayer',
      'verse': 'Verse',
      'online_prayer': 'Online Prayer',
      'no_activities': 'No activities found',
      'upcoming': 'Upcoming',
      'reminder': 'Reminder',
      'reminder_time': 'Reminder Time',
      'date': 'Date',
      'meeting_link': 'Meeting Link',
      'created_by': 'Created by',
      'created_at': 'Created at',
      'no_contributions_yet': 'No contributions yet',
      'start_making_difference': 'Start making a difference today',

      // Common Actions & Messages
      'contribute': 'Contribute',
      'continue': 'Continue',
      'share': 'Share',
      'save': 'Save',
      'contributors': 'Contributors',
      'days_left': 'Days Left',
      'share_feature_coming_soon': 'Share feature coming soon',
      'announcement_saved': 'Announcement saved!',
      'subscribed_to': 'Subscribed to',
      'search_by_name_or_location': 'Search by name or location...',
      'copied_to_clipboard': 'Copied to clipboard',
      'download_receipt': 'Download Receipt',
      'contact_support': 'Contact Support',
      'downloading_receipt': 'Downloading receipt...',
      'opening_support_chat': 'Opening support chat...',
      'contribution_details': 'Contribution Details',
      'search_churches_title': 'Search Churches',
      'search_and_follow_another_church':
          'Search & Follow Another Church / Prayer Group',
      'leave_this_church': 'Leave This Church',
      'join_another_church': 'Join Another Church',
      'leave_church_confirmation':
          'Are you sure you want to leave this church?',
      'leave': 'Leave',
      'church_left': 'You have left the church',
      'my_churches': 'My Churches',
      'my_prayer_groups': 'My Prayer Groups',
      'switch_church': 'Switch Church',
      'followed_churches': 'Followed Churches',
      'following': 'Following',
      'help': 'Help',
      'share_app': 'Share App',
      'help_support_message': 'Need help? Contact our support team.',
      'share_message': 'Check out MyChurch App - Manage your church community!',
      'more_options': 'More Options',

      // Image Picker
      'select_image_source': 'Update Profile Picture',
      'select_image_instruction':
          'Choose how you\'d like to update your profile picture',
      'camera': 'Take Photo',
      'camera_description': 'Use camera to take a new photo',
      'gallery': 'Choose from Gallery',
      'gallery_description': 'Select a photo from your gallery',

      // Church Details
      'location': 'Location',
      'church_admin': 'Church Administrator',
      'status': 'Status',
      'verified': 'Verified',
      'schedules': 'Schedules',
      'unfollow': 'Unfollow',
      'unfollowing': 'Unfollowing...',
      'loading_churches': 'Loading churches...',
      'switch_churches': 'Switch Churches',
      'search_and_follow': 'Search & Follow Another Church / Prayer Group',
      'confirm_unfollow': 'Confirm Unfollow',
      'unfollow_confirmation_message':
          'Are you sure you want to unfollow this church? You will no longer receive updates and this church will be removed from your list.',
      'successfully_unfollowed': 'Successfully unfollowed church',
      'unfollow_failed': 'Failed to unfollow church',
      'unfollow_error': 'Failed to unfollow. Please try again.',
      'no_churches_subscribed': 'No Churches Subscribed',
      'no_churches_subscribed_message':
          'You haven\'t subscribed to any churches yet. Search and follow churches to get started.',
      'no_prayer_groups_subscribed': 'No Prayer Groups Subscribed',
      'no_prayer_groups_subscribed_message':
          'You haven\'t subscribed to any prayer groups yet.',
      'view_church': 'View Church',
      'event_details': 'Event Details',
      'contribute_now': 'Contribute Now',
      'amount': 'Amount',
      'enter_amount': 'Enter amount to contribute',
      'all_churches': 'All Churches',
      'switched_to': 'Switched to',
      'active': 'Active',

      // Quest Details
      'raised': 'Raised',
      'goal': 'Goal',
      'remaining': 'Remaining',
      'timeline': 'Timeline',
      'started': 'Started',
      'ends': 'Ends',
      'no_quests_available': 'No quests available',
      'quest': 'Quest',
      'contribution_received': 'Contribution received!',
      'please_enter_amount': 'Please enter an amount',
      'invalid_amount': 'Please enter a valid amount',
      'payment_provider': 'Payment Provider',
      'phone_number': 'Phone Number',
      'please_enter_phone': 'Please enter your phone number',
      'message': 'Message',
      'optional': 'Optional',
      'donation_message_hint': 'God bless this project!',
      'donate_anonymously': 'Donate Anonymously',
      'anonymous_hint': 'Your name will not be shown',

      // Contribution Details Page
      'thank_you': 'Thank You!',
      'contribution_makes_difference': 'Your contribution makes a difference',
      'payment_pending': 'Payment Pending',
      'complete_payment_message':
          'Please complete your payment to finalize this contribution',
      'contribution_amount': 'Contribution Amount',
      'amount_to_church': 'Amount to Church',
      'platform_fee': 'Platform Fee',
      'beneficiary': 'BENEFICIARY',
      'transaction_details': 'TRANSACTION DETAILS',
      'date_time': 'Date & Time',
      'transaction_id': 'Transaction ID',
      'contribution_id': 'Contribution ID',
      'payment_method': 'Payment Method',
      'failed': 'Failed',

      // Error Messages
      'error_occurred': 'An error occurred',
      'error_try_again': 'There is an error. Please try again.',
      'error_loading_data': 'Failed to load data. Please try again.',
      'error_saving_data': 'Failed to save. Please try again.',
      'error_network':
          'Network error. Please check your connection and try again.',
      'error_unknown': 'Something went wrong. Please try again.',
      'invalid_credentials':
          'Invalid email or password. Please check your credentials and try again.',
      'invalid_credentials_login': 'Invalid email or password',
      'session_expired': 'Your session has expired. Please login again.',
      'not_found': 'The requested resource was not found.',
      'access_denied': 'You do not have permission to perform this action.',
      'server_error': 'Server error. Please try again later.',
      'location_permission_denied':
          'Location permission is required to find nearby churches. Please enable it in settings.',
      'location_error':
          'Unable to get your location. Please check your GPS settings.',
      'retrying': 'Retrying',
      'retry_attempt': 'Retry attempt',
      'of': 'of',
      'please_wait': 'Please wait...',
    },
    'fr': {
      // Profile Page
      'profile': 'Profil',
      'settings': 'Paramètres',
      'account': 'Compte',
      'support': 'Assistance',
      'language': 'Langue',
      'theme': 'Thème',
      'my_church': 'Mon Église',
      'notifications': 'Notifications',
      'manage_notifications': 'Gérer les notifications',
      'privacy_security': 'Confidentialité et Sécurité',
      'manage_privacy': 'Gérer les paramètres de confidentialité',
      'help_support': 'Aide et Assistance',
      'get_help': 'Obtenir de l\'aide',
      'about': 'À Propos',
      'logout': 'Déconnexion',
      'verified_member': 'Membre Vérifié',
      'coming_soon': 'Bientôt disponible',
      'user_details': 'Modifier mes informations',
      'profile_settings': 'Paramètres du profil',
      'change_password': 'Changer le mot de passe',

      // Notifications Page
      'mark_all_read': 'Tout Marquer Comme Lu',
      'no_notifications': 'Aucune Notification',
      'notifications_empty_message': 'Vous êtes à jour!',
      'all_marked_read': 'Toutes les notifications marquées comme lues',
      'failed_to_load_notifications': 'Échec du chargement des notifications',
      'error_loading_notifications':
          'Erreur lors du chargement des notifications',
      'failed_to_mark_read': 'Échec du marquage comme lu',
      'failed_to_mark_all_read':
          'Échec du marquage de toutes les notifications comme lues',
      'notification_details': 'Détails de la Notification',
      'sent_at': 'Envoyé le',
      // Time-related strings
      'just_now': 'À l\'instant',
      'ago': 'il y a',
      'day': 'jour',
      'days': 'jours',
      'hour': 'heure',
      'hours': 'heures',
      'minute': 'minute',
      'minutes': 'minutes',

      // User Details Page
      'full_name': 'Nom Complet',
      'email': 'Email',
      'phone': 'Téléphone',
      'address': 'Adresse',
      'date_of_birth': 'Date de Naissance',
      'member_since': 'Membre Depuis',
      'edit_profile': 'Modifier le Profil',

      // Profile Settings Page
      'content_preferences': 'Préférences de Contenu',
      'my_documents': 'Mes Documents',
      'upload_document': 'Téléverser un Document',
      'document_title': 'Titre du Document',
      'document_type': 'Type de Document',
      'select_file_instruction': 'Sélectionnez un fichier ou prenez une photo',
      'file_selected': 'Fichier sélectionné',
      'upload_success': 'Document téléversé avec succès',

      // Types de Documents
      'baptism_certificate': 'Certificat de Baptême',
      'marriage_certificate': 'Certificat de Mariage',
      'dedication_certificate': 'Certificat de Dédicace',
      'membership_certificate': 'Certificat de Membre',
      'confirmation_certificate': 'Certificat de Confirmation',
      'ordination_certificate': 'Certificat d\'Ordination',
      'birth_certificate': 'Certificat de Naissance',
      'death_certificate': 'Certificat de Décès',
      'other': 'Autre',

      'app_preferences': 'Préférences de l\'Application',
      'email_notifications': 'Notifications par Email',
      'receive_email_updates': 'Recevoir les mises à jour par email',
      'push_notifications': 'Notifications Push',
      'receive_push_alerts': 'Recevoir des alertes sur votre appareil',
      'contribution_reminders': 'Rappels de Contribution',
      'remind_contributions': 'Me rappeler de contribuer',
      'quest_updates': 'Mises à jour des Quêtes',
      'notify_quest_milestones': 'Notifier des jalons des quêtes',
      'announcement_alerts': 'Alertes d\'Annonces',
      'notify_new_announcements': 'M\'alerter des nouvelles annonces',
      'save_settings': 'Enregistrer les Paramètres',
      'settings_saved': 'Paramètres enregistrés avec succès',

      // Change Password Page
      'current_password': 'Mot de Passe Actuel',
      'new_password': 'Nouveau Mot de Passe',
      'confirm_password': 'Confirmer le Mot de Passe',
      'update_password': 'Mettre à jour le Mot de Passe',
      'password_requirements':
          'Le mot de passe doit contenir au moins 6 caractères',
      'field_required': 'Ce champ est obligatoire',
      'password_too_short': 'Le mot de passe est trop court',
      'passwords_dont_match': 'Les mots de passe ne correspondent pas',
      'password_updated': 'Mot de passe mis à jour avec succès',
      'password_update_failed': 'Échec de la mise à jour du mot de passe',
      'updating': 'Mise à jour...',

      // Login Page
      'welcome_back': 'Bon Retour!',
      'login_subtitle': 'Connectez-vous pour continuer votre voyage',
      'email_hint': 'Entrez votre email',
      'password_hint': 'Entrez votre mot de passe',
      'email_required': 'L\'email est obligatoire',
      'email_invalid': 'Veuillez entrer un email valide',
      'password_required': 'Le mot de passe est obligatoire',
      'remember_me': 'Se souvenir de moi',
      'forgot_password': 'Mot de passe oublié?',
      'login': 'Connexion',
      'or': 'OU',
      'no_account': 'Vous n\'avez pas de compte?',
      'register': 'S\'inscrire',

      // Register Page
      'create_account': 'Créer un Compte',
      'register_subtitle': 'Remplissez vos détails pour commencer',
      'name_hint': 'Entrez votre nom complet',
      'phone_hint': 'Entrez votre numéro de téléphone',
      'confirm_password_hint': 'Ressaisissez votre mot de passe',
      'name_required': 'Le nom est obligatoire',
      'phone_required': 'Le numéro de téléphone est obligatoire',
      'accept_terms': 'J\'accepte les Termes & Conditions',
      'must_accept_terms': 'Vous devez accepter les Termes & Conditions',
      'already_have_account': 'Vous avez déjà un compte?',

      // Church Search Page
      'find_your_church': 'Trouvez Votre Église',
      'search_subtitle': 'Recherchez et suivez une église près de chez vous',
      'search_churches': 'Rechercher des églises...',
      'no_results_found': 'Aucun Résultat',
      'no_results_found_message':
          'Aucune église ne correspond à votre recherche. Essayez d\'autres mots-clés.',
      'locating': 'Localisation en cours...',
      'nearby_churches': 'Églises à Proximité',
      'found': 'trouvé(es)',
      'members': 'membres',
      'follow': 'Suivre',
      'skip_for_now': 'Passer pour l\'instant',
      'all': 'Tout',
      'churches': 'Églises',
      'prayer_groups': 'Groupes de prière',

      // Church Selection Page
      'select_church': 'Sélectionnez Votre Église',
      'select_church_subtitle':
          'Choisissez une église à rejoindre et découvrez leurs annonces et quêtes',
      'search_church': 'Rechercher par nom ou lieu...',
      'join_church': 'Rejoindre l\'Église',
      'church_joined_success': 'Vous avez rejoint l\'église avec succès!',
      'no_churches_available': 'Aucune église disponible',
      'no_churches_found': 'Aucune église trouvée',
      'no_church_subscribed': 'Appuyez pour trouver et suivre une église',
      'clear_search': 'Effacer la Recherche',
      'unknown_church': 'Église Inconnue',
      'unknown_location': 'Lieu Inconnu',
      'email_exists': 'Cette adresse email est déjà utilisée',
      'retry': 'Réessayer',

      // Language Dialog
      'select_language': 'Sélectionner la Langue',

      // Theme Dialog
      'select_theme': 'Sélectionner le Thème',
      'light_theme': 'Clair',
      'dark_theme': 'Sombre',
      'system_theme': 'Système',

      // Logout Dialog
      'logout_confirmation': 'Êtes-vous sûr de vouloir vous déconnecter?',
      'cancel': 'Annuler',
      'logged_out': 'Déconnexion réussie',

      // Home Header
      'hello': 'Bonjour',

      // Home Page
      'announcements': 'Annonces',
      'quests': 'Quêtes',

      // Bottom Navigation
      'home': 'Accueil',
      'my_contributions': 'Mes Contributions',
      'activities': 'Activités',

      // Contributions Page
      'total_given': 'Total Donné',
      'contributions': 'Contributions',
      'completed': 'Complété',
      'pending': 'En Attente',
      'prayer': 'Prière',
      'verse': 'Verset',
      'online_prayer': 'Prière en Ligne',
      'no_activities': 'Aucune activité trouvée',
      'upcoming': 'À venir',
      'reminder': 'Rappel',
      'reminder_time': 'Heure du Rappel',
      'date': 'Date',
      'meeting_link': 'Lien de Réunion',
      'created_by': 'Créé par',
      'created_at': 'Créé le',
      'no_contributions_yet': 'Aucune contribution pour le moment',
      'start_making_difference': 'Commencez à faire la différence aujourd\'hui',

      // Common Actions & Messages
      'contribute': 'Contribuer',
      'continue': 'Continuer',
      'share': 'Partager',
      'save': 'Enregistrer',
      'contributors': 'Contributeurs',
      'days_left': 'Jours Restants',
      'share_feature_coming_soon':
          'Fonctionnalité de partage bientôt disponible',
      'announcement_saved': 'Annonce enregistrée!',
      'subscribed_to': 'Abonné à',
      'search_by_name_or_location': 'Rechercher par nom ou emplacement...',
      'copied_to_clipboard': 'Copié dans le presse-papiers',
      'download_receipt': 'Télécharger le Reçu',
      'contact_support': 'Contacter l\'Assistance',
      'downloading_receipt': 'Téléchargement du reçu...',
      'opening_support_chat': 'Ouverture du chat d\'assistance...',
      'contribution_details': 'Détails de la Contribution',
      'search_churches_title': 'Rechercher des Églises',
      'search_and_follow_another_church':
          'Rechercher et Suivre Une Autre Église / Groupe de Prière',
      'leave_this_church': 'Quitter Cette Église',
      'join_another_church': 'Rejoindre Une Autre Église',
      'leave_church_confirmation':
          'Êtes-vous sûr de vouloir quitter cette église?',
      'leave': 'Quitter',
      'church_left': 'Vous avez quitté l\'église',
      'my_churches': 'Mes Églises',
      'my_prayer_groups': 'Mes groupes de prières',
      'switch_church': 'Changer d\'Église',
      'followed_churches': 'Églises Suivies',
      'following': 'Abonné',
      'help': 'Aide',
      'share_app': 'Partager l\'Application',
      'help_support_message':
          'Besoin d\'aide? Contactez notre équipe d\'assistance.',
      'share_message':
          'Découvrez MyChurch App - Gérez votre communauté d\'église!',
      'more_options': 'Plus d\'Options',

      // Sélecteur d\'Images
      'select_image_source': 'Mettre à Jour la Photo de Profil',
      'select_image_instruction':
          'Choisissez comment vous souhaitez mettre à jour votre photo de profil',
      'camera': 'Prendre une Photo',
      'camera_description':
          'Utilisez l\'appareil photo pour prendre une nouvelle photo',
      'gallery': 'Choisir dans la Galerie',
      'gallery_description': 'Sélectionnez une photo dans votre galerie',

      // Church Details
      'location': 'Emplacement',
      'church_admin': 'Administrateur de l\'Église',
      'status': 'Statut',
      'verified': 'Vérifié',
      'schedules': 'Horaires',
      'unfollow': 'Ne Plus Suivre',
      'unfollowing': 'Désabonnement en cours...',
      'loading_churches': 'Chargement des églises...',
      'switch_churches': 'Changer d\'Églises',
      'search_and_follow':
          'Rechercher et Suivre Une Autre Église / Groupe de Prière',
      'confirm_unfollow': 'Confirmer le Désabonnement',
      'unfollow_confirmation_message':
          'Êtes-vous sûr de vouloir ne plus suivre cette église? Vous ne recevrez plus de mises à jour et cette église sera retirée de votre liste.',
      'successfully_unfollowed': 'Désabonnement réussi',
      'unfollow_failed': 'Échec du désabonnement',
      'unfollow_error': 'Échec du désabonnement. Veuillez réessayer.',
      'no_churches_subscribed': 'Aucune Église Abonnée',
      'no_churches_subscribed_message':
          'Vous ne vous êtes abonné à aucune église pour le moment. Recherchez et suivez des églises pour commencer.',
      'no_prayer_groups_subscribed': 'Aucun Groupe de Prière Abonné',
      'no_prayer_groups_subscribed_message':
          'Vous ne vous êtes abonné à aucun groupe de prière pour le moment.',
      'view_church': 'Voir l\'Église',
      'event_details': 'Détails de l\'Événement',
      'contribute_now': 'Contribuer Maintenant',
      'amount': 'Montant',
      'enter_amount': 'Entrez le montant à contribuer',
      'all_churches': 'Toutes les Églises',
      'switched_to': 'Basculé vers',
      'active': 'Actif',

      // Quest Details
      'raised': 'Collecté',
      'goal': 'Objectif',
      'remaining': 'Restant',
      'timeline': 'Calendrier',
      'started': 'Démarré',
      'ends': 'Se termine',
      'no_quests_available': 'Aucune quête disponible',
      'quest': 'Quête',
      'contribution_received': 'Contribution reçue!',
      'please_enter_amount': 'Veuillez entrer un montant',
      'invalid_amount': 'Veuillez entrer un montant valide',
      'payment_provider': 'Fournisseur de Paiement',
      'phone_number': 'Numéro de Téléphone',
      'please_enter_phone': 'Veuillez entrer votre numéro de téléphone',
      'message': 'Message',
      'optional': 'Optionnel',
      'donation_message_hint': 'Que Dieu bénisse ce projet!',
      'donate_anonymously': 'Donner Anonymement',
      'anonymous_hint': 'Votre nom ne sera pas affiché',

      // Contribution Details Page
      'thank_you': 'Merci!',
      'contribution_makes_difference': 'Votre contribution fait la différence',
      'payment_pending': 'Paiement en Attente',
      'complete_payment_message':
          'Veuillez compléter votre paiement pour finaliser cette contribution',
      'contribution_amount': 'Montant de la Contribution',
      'amount_to_church': 'Montant à l\'Église',
      'platform_fee': 'Frais de Plateforme',
      'beneficiary': 'BÉNÉFICIAIRE',
      'transaction_details': 'DÉTAILS DE LA TRANSACTION',
      'date_time': 'Date et Heure',
      'transaction_id': 'ID de Transaction',
      'contribution_id': 'ID de Contribution',
      'payment_method': 'Méthode de Paiement',
      'failed': 'Échoué',

      // Messages d'Erreur
      'error_occurred': 'Une erreur s\'est produite',
      'error_try_again': 'Il y a une erreur. Veuillez réessayer.',
      'error_loading_data':
          'Échec du chargement des données. Veuillez réessayer.',
      'error_saving_data': 'Échec de l\'enregistrement. Veuillez réessayer.',
      'error_network':
          'Erreur réseau. Veuillez vérifier votre connexion et réessayer.',
      'error_unknown': 'Une erreur s\'est produite. Veuillez réessayer.',
      'invalid_credentials':
          'Email ou mot de passe incorrect. Veuillez vérifier vos identifiants et réessayer.',
      'invalid_credentials_login': 'Mot de passe ou email incorrect',
      'session_expired': 'Votre session a expiré. Veuillez vous reconnecter.',
      'not_found': 'La ressource demandée n\'a pas été trouvée.',
      'access_denied':
          'Vous n\'avez pas la permission d\'effectuer cette action.',
      'server_error': 'Erreur du serveur. Veuillez réessayer plus tard.',
      'location_permission_denied':
          'L\'autorisation de localisation est requise pour trouver les églises à proximité. Veuillez l\'activer dans les paramètres.',
      'location_error':
          'Impossible d\'obtenir votre localisation. Veuillez vérifier vos paramètres GPS.',
      'retrying': 'Nouvelle tentative',
      'retry_attempt': 'Tentative',
      'of': 'sur',
      'please_wait': 'Veuillez patienter...',
    },
  };

  LanguageProvider() {
    _loadLanguage();
  }

  /// Load saved language from SharedPreferences
  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentLanguage = prefs.getString('language') ?? 'fr';
      notifyListeners();
    } catch (e) {
      // If SharedPreferences fails, keep default language (French)
      _currentLanguage = 'fr';
    }
  }

  /// Set new language and sync to backend
  Future<void> setLanguage(String languageCode) async {
    if (languageCode != _currentLanguage) {
      _currentLanguage = languageCode;
      notifyListeners();

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language', languageCode);

        // Sync language preference to backend for localized push notifications
        await _syncLanguageToBackend(languageCode);
      } catch (e) {
        // Handle error silently
      }
    }
  }

  /// Sync language preference to backend
  Future<void> _syncLanguageToBackend(String languageCode) async {
    try {
      // Import ApiService to sync to backend
      final apiService = ApiService();
      await apiService.updateProfile({'preferredLanguage': languageCode});
    } catch (e) {
      // Silently fail - this is not critical
      // User will still see the correct language in the app
    }
  }

  /// Get translation for a key
  String translate(String key) {
    return _translations[_currentLanguage]?[key] ?? key;
  }

  /// Check if current language is French
  bool get isFrench => _currentLanguage == 'fr';

  /// Check if current language is English
  bool get isEnglish => _currentLanguage == 'en';
}
