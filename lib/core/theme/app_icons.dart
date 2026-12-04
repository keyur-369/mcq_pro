import 'package:flutter/widgets.dart';

/// Every icon in the app, drawn from Phosphor Bold.
///
/// The app previously used 184 distinct stock Material rounded icons. Those
/// are the most recognisable set on Android, which is exactly why they made a
/// purpose-built study app look like a default one. Phosphor Bold has a
/// heavier, rounder stroke that suits the Nunito type and the 16-22px corner
/// radii of this design.
///
/// The glyphs come from asset/fonts/Phosphor-Bold.ttf, vendored here under the
/// MIT licence kept beside it. The phosphor_flutter package is deliberately
/// NOT a dependency: it declares "PhosphorIconData extends IconData", which no
/// longer compiles now that Flutter has made IconData a final class. Notably
/// the analyzer accepts that code and only the compiler rejects it, so the
/// breakage never surfaces as an analyzer error. Declaring the codepoints
/// directly avoids the subclass entirely and leaves nothing to break on a
/// future Flutter.
///
/// Names here are the app's own vocabulary, not Material's or Phosphor's, so a
/// future set can be swapped behind them without touching a screen. Where
/// Material drew both an "outline" and a "filled" variant of one idea, both
/// names are kept pointing at the same glyph: Phosphor treats weight as a
/// separate axis, so a second glyph would be the wrong fix.
class AppIcons {
  AppIcons._();

  static const String _family = 'PhosphorBold';

  static const IconData add = IconData(0xe3d4, fontFamily: _family);
  static const IconData addCircle = IconData(0xe3d6, fontFamily: _family);
  static const IconData addCircleOutline = IconData(
    0xe3d6,
    fontFamily: _family,
  );
  static const IconData addToDrive = IconData(0xe8f6, fontFamily: _family);
  static const IconData adminPanel = IconData(0xec34, fontFamily: _family);
  static const IconData analytics = IconData(0xe150, fontFamily: _family);
  static const IconData arrowBack = IconData(0xe058, fontFamily: _family);
  static const IconData arrowDown = IconData(0xe03e, fontFamily: _family);
  static const IconData arrowDropDown = IconData(0xe136, fontFamily: _family);
  static const IconData arrowDropUp = IconData(0xe13c, fontFamily: _family);
  static const IconData arrowForward = IconData(0xe06c, fontFamily: _family);
  static const IconData arrowOutward = IconData(0xe092, fontFamily: _family);
  static const IconData arrowUp = IconData(0xe08e, fontFamily: _family);
  static const IconData assessment = IconData(0xe150, fontFamily: _family);
  static const IconData assignmentDone = IconData(0xe198, fontFamily: _family);
  static const IconData assignmentLate = IconData(0xe4e2, fontFamily: _family);
  static const IconData assignmentLateOutline = IconData(
    0xe4e2,
    fontFamily: _family,
  );
  static const IconData assignmentOutline = IconData(
    0xe198,
    fontFamily: _family,
  );
  static const IconData atSign = IconData(0xe0ac, fontFamily: _family);
  static const IconData autoAwesome = IconData(0xe6a2, fontFamily: _family);
  static const IconData autoStories = IconData(0xe8f2, fontFamily: _family);
  static const IconData backChevron = IconData(0xe138, fontFamily: _family);
  static const IconData badge = IconData(0xe6f6, fontFamily: _family);
  static const IconData badgeOutline = IconData(0xe6f6, fontFamily: _family);
  static const IconData biotech = IconData(0xec7a, fontFamily: _family);
  static const IconData block = IconData(0xe3de, fontFamily: _family);
  static const IconData bolt = IconData(0xe2de, fontFamily: _family);
  static const IconData book = IconData(0xe0e2, fontFamily: _family);
  static const IconData brokenImage = IconData(0xe7a8, fontFamily: _family);
  static const IconData bugReport = IconData(0xe5f4, fontFamily: _family);
  static const IconData calculate = IconData(0xe538, fontFamily: _family);
  static const IconData calendarMonth = IconData(0xe10a, fontFamily: _family);
  static const IconData calendarToday = IconData(0xe10a, fontFamily: _family);
  static const IconData campaign = IconData(0xe324, fontFamily: _family);
  static const IconData cancel = IconData(0xe4f8, fontFamily: _family);
  static const IconData category = IconData(0xe464, fontFamily: _family);
  static const IconData chat = IconData(0xe168, fontFamily: _family);
  static const IconData chatOutline = IconData(0xe168, fontFamily: _family);
  static const IconData chatUnread = IconData(0xe16c, fontFamily: _family);
  static const IconData chatUnreadOutline = IconData(
    0xe16c,
    fontFamily: _family,
  );
  static const IconData check = IconData(0xe182, fontFamily: _family);
  static const IconData checkCircle = IconData(0xe184, fontFamily: _family);
  static const IconData checkCircleOutline = IconData(
    0xe184,
    fontFamily: _family,
  );
  static const IconData checklist = IconData(0xeadc, fontFamily: _family);
  static const IconData chevronRight = IconData(0xe13a, fontFamily: _family);
  static const IconData classRoom = IconData(0xe600, fontFamily: _family);
  static const IconData clear = IconData(0xe4f6, fontFamily: _family);
  static const IconData close = IconData(0xe4f6, fontFamily: _family);
  static const IconData cloudDone = IconData(0xe1b0, fontFamily: _family);
  static const IconData cloudDoneOutline = IconData(
    0xe1b0,
    fontFamily: _family,
  );
  static const IconData cloudOff = IconData(0xe1b6, fontFamily: _family);
  static const IconData cloudSync = IconData(0xe1ae, fontFamily: _family);
  static const IconData cloudUpload = IconData(0xe1ae, fontFamily: _family);
  static const IconData collections = IconData(0xe0ec, fontFamily: _family);
  static const IconData copy = IconData(0xe1ca, fontFamily: _family);
  static const IconData dateRange = IconData(0xe10a, fontFamily: _family);
  static const IconData deleteForever = IconData(0xe4a6, fontFamily: _family);
  static const IconData deleteOutline = IconData(0xe4a6, fontFamily: _family);
  static const IconData description = IconData(0xe23a, fontFamily: _family);
  static const IconData deselect = IconData(0xe69e, fontFamily: _family);
  static const IconData done = IconData(0xe182, fontFamily: _family);
  static const IconData doneAll = IconData(0xe53a, fontFamily: _family);
  static const IconData eco = IconData(0xe2da, fontFamily: _family);
  static const IconData edit = IconData(0xe3b4, fontFamily: _family);
  static const IconData editDocument = IconData(0xe34c, fontFamily: _family);
  static const IconData editNote = IconData(0xe34c, fontFamily: _family);
  static const IconData editOutline = IconData(0xe3b4, fontFamily: _family);
  static const IconData emailOutline = IconData(0xe218, fontFamily: _family);
  static const IconData error = IconData(0xe4e2, fontFamily: _family);
  static const IconData errorOutline = IconData(0xe4e2, fontFamily: _family);
  static const IconData event = IconData(0xe7b4, fontFamily: _family);
  static const IconData eventAvailable = IconData(0xe712, fontFamily: _family);
  static const IconData eventNote = IconData(0xe7b4, fontFamily: _family);
  static const IconData file = IconData(0xe230, fontFamily: _family);
  static const IconData filterList = IconData(0xe266, fontFamily: _family);
  static const IconData filterOff = IconData(0xe26c, fontFamily: _family);
  static const IconData flashOn = IconData(0xe2de, fontFamily: _family);
  static const IconData folderOpen = IconData(0xe256, fontFamily: _family);
  static const IconData forumOutline = IconData(0xe17e, fontFamily: _family);
  static const IconData forwardChevron = IconData(0xe13a, fontFamily: _family);
  static const IconData gridView = IconData(0xe464, fontFamily: _family);
  static const IconData groups = IconData(0xe68e, fontFamily: _family);
  static const IconData groupsOutline = IconData(0xe68e, fontFamily: _family);
  static const IconData historyEdu = IconData(0xeb7a, fontFamily: _family);
  static const IconData home = IconData(0xe2c2, fontFamily: _family);
  static const IconData hourglass = IconData(0xe2b4, fontFamily: _family);
  static const IconData image = IconData(0xe2ca, fontFamily: _family);
  static const IconData infoOutline = IconData(0xe2ce, fontFamily: _family);
  static const IconData institution = IconData(0xe0b4, fontFamily: _family);
  static const IconData institutionOutline = IconData(
    0xe0b4,
    fontFamily: _family,
  );
  static const IconData key = IconData(0xe2d6, fontFamily: _family);
  static const IconData labelOutline = IconData(0xe478, fontFamily: _family);
  static const IconData language = IconData(0xe288, fontFamily: _family);
  static const IconData lightbulb = IconData(0xe2dc, fontFamily: _family);
  static const IconData lightbulbOutline = IconData(
    0xe2dc,
    fontFamily: _family,
  );
  static const IconData link = IconData(0xe2e2, fontFamily: _family);
  static const IconData lockClock = IconData(0xe2fe, fontFamily: _family);
  static const IconData lockOutline = IconData(0xe2fa, fontFamily: _family);
  static const IconData lockReset = IconData(0xe300, fontFamily: _family);
  static const IconData logout = IconData(0xe42a, fontFamily: _family);
  static const IconData mailOutline = IconData(0xe218, fontFamily: _family);
  static const IconData mailRead = IconData(0xe21a, fontFamily: _family);
  static const IconData meetingRoom = IconData(0xe61c, fontFamily: _family);
  static const IconData menuBook = IconData(0xe0e6, fontFamily: _family);
  static const IconData moreVert = IconData(0xe208, fontFamily: _family);
  static const IconData notes = IconData(0xe348, fontFamily: _family);
  static const IconData numbers = IconData(0xe2a2, fontFamily: _family);
  static const IconData openInNew = IconData(0xe5de, fontFamily: _family);
  static const IconData paste = IconData(0xe198, fontFamily: _family);
  static const IconData pdf = IconData(0xe702, fontFamily: _family);
  static const IconData pending = IconData(0xed2c, fontFamily: _family);
  static const IconData pendingActions = IconData(0xed2c, fontFamily: _family);
  static const IconData peopleAlt = IconData(0xe4d6, fontFamily: _family);
  static const IconData peopleOutline = IconData(0xe4d6, fontFamily: _family);
  static const IconData person = IconData(0xe4c2, fontFamily: _family);
  static const IconData personAdd = IconData(0xe4d0, fontFamily: _family);
  static const IconData personAddAlt = IconData(0xe4d0, fontFamily: _family);
  static const IconData personOutline = IconData(0xe4c2, fontFamily: _family);
  static const IconData personPin = IconData(0xe4c4, fontFamily: _family);
  static const IconData personSearch = IconData(0xe6fc, fontFamily: _family);
  static const IconData photoLibrary = IconData(0xe836, fontFamily: _family);
  static const IconData pin = IconData(0xe3e2, fontFamily: _family);
  static const IconData playArrow = IconData(0xe3d0, fontFamily: _family);
  static const IconData playCircleFill = IconData(0xe3d2, fontFamily: _family);
  static const IconData playCircleOutline = IconData(
    0xe3d2,
    fontFamily: _family,
  );
  static const IconData premium = IconData(0xe320, fontFamily: _family);
  static const IconData psychology = IconData(0xe74e, fontFamily: _family);
  static const IconData quiz = IconData(0xe742, fontFamily: _family);
  static const IconData quizOutline = IconData(0xe742, fontFamily: _family);
  static const IconData radioUnchecked = IconData(0xe18a, fontFamily: _family);
  static const IconData refresh = IconData(0xe036, fontFamily: _family);
  static const IconData removeCircle = IconData(0xe32c, fontFamily: _family);
  static const IconData rocketLaunch = IconData(0xe3fe, fontFamily: _family);
  static const IconData save = IconData(0xe248, fontFamily: _family);
  static const IconData saveOutline = IconData(0xe248, fontFamily: _family);
  static const IconData schedule = IconData(0xe19a, fontFamily: _family);
  static const IconData scheduleSend = IconData(0xe398, fontFamily: _family);
  static const IconData school = IconData(0xe62c, fontFamily: _family);
  static const IconData schoolOutline = IconData(0xe62c, fontFamily: _family);
  static const IconData science = IconData(0xe79e, fontFamily: _family);
  static const IconData scienceOutline = IconData(0xe79e, fontFamily: _family);
  static const IconData search = IconData(0xe30c, fontFamily: _family);
  static const IconData searchOff = IconData(0xe30e, fontFamily: _family);
  static const IconData searchPlain = IconData(0xe30c, fontFamily: _family);
  static const IconData security = IconData(0xe40c, fontFamily: _family);
  static const IconData selectAll = IconData(0xe746, fontFamily: _family);
  static const IconData send = IconData(0xe396, fontFamily: _family);
  static const IconData settings = IconData(0xe270, fontFamily: _family);
  static const IconData share = IconData(0xe408, fontFamily: _family);
  static const IconData shieldOutline = IconData(0xe40a, fontFamily: _family);
  static const IconData showChart = IconData(0xe154, fontFamily: _family);
  static const IconData shuffle = IconData(0xe422, fontFamily: _family);
  static const IconData signalBars = IconData(0xe144, fontFamily: _family);
  static const IconData slideshow = IconData(0xe654, fontFamily: _family);
  static const IconData sportsScore = IconData(0xea38, fontFamily: _family);
  static const IconData swapHoriz = IconData(0xe0a0, fontFamily: _family);
  static const IconData sync = IconData(0xe094, fontFamily: _family);
  static const IconData tableChart = IconData(0xe476, fontFamily: _family);
  static const IconData tag = IconData(0xe2a2, fontFamily: _family);
  static const IconData taskAlt = IconData(0xe184, fontFamily: _family);
  static const IconData thumbUp = IconData(0xe48e, fontFamily: _family);
  static const IconData timer = IconData(0xe492, fontFamily: _family);
  static const IconData timerOutline = IconData(0xe492, fontFamily: _family);
  static const IconData title = IconData(0xe48a, fontFamily: _family);
  static const IconData toggleOn = IconData(0xe676, fontFamily: _family);
  static const IconData topic = IconData(0xe256, fontFamily: _family);
  static const IconData touchApp = IconData(0xec90, fontFamily: _family);
  static const IconData translate = IconData(0xe4a2, fontFamily: _family);
  static const IconData trendingUp = IconData(0xe4ae, fontFamily: _family);
  static const IconData trophy = IconData(0xe67e, fontFamily: _family);
  static const IconData tune = IconData(0xe434, fontFamily: _family);
  static const IconData unfoldLess = IconData(0xe532, fontFamily: _family);
  static const IconData unfoldMore = IconData(0xe140, fontFamily: _family);
  static const IconData uploadFile = IconData(0xe4c0, fontFamily: _family);
  static const IconData verified = IconData(0xe606, fontFamily: _family);
  static const IconData verifiedUser = IconData(0xe40c, fontFamily: _family);
  static const IconData verifiedUserOutline = IconData(
    0xe40c,
    fontFamily: _family,
  );
  static const IconData videoFile = IconData(0xea22, fontFamily: _family);
  static const IconData videoLibrary = IconData(0xe4da, fontFamily: _family);
  static const IconData videoLibraryOutline = IconData(
    0xe4da,
    fontFamily: _family,
  );
  static const IconData visibility = IconData(0xe220, fontFamily: _family);
  static const IconData visibilityOff = IconData(0xe224, fontFamily: _family);
  static const IconData vpnKey = IconData(0xe2d6, fontFamily: _family);
  static const IconData warning = IconData(0xe4e0, fontFamily: _family);
}
