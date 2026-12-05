import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'IPTV Player'**
  String get brand;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get live;

  /// No description provided for @movies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get movies;

  /// No description provided for @series.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get series;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @accessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibility;

  /// No description provided for @playlists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @noSynopsis.
  ///
  /// In en, this message translates to:
  /// **'No synopsis available.'**
  String get noSynopsis;

  /// No description provided for @noEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes available for this series.'**
  String get noEpisodes;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Movies and series you add to Favorites appear here.'**
  String get favoritesEmptyHint;

  /// No description provided for @moreInfo.
  ///
  /// In en, this message translates to:
  /// **'More Info'**
  String get moreInfo;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @synopsis.
  ///
  /// In en, this message translates to:
  /// **'Synopsis'**
  String get synopsis;

  /// No description provided for @episodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get episodes;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @highContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get highContrast;

  /// No description provided for @reduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reduceMotion;

  /// No description provided for @highLegibilityFont.
  ///
  /// In en, this message translates to:
  /// **'High-legibility font'**
  String get highLegibilityFont;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @sizeDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get sizeDefault;

  /// No description provided for @sizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get sizeLarge;

  /// No description provided for @sizeLarger.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get sizeLarger;

  /// No description provided for @captionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get captionsLabel;

  /// No description provided for @complianceNote.
  ///
  /// In en, this message translates to:
  /// **'IPTV Player hosts no content. All channels and media come from playlists you provide.'**
  String get complianceNote;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your playlists. Your content. Beautifully organized.'**
  String get tagline;

  /// No description provided for @addPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add playlist'**
  String get addPlaylist;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @playlistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist Name'**
  String get playlistName;

  /// No description provided for @m3uUrl.
  ///
  /// In en, this message translates to:
  /// **'Playlist URL'**
  String get m3uUrl;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @tabUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get tabUpload;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @resultsLabel.
  ///
  /// In en, this message translates to:
  /// **'results'**
  String get resultsLabel;

  /// No description provided for @channels.
  ///
  /// In en, this message translates to:
  /// **'channels'**
  String get channels;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @playbackFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the stream. Check your connection and try again.'**
  String get playbackFailedNetwork;

  /// No description provided for @playbackFailedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This stream is no longer available from the provider.'**
  String get playbackFailedUnavailable;

  /// No description provided for @playbackFailedRefused.
  ///
  /// In en, this message translates to:
  /// **'The provider refused this stream. Your subscription may not cover it, or too many devices are connected.'**
  String get playbackFailedRefused;

  /// No description provided for @playbackFailedTimeout.
  ///
  /// In en, this message translates to:
  /// **'The stream did not respond in time.'**
  String get playbackFailedTimeout;

  /// No description provided for @playbackFailedUnknown.
  ///
  /// In en, this message translates to:
  /// **'This stream could not be played.'**
  String get playbackFailedUnknown;

  /// No description provided for @playbackFailedStuck.
  ///
  /// In en, this message translates to:
  /// **'The TV\'s video decoder stopped responding. Try again; if the picture stays black, restart the app.'**
  String get playbackFailedStuck;

  /// No description provided for @cast.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get cast;

  /// No description provided for @director.
  ///
  /// In en, this message translates to:
  /// **'Director'**
  String get director;

  /// No description provided for @genre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get genre;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @recentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently Viewed'**
  String get recentlyViewed;

  /// No description provided for @allCategory.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategory;

  /// No description provided for @otherCategory.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherCategory;

  /// No description provided for @noChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels'**
  String get noChannels;

  /// No description provided for @noContentYet.
  ///
  /// In en, this message translates to:
  /// **'No content yet'**
  String get noContentYet;

  /// No description provided for @setUpPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Set up a playlist'**
  String get setUpPlaylist;

  /// No description provided for @noItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No items found'**
  String get noItemsFound;

  /// No description provided for @jumpToLetter.
  ///
  /// In en, this message translates to:
  /// **'Jump to letter'**
  String get jumpToLetter;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @seasonNumber.
  ///
  /// In en, this message translates to:
  /// **'Season {number}'**
  String seasonNumber(int number);

  /// No description provided for @playEpisode.
  ///
  /// In en, this message translates to:
  /// **'Play episode {number}: {title}'**
  String playEpisode(int number, String title);

  /// No description provided for @playSeasonEpisode.
  ///
  /// In en, this message translates to:
  /// **'Play S{season}E{episode}'**
  String playSeasonEpisode(int season, int episode);

  /// Series Play button once every episode was watched; starts over from the first episode.
  ///
  /// In en, this message translates to:
  /// **'Watch again'**
  String get watchAgain;

  /// No description provided for @resumeSeasonEpisode.
  ///
  /// In en, this message translates to:
  /// **'Resume S{season}E{episode}'**
  String resumeSeasonEpisode(int season, int episode);

  /// No description provided for @skipBackward.
  ///
  /// In en, this message translates to:
  /// **'Skip back 10 seconds'**
  String get skipBackward;

  /// No description provided for @skipForward.
  ///
  /// In en, this message translates to:
  /// **'Skip forward 10 seconds'**
  String get skipForward;

  /// No description provided for @audioTrack.
  ///
  /// In en, this message translates to:
  /// **'Audio track'**
  String get audioTrack;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @troubleshooting.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting'**
  String get troubleshooting;

  /// No description provided for @viewLogs.
  ///
  /// In en, this message translates to:
  /// **'View logs'**
  String get viewLogs;

  /// No description provided for @importErrorRefused.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. If the address starts with https://, try http:// instead — many providers do not support HTTPS.'**
  String get importErrorRefused;

  /// No description provided for @importErrorDns.
  ///
  /// In en, this message translates to:
  /// **'Could not find that server. Check the address for a typo.'**
  String get importErrorDns;

  /// No description provided for @importErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Check your connection and try again.'**
  String get importErrorTimeout;

  /// No description provided for @importErrorCredentials.
  ///
  /// In en, this message translates to:
  /// **'The server rejected your username or password.'**
  String get importErrorCredentials;

  /// No description provided for @importErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not import the playlist.'**
  String get importErrorUnknown;

  /// No description provided for @importErrorDetails.
  ///
  /// In en, this message translates to:
  /// **'Details are in Settings → View logs.'**
  String get importErrorDetails;

  /// No description provided for @watched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get watched;

  /// Time remaining in a partly watched item, e.g. '38m left'.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft(String time);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String durationMinutes(int minutes);

  /// Heading over the categories the user opened most recently, in the category sidebar.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentGroups;

  /// Under the spinner while playback waits after a stall until enough video is loaded ahead.
  ///
  /// In en, this message translates to:
  /// **'Loading ahead {loaded} / {target} s'**
  String loadingAhead(int loaded, int target);

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// No description provided for @subtitlesOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get subtitlesOff;

  /// No description provided for @trackNumber.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String trackNumber(int number);

  /// No description provided for @subtitlesWhenAvailable.
  ///
  /// In en, this message translates to:
  /// **'Show subtitles when a video has them'**
  String get subtitlesWhenAvailable;

  /// No description provided for @continueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue Watching'**
  String get continueWatching;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @liveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveBadge;

  /// No description provided for @itemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available.'**
  String get itemUnavailable;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @removeFromContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Remove from Continue Watching'**
  String get removeFromContinueWatching;

  /// No description provided for @playlistActions.
  ///
  /// In en, this message translates to:
  /// **'Playlist options'**
  String get playlistActions;

  /// No description provided for @refreshNow.
  ///
  /// In en, this message translates to:
  /// **'Refresh now'**
  String get refreshNow;

  /// No description provided for @deletePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get deletePlaylist;

  /// No description provided for @deletePlaylistTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deletePlaylistTitle(String name);

  /// No description provided for @deletePlaylistBody.
  ///
  /// In en, this message translates to:
  /// **'Its channels, movies, series, progress and favorites are removed from this device.'**
  String get deletePlaylistBody;

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get updating;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update. Check the connection and try again.'**
  String get updateFailed;

  /// No description provided for @typeXtream.
  ///
  /// In en, this message translates to:
  /// **'Xtream Codes'**
  String get typeXtream;

  /// No description provided for @typeM3u.
  ///
  /// In en, this message translates to:
  /// **'M3U playlist'**
  String get typeM3u;

  /// No description provided for @typeUpload.
  ///
  /// In en, this message translates to:
  /// **'Uploaded file'**
  String get typeUpload;

  /// Movie Play button when partly watched, e.g. 'Resume · 38m left'.
  ///
  /// In en, this message translates to:
  /// **'Resume · {time}'**
  String resumeWithTimeLeft(String time);

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
