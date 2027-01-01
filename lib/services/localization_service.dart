import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalizationService extends ChangeNotifier {
  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  String _currentLanguage = 'en'; // Default: English

  String get currentLanguage => _currentLanguage;

  // Initialize and load saved language
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage = prefs.getString('language') ?? 'en';
    notifyListeners();
  }

  // Change language
  Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', languageCode);
    notifyListeners();
  }

  // Get translated string
  String translate(String key) {
    return _translationsMap[_currentLanguage]?[key] ??
        _translationsMap['en']?[key] ??
        key;
  }

  // Short method name for convenience
  String t(String key) => translate(key);

  // All translations
  /// Exposed for testing — verifies all languages have matching keys.
  static const Map<String, Map<String, String>> translations = _translationsMap;

  static const Map<String, Map<String, String>> _translationsMap = {
    'en': {
      'usage_users': 'Active users',
      'usage_views': 'Screen views',
      'usage_minutes': 'Active minutes',
      'edit_review': 'Edit your review',
      'load_more': 'Load more',
      'usage_privacy': 'Usage and privacy',
      'usage_opt_in': 'Share HTBiz usage data',
      'usage_notice':
          'Optional: share your account ID, request IP, phone OS, screen size, time spent on HTBiz screens, media selection events and approximate location when you use location features. Only platform administrators can view these data for your selected retention period. No photos, recordings or activity in other apps are collected. Turn this off at any time.',
      'usage_disclosure_button': 'How usage data is handled',
      'usage_retention': 'Keep usage data for',
      'usage_days': 'days',
      'review_sign_in_title': 'Sign in to leave a review',
      'review_sign_in_message':
          'Create an account or sign in to rate and review this business.',
      'usage_delete': 'Stop sharing and delete my usage data',
      'usage_deleted': 'Your usage data were deleted.',
      'usage_failed':
          'Usage data are unavailable. Check your connection and access, then retry.',
      'usage_dashboard': 'Administrator usage dashboard',
      'usage_window':
          'Latest opted-in activity within each user’s selected retention period. Location is approximate. Missing fields mean not collected. IP proxy headers are unverified.',
      'usage_empty': 'No shared activity yet.',
      // App General
      'app_name': 'HTBIZ',
      'app_tagline': 'Discover Local Businesses in Haiti',

      // Authentication
      'welcome': 'Welcome to HTBIZ',
      'sign_in': 'Sign In',
      'sign_up': 'Sign Up',
      'sign_in_to_continue': 'Sign in to continue',
      'create_account': 'Create Account',
      'join_htbiz': 'Join HTBIZ',
      'email': 'Email',
      'password': 'Password',
      'confirm_password': 'Confirm Password',
      'continue_as_guest': 'Continue as Guest',
      'continue_with_google': 'Continue with Google',
      'or': 'or',
      'dont_have_account': "Don't have an account?",
      'logout': 'Logout',

      // Validation
      'please_enter_email': 'Please enter your email',
      'please_enter_valid_email': 'Please enter a valid email',
      'please_enter_password': 'Please enter your password',
      'password_min_length': 'Password must be at least 8 characters',
      'password_complexity': 'Must include uppercase, lowercase, and a number',
      'please_confirm_password': 'Please confirm your password',
      'passwords_dont_match': 'Passwords do not match',

      // Home Screen
      'search_businesses': 'Search businesses...',
      'all': 'All',
      'restaurant': 'Restaurant',
      'hotel': 'Hotel',
      'shop': 'Shop',
      'service': 'Service',
      'entertainment': 'Entertainment',
      'healthcare': 'Healthcare',
      'education': 'Education',
      'other': 'Other',
      'no_businesses_found': 'No businesses found',
      'be_first_to_add': 'Be the first to add one!',
      'add_business': 'Add Business',

      // Business Details
      'about': 'About',
      'contact': 'Contact',
      'reviews': 'Reviews',
      'favorites': 'Favorites',
      'write_review': 'Write a Review',
      'no_reviews_yet': 'No reviews yet',
      'be_first_to_review': 'Be the first to review!',
      'edit_business': 'Edit Business',
      'delete_business': 'Delete Business',
      'delete_confirmation':
          'Are you sure you want to delete this business? This action cannot be undone.',
      'cancel': 'Cancel',
      'delete': 'Delete',

      // Add Business
      'business_name': 'Business Name',
      'category': 'Category',
      'description': 'Description',
      'address': 'Address',
      'phone_number': 'Phone Number',
      'phone_optional': 'Phone Number (Optional)',
      'whatsapp_optional': 'WhatsApp (Optional)',
      'website_optional': 'Website (Optional)',
      'hours_optional': 'Opening Hours (Optional)',
      'add_business_photo': 'Add Business Photo',
      'add_photo': 'Add Photo',
      'delete_photo': 'Delete Photo',
      'delete_photo_confirm': 'Remove this photo from your business?',
      'tap_to_select': 'Tap to select',
      'please_enter_business_name': 'Please enter business name',
      'please_enter_description': 'Please enter description',
      'please_enter_address': 'Please enter address',
      'choose_from_gallery': 'Choose from Gallery',
      'take_photo': 'Take a Photo',
      'remove_photo': 'Remove Photo',

      // Reviews
      'add_review': 'Add Review',
      'rating': 'Rating',
      'comment': 'Comment',
      'comment_optional': 'Comment (Optional)',
      'submit': 'Submit',
      'please_sign_in_to_review': 'Please sign in to add a review',
      'post_anonymously': 'Post anonymously',
      'anonymous': 'Anonymous',
      'open_in_maps': 'Open in Google Maps',
      'approximate_location': 'Approximate location',

      // Profile
      'profile': 'Profile',
      'language': 'Language',
      'select_language': 'Select Language',
      'english': 'English',
      'french': 'Français',
      'haitian_creole': 'Kreyòl Ayisyen',

      // Messages
      'success': 'Success!',
      'error': 'Error',
      'business_added_success': 'Business added successfully!',
      'review_added_success': 'Review added successfully!',
      'business_deleted_success': 'Business deleted successfully',
      'account_created': 'Account created! Please check your email to verify.',
      'error_loading_businesses': 'Error loading businesses',
      'error_loading_business': 'Error loading business',
      'offline_showing_saved': "You're offline — showing saved data",
      'retry': 'Retry',

      // Notifications
      'notifications': 'Notifications',
      'no_notifications': 'No notifications yet',
      'mark_all_read': 'Mark all as read',
      'new_review_on': 'New review on',

      // Analytics
      'analytics': 'Analytics',
      'dashboard': 'Dashboard',
      'total_reviews': 'Total Reviews',
      'avg_rating': 'Avg Rating',
      'total_favorites': 'Total Favorites',
      'rating_distribution': 'Rating Distribution',
      'your_businesses': 'Your Businesses',
      'manage_businesses': 'Manage, create & view analytics',
      'no_businesses_yet': 'No businesses added yet',
      'recent_reviews': 'Recent Reviews',

      // Location
      'sort_by_distance': 'Nearest',
      'distance_km': 'km away',
      'location_unavailable': 'Location unavailable',
      'latitude_optional': 'Latitude (Optional)',
      'longitude_optional': 'Longitude (Optional)',
      'use_current_location': 'Use Current Location',

      // Time
      'today': 'Today',
      'yesterday': 'Yesterday',
      'days_ago': 'days ago',
      'weeks_ago': 'weeks ago',
      'months_ago': 'months ago',
      'years_ago': 'years ago',

      // Review likes & check-ins
      'like': 'Like',
      'likes': 'likes',
      'liked': 'Liked',
      'check_in': 'Check In',
      'checked_in': 'Checked In',
      'verified_visit': 'Verified Visit',
      'check_in_success':
          'You checked in! Your reviews will be marked as verified.',
      'already_checked_in': 'You already checked in to this business.',
      'sign_in_to_like': 'Sign in to like reviews',
      'sign_in_to_check_in': 'Sign in to check in',

      // Business verification
      'verified_business': 'Verified Business',
      'upload_patent': 'Upload Business Patent',
      'upload_patent_description':
          'Upload a photo of your business patent (patente) to get verified. This helps build trust with customers.',
      'uploading_patent': 'Uploading patent document...',
      'verification_submitted':
          'Verification submitted! We will review your document shortly.',
      'verification_pending': 'Verification under review',
      'verification_rejected':
          'Verification was rejected. Please try again with a clearer document.',
      'not_verified_hint': 'Upload your patent to get verified',
      'verify_now': 'Verify',

      // Map
      'map_view': 'Map',
      'my_location': 'My Location',
      'on_map': 'businesses on map',
      'search_address': 'Search an address...',
      'address_not_found': 'Address not found',

      // Forgot / Reset Password
      'forgot_password': 'Forgot Password',
      'reset_password': 'Reset Password',
      'reset_password_description':
          'Enter your email address and we will send you a link to reset your password.',
      'send_link': 'Send Link',
      'back_to_login': 'Back to Login',
      'email_sent': 'Email Sent!',
      'reset_link_sent_to': 'We sent a reset link to:',
      'check_inbox':
          'Please check your inbox and click the link to reset your password.',
      'check_spam': 'Note: Also check your spam folder.',
      'resend_email': 'Resend Email',
      'new_password': 'New Password',
      'create_new_password': 'Create a New Password',
      'new_password_description':
          'Your new password must be different from previous passwords.',
      'password_hint': 'Minimum 8 characters',
      'password_reset_success': 'Password Reset!',
      'password_reset_success_message':
          'Your password has been changed successfully. You can now sign in with your new password.',
      'link_expired': 'Link Invalid or Expired',
      'link_expired_description':
          'This reset link is no longer valid. Links expire after 1 hour.',
      'request_new_link': 'Request a New Link',
      'error_occurred': 'An error occurred',
      'link_expired_error': 'The link has expired. Please request a new link.',
      'password_must_differ':
          'The new password must be different from the old one',

      // Onboarding
      'welcome_to_htbiz': 'Welcome to HTBIZ!',
      'how_will_you_use': 'How will you use HTBIZ?',
      'im_business_owner': "I'm a Business Owner",
      'im_client': "I'm a Client",
      'owner_description':
          'List and manage your business, upload photos, respond to reviews',
      'client_description': 'Discover local businesses, read and write reviews',
      'can_change_later': 'You can change this later in your profile.',
      'confirm_email_then_login':
          'Please check your email and confirm your account, then log in.',
      'verify_your_email': 'Check your email',
      'verification_sent_to': 'We sent a confirmation link to',
      'verification_continue':
          'Open the link to verify your account. HTBIZ will continue to setup automatically. You will not need to sign in again.',
      'resend_verification': 'Resend confirmation email',
      'verification_resent': 'A new confirmation link is on its way.',
      'use_different_email': 'Use a different email',

      // Edit Business
      'business_updated_success': 'Business updated successfully!',
      'update_business': 'Update Business',
      'editing': 'Editing',

      // Review dialog
      'edit_reply': 'Edit Reply',
      'reply_to_review': 'Reply to Review',
      'write_reply': 'Write your reply...',
      'delete_reply': 'Delete Reply',
      'post_reply': 'Post Reply',
      'add_photos_optional': 'Add Photos (Optional)',
      'add': 'Add',
      'sign_in_to_favorite': 'Sign in to save favorites',
      'photo_updated': 'Photo updated',
      'name_updated': 'Name updated',
      'too_many_attempts': 'Too many attempts. Try again in',
      'business_not_found': 'Business not found',
      'loading_map': 'Loading map...',
      'google_sign_in_failed': 'Google sign-in failed',
      'error_self_review': 'You cannot review your own business.',
      'error_review_limit':
          'You have reached the daily review limit. Please try again later.',
      'error_business_daily_limit':
          'You can add up to 3 businesses per day. Please try again later.',
      'error_business_unverified_limit':
          'You have 10 unverified businesses. Get one verified before adding more.',
      'error_like_limit':
          'You have reached the daily like limit. Please try again later.',

      // Navigation & Profile
      'home': 'Home',
      'account': 'Account',
      'settings': 'Settings',
      'full_name': 'Full Name',
      'enter_full_name': 'Enter your full name',
      'not_set': 'Not set',
      'account_type': 'Account Type',
      'business_owner': 'Business Owner',
      'client': 'Client',
      'switch': 'Switch',
      'change_role': 'Change Account Type',
      'switch_to_owner_desc':
          'Switch to Business Owner? You will be able to list and manage businesses.',
      'switch_to_client_desc':
          'Switch to Client? You will no longer be able to add businesses.',
      'confirm': 'Confirm',
      'guest': 'Guest',
      'sign_out': 'Sign Out',

      // Account deletion and terms acceptance
      'delete_account': 'Delete my account',
      'delete_account_title': 'Delete your account?',
      'delete_account_intro': 'This permanently deletes:',
      'delete_account_item_profile': 'Your profile and your sign-in',
      'delete_account_item_reviews':
          'Your reviews, your likes and the photos you uploaded',
      'delete_account_item_favorites':
          'Your favorites, check-ins and notifications',
      'delete_account_item_businesses':
          'The businesses you own, with their photos and every review they received',
      'delete_account_irreversible': 'This cannot be undone.',
      'delete_account_type_to_confirm': 'Type {word} to confirm.',
      'delete_account_confirm_word': 'DELETE',
      'delete_account_confirm_button': 'Delete permanently',
      'delete_account_in_progress': 'Deleting your account...',
      'delete_account_success': 'Your account has been deleted.',
      'delete_account_failed':
          'We could not delete your account. It is still active. Please try again.',
      'delete_account_offline':
          'Could not reach HTBiz. Your account was not deleted. Check your connection and try again.',
      'terms_agree':
          'I agree to the {terms} and {guidelines} and have read the {privacy}.',
      'google_terms_notice':
          'By continuing with Google, you agree to the {terms} and {guidelines} and confirm you have read the {privacy}.',
      'terms_of_use': 'Terms of Use',
      'community_guidelines': 'Community Guidelines',
      'privacy_policy': 'Privacy Policy',
      'terms_required': 'Please accept the terms to create an account.',
      'link_open_failed': 'Could not open the link.',
      'report_review': 'Report review',
      'report_business': 'Report business',
      'report_photo': 'Report photo',
      'report_title': 'What is the problem?',
      'report_choose_reason': 'Choose a reason. Our team reviews every report.',
      'report_reason_spam': 'Spam or advertising',
      'report_reason_fake_review': 'Fake review',
      'report_reason_offensive': 'Offensive or hateful content',
      'report_reason_wrong_information': 'Wrong information',
      'report_reason_not_a_real_business': 'Not a real business',
      'report_reason_privacy': 'Shares private information',
      'report_reason_harassment': 'Harassment or bullying',
      'report_note_hint': 'Add details (optional)',
      'report_submit': 'Send report',
      'report_sent': 'Thank you. Our team will review your report.',
      'sign_in_to_report': 'Sign in to report content',
      'block_user': 'Block this user',
      'block_user_title': 'Block this user?',
      'block_user_message':
          'You will no longer see their reviews. You can unblock them from your profile.',
      'block_confirm': 'Block',
      'user_blocked': 'User blocked',
      'blocked_users': 'Blocked users',
      'blocked_users_empty': 'You have not blocked anyone.',
      'unblock': 'Unblock',
      'user_unblocked': 'User unblocked',
      'review_hidden_by_moderation': 'Hidden by moderation',
      'moderation_desk': 'Moderation desk',
      'moderation_reports': 'Reports',
      'moderation_verifications': 'Verifications',
      'moderation_no_reports': 'No open reports.',
      'moderation_no_verifications': 'No business is waiting for verification.',
      'moderation_load_failed': 'Could not load this list.',
      'moderation_reporters': 'Reporters',
      'moderation_author_history': 'Earlier actioned reports on this author',
      'moderation_author': 'Author',
      'moderation_reporter_note': 'Reporter note',
      'moderation_currently_hidden': 'Currently hidden or restricted',
      'moderation_target_review': 'Review',
      'moderation_target_business': 'Business',
      'moderation_target_business_image': 'Photo',
      'moderation_target_user': 'User',
      'moderation_action_dismiss': 'Dismiss',
      'moderation_action_hide_content': 'Hide content',
      'moderation_action_suspend_business': 'Suspend business',
      'moderation_action_ban_user_7d': 'Ban author for 7 days',
      'moderation_action_ban_user_permanent': 'Ban author permanently',
      'moderation_confirm_message':
          'This resolves every open report on this content.',
      'moderation_note_hint': 'Note (optional)',
      'moderation_done': 'Done',
      'verification_owner': 'Owner',
      'verification_submitted_on': 'Submitted',
      'verification_open_document': 'Open document',
      'verification_no_document': 'No document was uploaded.',
      'verification_approve': 'Approve',
      'verification_reject': 'Reject',
      'verification_approve_title': 'Approve this business?',
      'verification_reject_title': 'Reject this verification?',
      'verification_reject_hint': 'Reason shown to the owner',
      'verification_updated': 'Verification updated',
      'verification_reason': 'Reason',
      'error_account_banned':
          'Your account is suspended, so you cannot do this right now.',
      'error_report_own_content': 'You cannot report your own content.',
      'error_report_limit':
          'You have reached the daily report limit. Please try again later.',
    },
    'fr': {
      'usage_users': 'Utilisateurs actifs',
      'usage_views': 'Écrans consultés',
      'usage_minutes': 'Minutes actives',
      'edit_review': 'Modifier votre avis',
      'load_more': 'Afficher plus',
      'usage_privacy': 'Utilisation et confidentialité',
      'usage_opt_in': 'Partager mon utilisation de HTBiz',
      'usage_notice':
          'Facultatif : partager votre identifiant, IP, système, taille d’écran, temps dans HTBiz, sélections de médias et position approximative lors de l’utilisation de la localisation. Les administrateurs y accèdent pendant la durée choisie. Aucune photo, aucun enregistrement ni activité d’autres applications. Désactivable à tout moment.',
      'usage_disclosure_button': 'Comment les données sont utilisées',
      'usage_retention': 'Conserver les données pendant',
      'usage_days': 'jours',
      'review_sign_in_title': 'Connectez-vous pour donner un avis',
      'review_sign_in_message':
          'Créez un compte ou connectez-vous pour noter cette entreprise.',
      'usage_delete': 'Arrêter le partage et supprimer mes données',
      'usage_deleted': 'Vos données d’utilisation ont été supprimées.',
      'usage_failed':
          'Données indisponibles. Vérifiez votre connexion et vos accès, puis réessayez.',
      'usage_dashboard': 'Utilisation — administration',
      'usage_window':
          'Activité consentie selon la durée choisie par chaque utilisateur. Position approximative. Champs absents : non collectés. IP du proxy non vérifiées.',
      'usage_empty': 'Aucune activité partagée.',
      // App General
      'app_name': 'HTBIZ',
      'app_tagline': 'Découvrez les entreprises locales en Haïti',

      // Authentication
      'welcome': 'Bienvenue à HTBIZ',
      'sign_in': 'Se connecter',
      'sign_up': "S'inscrire",
      'sign_in_to_continue': 'Connectez-vous pour continuer',
      'create_account': 'Créer un compte',
      'join_htbiz': 'Rejoignez HTBIZ',
      'email': 'Email',
      'password': 'Mot de passe',
      'confirm_password': 'Confirmer le mot de passe',
      'continue_as_guest': 'Continuer en tant qu\'invité',
      'continue_with_google': 'Continuer avec Google',
      'or': 'ou',
      'dont_have_account': "Vous n'avez pas de compte?",
      'logout': 'Se déconnecter',

      // Validation
      'please_enter_email': 'Veuillez entrer votre email',
      'please_enter_valid_email': 'Veuillez entrer un email valide',
      'please_enter_password': 'Veuillez entrer votre mot de passe',
      'password_min_length':
          'Le mot de passe doit contenir au moins 8 caractères',
      'password_complexity': 'Doit contenir majuscule, minuscule et chiffre',
      'please_confirm_password': 'Veuillez confirmer votre mot de passe',
      'passwords_dont_match': 'Les mots de passe ne correspondent pas',

      // Home Screen
      'search_businesses': 'Rechercher des entreprises...',
      'all': 'Tout',
      'restaurant': 'Restaurant',
      'hotel': 'Hôtel',
      'shop': 'Magasin',
      'service': 'Service',
      'entertainment': 'Divertissement',
      'healthcare': 'Santé',
      'education': 'Éducation',
      'other': 'Autre',
      'no_businesses_found': 'Aucune entreprise trouvée',
      'be_first_to_add': 'Soyez le premier à en ajouter une!',
      'add_business': 'Ajouter une entreprise',

      // Business Details
      'about': 'À propos',
      'contact': 'Contact',
      'reviews': 'Avis',
      'favorites': 'Favoris',
      'write_review': 'Écrire un avis',
      'no_reviews_yet': 'Pas encore d\'avis',
      'be_first_to_review': 'Soyez le premier à donner votre avis!',
      'edit_business': 'Modifier l\'entreprise',
      'delete_business': 'Supprimer l\'entreprise',
      'delete_confirmation':
          'Êtes-vous sûr de vouloir supprimer cette entreprise? Cette action ne peut pas être annulée.',
      'cancel': 'Annuler',
      'delete': 'Supprimer',

      // Add Business
      'business_name': 'Nom de l\'entreprise',
      'category': 'Catégorie',
      'description': 'Description',
      'address': 'Adresse',
      'phone_number': 'Numéro de téléphone',
      'phone_optional': 'Numéro de téléphone (Optionnel)',
      'whatsapp_optional': 'WhatsApp (Optionnel)',
      'website_optional': 'Site web (Optionnel)',
      'hours_optional': 'Heures d\'ouverture (Optionnel)',
      'add_business_photo': 'Ajouter une photo',
      'add_photo': 'Ajouter photo',
      'delete_photo': 'Supprimer la photo',
      'delete_photo_confirm': 'Retirer cette photo de votre entreprise ?',
      'tap_to_select': 'Appuyez pour sélectionner',
      'please_enter_business_name': 'Veuillez entrer le nom de l\'entreprise',
      'please_enter_description': 'Veuillez entrer une description',
      'please_enter_address': 'Veuillez entrer l\'adresse',
      'choose_from_gallery': 'Choisir depuis la galerie',
      'take_photo': 'Prendre une photo',
      'remove_photo': 'Supprimer la photo',

      // Reviews
      'add_review': 'Ajouter un avis',
      'rating': 'Note',
      'comment': 'Commentaire',
      'comment_optional': 'Commentaire (Optionnel)',
      'submit': 'Soumettre',
      'please_sign_in_to_review':
          'Veuillez vous connecter pour ajouter un avis',
      'post_anonymously': 'Publier anonymement',
      'anonymous': 'Anonyme',
      'open_in_maps': 'Ouvrir dans Google Maps',
      'approximate_location': 'Emplacement approximatif',

      // Profile
      'profile': 'Profil',
      'language': 'Langue',
      'select_language': 'Sélectionner la langue',
      'english': 'English',
      'french': 'Français',
      'haitian_creole': 'Kreyòl Ayisyen',

      // Messages
      'success': 'Succès!',
      'error': 'Erreur',
      'business_added_success': 'Entreprise ajoutée avec succès!',
      'review_added_success': 'Avis ajouté avec succès!',
      'business_deleted_success': 'Entreprise supprimée avec succès',
      'account_created': 'Compte créé! Veuillez vérifier votre email.',
      'error_loading_businesses': 'Erreur lors du chargement des entreprises',
      'error_loading_business': 'Erreur lors du chargement de l\'entreprise',
      'offline_showing_saved':
          'Hors ligne — affichage des données enregistrées',
      'retry': 'Réessayer',

      // Notifications
      'notifications': 'Notifications',
      'no_notifications': 'Aucune notification',
      'mark_all_read': 'Tout marquer comme lu',
      'new_review_on': 'Nouvel avis sur',

      // Analytics
      'analytics': 'Analytique',
      'dashboard': 'Tableau de bord',
      'total_reviews': 'Total des avis',
      'avg_rating': 'Note moyenne',
      'total_favorites': 'Total des favoris',
      'rating_distribution': 'Distribution des notes',
      'your_businesses': 'Vos entreprises',
      'manage_businesses': 'Gérer, créer et voir les analytiques',
      'no_businesses_yet': 'Aucune entreprise ajoutée',
      'recent_reviews': 'Avis récents',

      // Location
      'sort_by_distance': 'Plus proche',
      'distance_km': 'km',
      'location_unavailable': 'Localisation indisponible',
      'latitude_optional': 'Latitude (Optionnel)',
      'longitude_optional': 'Longitude (Optionnel)',
      'use_current_location': 'Utiliser la position actuelle',

      // Time
      'today': 'Aujourd\'hui',
      'yesterday': 'Hier',
      'days_ago': 'jours',
      'weeks_ago': 'semaines',
      'months_ago': 'mois',
      'years_ago': 'ans',

      // Review likes & check-ins
      'like': 'J\'aime',
      'likes': 'j\'aime',
      'liked': 'Aimé',
      'check_in': 'S\'enregistrer',
      'checked_in': 'Enregistré',
      'verified_visit': 'Visite vérifiée',
      'check_in_success':
          'Enregistrement réussi! Vos avis seront marqués comme vérifiés.',
      'already_checked_in': 'Vous êtes déjà enregistré dans cette entreprise.',
      'sign_in_to_like': 'Connectez-vous pour aimer les avis',
      'sign_in_to_check_in': 'Connectez-vous pour vous enregistrer',

      // Business verification
      'verified_business': 'Entreprise vérifiée',
      'upload_patent': 'Téléverser la patente',
      'upload_patent_description':
          'Téléversez une photo de votre patente commerciale pour être vérifié. Cela renforce la confiance des clients.',
      'uploading_patent': 'Téléversement de la patente...',
      'verification_submitted':
          'Vérification soumise! Nous examinerons votre document sous peu.',
      'verification_pending': 'Vérification en cours d\'examen',
      'verification_rejected':
          'Vérification refusée. Veuillez réessayer avec un document plus clair.',
      'not_verified_hint': 'Téléversez votre patente pour être vérifié',
      'verify_now': 'Vérifier',

      // Map
      'map_view': 'Carte',
      'my_location': 'Ma position',
      'on_map': 'entreprises sur la carte',
      'search_address': 'Rechercher une adresse...',
      'address_not_found': 'Adresse introuvable',

      // Forgot / Reset Password
      'forgot_password': 'Mot de passe oublié',
      'reset_password': 'Nouveau mot de passe',
      'reset_password_description':
          'Entrez votre adresse email et nous vous enverrons un lien pour réinitialiser votre mot de passe.',
      'send_link': 'Envoyer le lien',
      'back_to_login': 'Retour à la connexion',
      'email_sent': 'Email envoyé!',
      'reset_link_sent_to': 'Nous avons envoyé un lien de réinitialisation à:',
      'check_inbox':
          'Veuillez vérifier votre boîte de réception et cliquer sur le lien pour réinitialiser votre mot de passe.',
      'check_spam': 'Remarque: Vérifiez également votre dossier spam.',
      'resend_email': 'Renvoyer l\'email',
      'new_password': 'Nouveau mot de passe',
      'create_new_password': 'Créer un nouveau mot de passe',
      'new_password_description':
          'Votre nouveau mot de passe doit être différent des mots de passe précédents.',
      'password_hint': 'Minimum 8 caractères',
      'password_reset_success': 'Mot de passe réinitialisé!',
      'password_reset_success_message':
          'Votre mot de passe a été modifié avec succès. Vous pouvez maintenant vous connecter avec votre nouveau mot de passe.',
      'link_expired': 'Lien invalide ou expiré',
      'link_expired_description':
          'Ce lien de réinitialisation n\'est plus valide. Les liens expirent après 1 heure.',
      'request_new_link': 'Demander un nouveau lien',
      'error_occurred': 'Une erreur est survenue',
      'link_expired_error':
          'Le lien a expiré. Veuillez demander un nouveau lien.',
      'password_must_differ':
          'Le nouveau mot de passe doit être différent de l\'ancien',

      // Onboarding
      'welcome_to_htbiz': 'Bienvenue à HTBIZ!',
      'how_will_you_use': 'Comment utiliserez-vous HTBIZ?',
      'im_business_owner': 'Je suis propriétaire',
      'im_client': 'Je suis client',
      'owner_description':
          'Listez et gérez votre entreprise, téléversez des photos, répondez aux avis',
      'client_description':
          'Découvrez les entreprises locales, lisez et écrivez des avis',
      'can_change_later':
          'Vous pouvez changer cela plus tard dans votre profil.',
      'confirm_email_then_login':
          'Veuillez vérifier votre email et confirmer votre compte, puis connectez-vous.',

      // Edit Business
      'business_updated_success': 'Entreprise mise à jour avec succès!',
      'update_business': 'Mettre à jour',
      'editing': 'Modification',

      // Review dialog
      'edit_reply': 'Modifier la réponse',
      'reply_to_review': 'Répondre à l\'avis',
      'write_reply': 'Écrivez votre réponse...',
      'delete_reply': 'Supprimer la réponse',
      'post_reply': 'Publier',
      'add_photos_optional': 'Ajouter des photos (Optionnel)',
      'add': 'Ajouter',
      'sign_in_to_favorite': 'Connectez-vous pour sauvegarder les favoris',
      'photo_updated': 'Photo mise à jour',
      'name_updated': 'Nom mis à jour',
      'too_many_attempts': 'Trop de tentatives. Réessayez dans',
      'business_not_found': 'Entreprise non trouvée',
      'loading_map': 'Chargement de la carte...',
      'google_sign_in_failed': 'Échec de la connexion Google',
      'error_self_review':
          'Vous ne pouvez pas évaluer votre propre entreprise.',
      'error_review_limit':
          'Vous avez atteint la limite quotidienne d\'avis. Réessayez plus tard.',
      'error_business_daily_limit':
          'Vous pouvez ajouter 3 entreprises par jour. Réessayez plus tard.',
      'error_business_unverified_limit':
          'Vous avez 10 entreprises non vérifiées. Faites-en vérifier une avant d\'en ajouter.',
      'error_like_limit':
          'Vous avez atteint la limite quotidienne de mentions J\'aime. Réessayez plus tard.',

      // Navigation & Profile
      'home': 'Accueil',
      'account': 'Compte',
      'settings': 'Param\u00e8tres',
      'full_name': 'Nom complet',
      'enter_full_name': 'Entrez votre nom complet',
      'not_set': 'Non d\u00e9fini',
      'account_type': 'Type de compte',
      'business_owner': 'Propri\u00e9taire',
      'client': 'Client',
      'switch': 'Changer',
      'change_role': 'Changer le type de compte',
      'switch_to_owner_desc':
          'Passer \u00e0 Propri\u00e9taire? Vous pourrez g\u00e9rer des entreprises.',
      'switch_to_client_desc':
          'Passer \u00e0 Client? Vous ne pourrez plus ajouter d\'entreprises.',
      'confirm': 'Confirmer',
      'guest': 'Invit\u00e9',
      'verify_your_email': 'V\u00e9rifiez votre courriel',
      'verification_sent_to':
          'Nous avons envoy\u00e9 un lien de confirmation \u00e0',
      'verification_continue':
          'Ouvrez le lien pour confirmer votre compte. HTBIZ reprendra automatiquement la configuration. Vous n’aurez pas \u00e0 vous reconnecter.',
      'resend_verification': 'Renvoyer le courriel de confirmation',
      'verification_resent':
          'Un nouveau lien de confirmation vous a \u00e9t\u00e9 envoy\u00e9.',
      'use_different_email': 'Utiliser une autre adresse email',
      'sign_out': 'Se d\u00e9connecter',

      // Account deletion and terms acceptance
      'delete_account': 'Supprimer mon compte',
      'delete_account_title': 'Supprimer votre compte ?',
      'delete_account_intro': 'Cette action supprime définitivement :',
      'delete_account_item_profile':
          'Votre profil et votre identifiant de connexion',
      'delete_account_item_reviews':
          'Vos avis, vos mentions J’aime et les photos que vous avez envoyées',
      'delete_account_item_favorites':
          'Vos favoris, vos visites et vos notifications',
      'delete_account_item_businesses':
          'Les entreprises dont vous êtes propriétaire, avec leurs photos et tous les avis qu’elles ont reçus',
      'delete_account_irreversible': 'Cette action est irréversible.',
      'delete_account_type_to_confirm': 'Tapez {word} pour confirmer.',
      'delete_account_confirm_word': 'SUPPRIMER',
      'delete_account_confirm_button': 'Supprimer définitivement',
      'delete_account_in_progress': 'Suppression du compte...',
      'delete_account_success': 'Votre compte a été supprimé.',
      'delete_account_failed':
          'Nous n’avons pas pu supprimer votre compte. Il est toujours actif. Veuillez réessayer.',
      'delete_account_offline':
          'Impossible de joindre HTBiz. Votre compte n’a pas été supprimé. Vérifiez votre connexion et réessayez.',
      'terms_agree':
          'J’accepte les {terms} et les {guidelines} et j’ai lu la {privacy}.',
      'google_terms_notice':
          'En continuant avec Google, vous acceptez les {terms} et les {guidelines} et confirmez avoir lu la {privacy}.',
      'terms_of_use': 'Conditions d’utilisation',
      'community_guidelines': 'Règles de la communauté',
      'privacy_policy': 'Politique de confidentialité',
      'terms_required':
          'Veuillez accepter les conditions pour créer un compte.',
      'link_open_failed': 'Impossible d’ouvrir le lien.',
      'report_review': 'Signaler l’avis',
      'report_business': 'Signaler l’entreprise',
      'report_photo': 'Signaler la photo',
      'report_title': 'Quel est le problème ?',
      'report_choose_reason':
          'Choisissez un motif. Notre équipe examine chaque signalement.',
      'report_reason_spam': 'Spam ou publicité',
      'report_reason_fake_review': 'Faux avis',
      'report_reason_offensive': 'Contenu offensant ou haineux',
      'report_reason_wrong_information': 'Informations incorrectes',
      'report_reason_not_a_real_business': 'Entreprise inexistante',
      'report_reason_privacy': 'Divulgue des informations privées',
      'report_reason_harassment': 'Harcèlement ou intimidation',
      'report_note_hint': 'Ajoutez des détails (facultatif)',
      'report_submit': 'Envoyer le signalement',
      'report_sent': 'Merci. Notre équipe examinera votre signalement.',
      'sign_in_to_report': 'Connectez-vous pour signaler un contenu',
      'block_user': 'Bloquer cet utilisateur',
      'block_user_title': 'Bloquer cet utilisateur ?',
      'block_user_message':
          'Vous ne verrez plus ses avis. Vous pourrez le débloquer depuis votre profil.',
      'block_confirm': 'Bloquer',
      'user_blocked': 'Utilisateur bloqué',
      'blocked_users': 'Utilisateurs bloqués',
      'blocked_users_empty': 'Vous n’avez bloqué personne.',
      'unblock': 'Débloquer',
      'user_unblocked': 'Utilisateur débloqué',
      'review_hidden_by_moderation': 'Masqué par la modération',
      'moderation_desk': 'Bureau de modération',
      'moderation_reports': 'Signalements',
      'moderation_verifications': 'Vérifications',
      'moderation_no_reports': 'Aucun signalement en attente.',
      'moderation_no_verifications':
          'Aucune entreprise n’attend de vérification.',
      'moderation_load_failed': 'Impossible de charger cette liste.',
      'moderation_reporters': 'Signaleurs',
      'moderation_author_history':
          'Signalements déjà sanctionnés pour cet auteur',
      'moderation_author': 'Auteur',
      'moderation_reporter_note': 'Note du signaleur',
      'moderation_currently_hidden': 'Actuellement masqué ou restreint',
      'moderation_target_review': 'Avis',
      'moderation_target_business': 'Entreprise',
      'moderation_target_business_image': 'Photo',
      'moderation_target_user': 'Utilisateur',
      'moderation_action_dismiss': 'Classer sans suite',
      'moderation_action_hide_content': 'Masquer le contenu',
      'moderation_action_suspend_business': 'Suspendre l’entreprise',
      'moderation_action_ban_user_7d': 'Bannir l’auteur 7 jours',
      'moderation_action_ban_user_permanent': 'Bannir l’auteur définitivement',
      'moderation_confirm_message':
          'Cette action clôt tous les signalements en attente sur ce contenu.',
      'moderation_note_hint': 'Note (facultatif)',
      'moderation_done': 'Terminé',
      'verification_owner': 'Propriétaire',
      'verification_submitted_on': 'Soumis le',
      'verification_open_document': 'Ouvrir le document',
      'verification_no_document': 'Aucun document n’a été envoyé.',
      'verification_approve': 'Approuver',
      'verification_reject': 'Refuser',
      'verification_approve_title': 'Approuver cette entreprise ?',
      'verification_reject_title': 'Refuser cette vérification ?',
      'verification_reject_hint': 'Motif affiché au propriétaire',
      'verification_updated': 'Vérification mise à jour',
      'verification_reason': 'Motif',
      'error_account_banned':
          'Votre compte est suspendu. Vous ne pouvez pas faire cela pour le moment.',
      'error_report_own_content':
          'Vous ne pouvez pas signaler votre propre contenu.',
      'error_report_limit':
          'Vous avez atteint la limite quotidienne de signalements. Réessayez plus tard.',
    },
    'ht': {
      'usage_users': 'Itilizatè aktif',
      'usage_views': 'Ekran vizite',
      'usage_minutes': 'Minit aktif',
      'edit_review': 'Modifye avi ou',
      'load_more': 'Montre plis',
      'usage_privacy': 'Itilizasyon ak konfidansyalite',
      'usage_opt_in': 'Pataje itilizasyon HTBiz mwen',
      'usage_notice':
          'Si ou vle: pataje idantifyan kont ou, IP, sistèm telefòn, gwosè ekran, tan nan HTBiz, seleksyon medya ak pozisyon apwoksimatif lè ou itilize lokalizasyon. Se administratè sèlman ki ka wè done sa yo pandan dire ou chwazi a. Nou pa kolekte foto, anrejistreman ni aktivite lòt aplikasyon. Ou ka sispann nenpòt lè.',
      'usage_disclosure_button': 'Kijan nou itilize done yo',
      'usage_retention': 'Kenbe done yo pandan',
      'usage_days': 'jou',
      'review_sign_in_title': 'Konekte pou kite yon avi',
      'review_sign_in_message':
          'Kreye yon kont oswa konekte pou bay biznis sa a nòt ak avi.',
      'usage_delete': 'Sispann pataje epi efase done mwen',
      'usage_deleted': 'Done itilizasyon ou yo efase.',
      'usage_failed':
          'Done yo pa disponib. Verifye koneksyon ak aksè ou, epi eseye ankò.',
      'usage_dashboard': 'Tablo itilizasyon administratè',
      'usage_window':
          'Dènye aktivite ak konsantman selon dire chak itilizatè chwazi a. Pozisyon apwoksimatif. Chan vid: pa kolekte. IP pwoksi yo pa verifye.',
      'usage_empty': 'Pa gen aktivite pataje ankò.',
      // App General
      'app_name': 'HTBIZ',
      'app_tagline': 'Dekouvri biznis lokal nan Ayiti',

      // Authentication
      'welcome': 'Byenveni nan HTBIZ',
      'sign_in': 'Konekte',
      'sign_up': 'Enskri',
      'sign_in_to_continue': 'Konekte pou kontinye',
      'create_account': 'Kreye yon kont',
      'join_htbiz': 'Vin jwenn HTBIZ',
      'email': 'Imèl',
      'password': 'Modpas',
      'confirm_password': 'Konfime modpas',
      'continue_as_guest': 'Kontinye tankou envite',
      'continue_with_google': 'Kontinye ak Google',
      'or': 'oswa',
      'dont_have_account': "Ou pa gen kont?",
      'logout': 'Dekonekte',

      // Validation
      'please_enter_email': 'Tanpri antre imèl ou',
      'please_enter_valid_email': 'Tanpri antre yon imèl valab',
      'please_enter_password': 'Tanpri antre modpas ou',
      'password_min_length': 'Modpas la dwe gen omwen 8 karaktè',
      'password_complexity': 'Dwe gen majiskil, miniskil, ak yon chif',
      'please_confirm_password': 'Tanpri konfime modpas ou',
      'passwords_dont_match': 'Modpas yo pa menm',

      // Home Screen
      'search_businesses': 'Chèche biznis...',
      'all': 'Tout',
      'restaurant': 'Restoran',
      'hotel': 'Otèl',
      'shop': 'Magazen',
      'service': 'Sèvis',
      'entertainment': 'Amizman',
      'healthcare': 'Sante',
      'education': 'Edikasyon',
      'other': 'Lòt',
      'no_businesses_found': 'Pa gen biznis',
      'be_first_to_add': 'Ou ka premye moun ki ajoute youn!',
      'add_business': 'Ajoute Biznis',

      // Business Details
      'about': 'Sou biznis la',
      'contact': 'Kontak',
      'reviews': 'Reviw',
      'favorites': 'Favori',
      'write_review': 'Ekri yon reviw',
      'no_reviews_yet': 'Poko gen reviw',
      'be_first_to_review': 'Ou ka premye moun ki bay reviw!',
      'edit_business': 'Modifye biznis la',
      'delete_business': 'Efase biznis la',
      'delete_confirmation':
          'Èske ou si ou vle efase biznis sa a? Ou pa ka anile aksyon sa a.',
      'cancel': 'Anile',
      'delete': 'Efase',

      // Add Business
      'business_name': 'Non biznis la',
      'category': 'Kategori',
      'description': 'Deskripsyon',
      'address': 'Adrès',
      'phone_number': 'Nimewo telefòn',
      'phone_optional': 'Nimewo telefòn (Opsyonèl)',
      'whatsapp_optional': 'WhatsApp (Opsyonèl)',
      'website_optional': 'Sit entènèt (Opsyonèl)',
      'hours_optional': 'Orè ouvèti (Opsyonèl)',
      'add_business_photo': 'Ajoute foto biznis la',
      'add_photo': 'Ajoute foto',
      'delete_photo': 'Efase foto',
      'delete_photo_confirm': 'Retire foto sa nan biznis ou a?',
      'tap_to_select': 'Peze pou chwazi',
      'please_enter_business_name': 'Tanpri antre non biznis la',
      'please_enter_description': 'Tanpri antre yon deskripsyon',
      'please_enter_address': 'Tanpri antre adrès la',
      'choose_from_gallery': 'Chwazi nan galri',
      'take_photo': 'Pran yon foto',
      'remove_photo': 'Retire foto a',

      // Reviews
      'add_review': 'Ajoute yon reviw',
      'rating': 'Nòt',
      'comment': 'Kòmantè',
      'comment_optional': 'Kòmantè (Opsyonèl)',
      'submit': 'Soumèt',
      'please_sign_in_to_review': 'Tanpri konekte pou ajoute yon reviw',
      'post_anonymously': 'Pibliye anonim',
      'anonymous': 'Anonim',
      'open_in_maps': 'Ouvri nan Google Maps',
      'approximate_location': 'Anplasman apwoksimatif',

      // Profile
      'profile': 'Profil',
      'language': 'Lang',
      'select_language': 'Chwazi lang',
      'english': 'English',
      'french': 'Français',
      'haitian_creole': 'Kreyòl Ayisyen',

      // Messages
      'success': 'Siksè!',
      'error': 'Erè',
      'business_added_success': 'Biznis ajoute avèk siksè!',
      'review_added_success': 'Reviw ajoute avèk siksè!',
      'business_deleted_success': 'Biznis efase avèk siksè',
      'account_created': 'Kont kreye! Tanpri tcheke imèl ou.',
      'error_loading_businesses': 'Erè nan chajman biznis yo',
      'error_loading_business': 'Erè nan chajman biznis la',
      'offline_showing_saved': 'Pa gen entènèt — n ap montre done ki sere yo',
      'retry': 'Eseye ankò',

      // Notifications
      'notifications': 'Notifikasyon',
      'no_notifications': 'Pa gen notifikasyon ankò',
      'mark_all_read': 'Make tout kòm li',
      'new_review_on': 'Nouvo reviw sou',

      // Analytics
      'analytics': 'Analiz',
      'dashboard': 'Tablo',
      'total_reviews': 'Total reviw',
      'avg_rating': 'Nòt mwayèn',
      'total_favorites': 'Total favori',
      'rating_distribution': 'Distribisyon nòt',
      'your_businesses': 'Biznis ou yo',
      'manage_businesses': 'Jere, kreye epi wè analiz',
      'no_businesses_yet': 'Pa gen biznis ajoute ankò',
      'recent_reviews': 'Dènye reviw yo',

      // Location
      'sort_by_distance': 'Pi pre',
      'distance_km': 'km',
      'location_unavailable': 'Lokalizasyon pa disponib',
      'latitude_optional': 'Latitid (Opsyonèl)',
      'longitude_optional': 'Longitid (Opsyonèl)',
      'use_current_location': 'Itilize pozisyon aktyèl',

      // Time
      'today': 'Jodi a',
      'yesterday': 'Yè',
      'days_ago': 'jou pase',
      'weeks_ago': 'semèn pase',
      'months_ago': 'mwa pase',
      'years_ago': 'ane pase',

      // Review likes & check-ins
      'like': 'Renmen',
      'likes': 'renmen',
      'liked': 'Renmen',
      'check_in': 'Anrejistre',
      'checked_in': 'Anrejistre',
      'verified_visit': 'Vizit verifye',
      'check_in_success': 'Ou anrejistre! Reviw ou yo ap gen mak verifye.',
      'already_checked_in': 'Ou deja anrejistre nan biznis sa a.',
      'sign_in_to_like': 'Konekte pou renmen reviw',
      'sign_in_to_check_in': 'Konekte pou anrejistre',

      // Business verification
      'verified_business': 'Biznis verifye',
      'upload_patent': 'Voye patant biznis',
      'upload_patent_description':
          'Voye yon foto patant biznis ou pou yo verifye ou. Sa ede kliyan yo fè ou konfyans.',
      'uploading_patent': 'Ap voye patant lan...',
      'verification_submitted':
          'Verifikasyon soumèt! Nou pral egzamine dokiman ou talè.',
      'verification_pending': 'Verifikasyon ap revize',
      'verification_rejected':
          'Verifikasyon refize. Tanpri eseye ankò ak yon dokiman pi klè.',
      'not_verified_hint': 'Voye patant ou pou yo verifye ou',
      'verify_now': 'Verifye',

      // Map
      'map_view': 'Kat',
      'my_location': 'Pozisyon mwen',
      'on_map': 'biznis sou kat la',
      'search_address': 'Chache yon adrès...',
      'address_not_found': 'Adrès pa jwenn',

      // Forgot / Reset Password
      'forgot_password': 'Modpas bliye',
      'reset_password': 'Nouvo modpas',
      'reset_password_description':
          'Antre adrès imèl ou epi nou pral voye yon lyen pou reinisyalize modpas ou.',
      'send_link': 'Voye lyen',
      'back_to_login': 'Retounen nan koneksyon',
      'email_sent': 'Imèl voye!',
      'reset_link_sent_to': 'Nou voye yon lyen reinisyalizasyon bay:',
      'check_inbox':
          'Tanpri tcheke bwat resepsyon ou epi klike sou lyen pou reinisyalize modpas ou.',
      'check_spam': 'Remak: Tcheke dosye spam ou tou.',
      'resend_email': 'Revoye imèl la',
      'new_password': 'Nouvo modpas',
      'create_new_password': 'Kreye yon nouvo modpas',
      'new_password_description':
          'Nouvo modpas ou dwe diferan de ansyen modpas yo.',
      'password_hint': 'Minimòm 8 karaktè',
      'password_reset_success': 'Modpas reinisyalize!',
      'password_reset_success_message':
          'Modpas ou chanje avèk siksè. Ou ka konekte kounye a ak nouvo modpas ou.',
      'link_expired': 'Lyen envalid oswa ekspire',
      'link_expired_description':
          'Lyen reinisyalizasyon sa a pa valab ankò. Lyen yo ekspire apre 1 èdtan.',
      'request_new_link': 'Mande yon nouvo lyen',
      'error_occurred': 'Yon erè rive',
      'link_expired_error': 'Lyen an ekspire. Tanpri mande yon nouvo lyen.',
      'password_must_differ': 'Nouvo modpas la dwe diferan de ansyen an',

      // Onboarding
      'welcome_to_htbiz': 'Byenveni nan HTBIZ!',
      'how_will_you_use': 'Kijan ou pral itilize HTBIZ?',
      'im_business_owner': 'Mwen se yon Propriyetè',
      'im_client': 'Mwen se yon Kliyan',
      'owner_description': 'Mete ak jere biznis ou, voye foto, reponn reviw',
      'client_description': 'Dekouvri biznis lokal, li ak ekri reviw',
      'can_change_later': 'Ou ka chanje sa pita nan profil ou.',
      'confirm_email_then_login':
          'Tanpri tcheke imèl ou epi konfime kont ou, apre sa konekte.',

      // Edit Business
      'business_updated_success': 'Biznis mete ajou avèk siksè!',
      'update_business': 'Mete ajou',
      'editing': 'Modifikasyon',

      // Review dialog
      'edit_reply': 'Modifye repons',
      'reply_to_review': 'Reponn reviw',
      'write_reply': 'Ekri repons ou...',
      'delete_reply': 'Efase repons',
      'post_reply': 'Pibliye',
      'add_photos_optional': 'Ajoute foto (Opsyonèl)',
      'add': 'Ajoute',
      'sign_in_to_favorite': 'Konekte pou sere favori',

      // Navigation & Profile
      'home': 'Lakay',
      'account': 'Kont',
      'settings': 'Param\u00e8t',
      'full_name': 'Non konpl\u00e8',
      'enter_full_name': 'Antre non konpl\u00e8 ou',
      'not_set': 'Pa defini',
      'account_type': 'Tip kont',
      'business_owner': 'Propriyet\u00e8',
      'client': 'Kliyan',
      'switch': 'Chanje',
      'change_role': 'Chanje tip kont',
      'switch_to_owner_desc':
          'Chanje an Propriyet\u00e8? Ou ap kapab jere biznis.',
      'switch_to_client_desc':
          'Chanje an Kliyan? Ou p ap kapab ajoute biznis ank\u00f2.',
      'confirm': 'Konfime',
      'guest': 'Envite',
      'verify_your_email': 'Tcheke im\u00e8l ou',
      'verification_sent_to': 'Nou voye yon lyen konfimasyon pou',
      'verification_continue':
          'Louvri lyen an pou konfime kont ou. HTBIZ ap kontinye mete kont lan kanpe otomatikman. Ou pap bezwen konekte ank\u00f2.',
      'resend_verification': 'Voye im\u00e8l konfimasyon an ank\u00f2',
      'verification_resent': 'Nou voye yon nouvo lyen konfimasyon ba ou.',
      'use_different_email': 'S\u00e8vi ak yon l\u00f2t im\u00e8l',
      'sign_out': 'Dekonekte',
      'photo_updated': 'Foto a chanje',
      'name_updated': 'Non an chanje',
      'too_many_attempts': 'Twòp esè. Eseye ankò nan',
      'business_not_found': 'Nou pa jwenn biznis la',
      'loading_map': 'Kat la ap chaje...',
      'google_sign_in_failed': 'Koneksyon ak Google pa mache',
      'error_self_review': 'Ou pa ka bay pwòp biznis ou yon reviw.',
      'error_review_limit':
          'Ou rive nan limit reviw pou jounen an. Eseye ankò pita.',
      'error_business_daily_limit':
          'Ou ka ajoute 3 biznis pa jou. Eseye ankò pita.',
      'error_business_unverified_limit':
          'Ou gen 10 biznis ki poko verifye. Fè verifye youn anvan ou ajoute lòt.',
      'error_like_limit':
          'Ou rive nan limit renmen pou jounen an. Eseye ankò pita.',

      // Account deletion and terms acceptance
      'delete_account': 'Efase kont mwen',
      'delete_account_title': 'Efase kont ou?',
      'delete_account_intro': 'Sa ap efase nèt:',
      'delete_account_item_profile': 'Pwofil ou ak koneksyon ou',
      'delete_account_item_reviews':
          'Reviw ou yo, renmen ou yo ak foto ou te voye yo',
      'delete_account_item_favorites':
          'Favori ou yo, vizit ou yo ak notifikasyon ou yo',
      'delete_account_item_businesses':
          'Biznis ki pou ou yo, ak foto yo ansanm ak tout reviw yo te resevwa',
      'delete_account_irreversible': 'Ou p ap ka defèt sa.',
      'delete_account_type_to_confirm': 'Tape {word} pou konfime.',
      'delete_account_confirm_word': 'EFASE',
      'delete_account_confirm_button': 'Efase nèt',
      'delete_account_in_progress': 'N ap efase kont ou...',
      'delete_account_success': 'Kont ou efase.',
      'delete_account_failed':
          'Nou pa rive efase kont ou. Li toujou aktif. Tanpri eseye ankò.',
      'delete_account_offline':
          'Nou pa ka jwenn HTBiz. Kont ou pa efase. Tcheke koneksyon ou epi eseye ankò.',
      'terms_agree':
          'Mwen dakò ak {terms} ak {guidelines} epi mwen li {privacy}.',
      'google_terms_notice':
          'Lè ou kontinye ak Google, ou dakò ak {terms} ak {guidelines} epi ou konfime ou li {privacy}.',
      'terms_of_use': 'Kondisyon itilizasyon yo',
      'community_guidelines': 'Règ kominote a',
      'privacy_policy': 'Politik konfidansyalite a',
      'terms_required': 'Tanpri aksepte kondisyon yo pou kreye yon kont.',
      'link_open_failed': 'Nou pa ka louvri lyen an.',
      'report_review': 'Siyale reviw la',
      'report_business': 'Siyale biznis la',
      'report_photo': 'Siyale foto a',
      'report_title': 'Ki pwoblèm nan?',
      'report_choose_reason':
          'Chwazi yon rezon. Ekip nou an egzamine chak siyalman.',
      'report_reason_spam': 'Spam oswa piblisite',
      'report_reason_fake_review': 'Fo reviw',
      'report_reason_offensive': 'Kontni ki ofansan oswa ki plen rayisman',
      'report_reason_wrong_information': 'Enfòmasyon ki pa kòrèk',
      'report_reason_not_a_real_business': 'Se pa yon vrè biznis',
      'report_reason_privacy': 'Li pataje enfòmasyon prive',
      'report_reason_harassment': 'Arasman oswa entimidasyon',
      'report_note_hint': 'Ajoute detay (si ou vle)',
      'report_submit': 'Voye siyalman an',
      'report_sent': 'Mèsi. Ekip nou an ap egzamine siyalman ou an.',
      'sign_in_to_report': 'Konekte pou siyale yon kontni',
      'block_user': 'Bloke itilizatè sa a',
      'block_user_title': 'Bloke itilizatè sa a?',
      'block_user_message':
          'Ou p ap wè reviw li yo ankò. Ou ka debloke l nan pwofil ou.',
      'block_confirm': 'Bloke',
      'user_blocked': 'Itilizatè a bloke',
      'blocked_users': 'Itilizatè ki bloke',
      'blocked_users_empty': 'Ou pa bloke pèsonn.',
      'unblock': 'Debloke',
      'user_unblocked': 'Itilizatè a debloke',
      'review_hidden_by_moderation': 'Moderasyon an kache l',
      'moderation_desk': 'Biwo moderasyon',
      'moderation_reports': 'Siyalman',
      'moderation_verifications': 'Verifikasyon',
      'moderation_no_reports': 'Pa gen siyalman k ap tann.',
      'moderation_no_verifications': 'Pa gen biznis k ap tann verifikasyon.',
      'moderation_load_failed': 'Nou pa ka chaje lis sa a.',
      'moderation_reporters': 'Moun ki siyale',
      'moderation_author_history': 'Siyalman ki te deja sanksyone pou otè sa a',
      'moderation_author': 'Otè',
      'moderation_reporter_note': 'Nòt moun ki siyale a',
      'moderation_currently_hidden': 'Kounye a li kache oswa limite',
      'moderation_target_review': 'Reviw',
      'moderation_target_business': 'Biznis',
      'moderation_target_business_image': 'Foto',
      'moderation_target_user': 'Itilizatè',
      'moderation_action_dismiss': 'Rejte siyalman an',
      'moderation_action_hide_content': 'Kache kontni an',
      'moderation_action_suspend_business': 'Sispann biznis la',
      'moderation_action_ban_user_7d': 'Entèdi otè a pou 7 jou',
      'moderation_action_ban_user_permanent': 'Entèdi otè a nèt',
      'moderation_confirm_message':
          'Sa ap fèmen tout siyalman k ap tann sou kontni sa a.',
      'moderation_note_hint': 'Nòt (si ou vle)',
      'moderation_done': 'Fini',
      'verification_owner': 'Pwopriyetè',
      'verification_submitted_on': 'Soumèt',
      'verification_open_document': 'Louvri dokiman an',
      'verification_no_document': 'Pa gen dokiman ki te voye.',
      'verification_approve': 'Apwouve',
      'verification_reject': 'Refize',
      'verification_approve_title': 'Apwouve biznis sa a?',
      'verification_reject_title': 'Refize verifikasyon sa a?',
      'verification_reject_hint': 'Rezon pwopriyetè a ap wè',
      'verification_updated': 'Verifikasyon an ajou',
      'verification_reason': 'Rezon',
      'error_account_banned': 'Kont ou sispann. Ou pa ka fè sa kounye a.',
      'error_report_own_content': 'Ou pa ka siyale pwòp kontni ou.',
      'error_report_limit':
          'Ou rive nan limit siyalman pou jounen an. Eseye ankò pita.',
    },
  };
}
