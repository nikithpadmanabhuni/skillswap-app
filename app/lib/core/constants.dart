/// Product constants — mirror of the web app's `data/constants.ts`.
library;

const String kCampus = 'Northgate University';
const String kSiteUrl = 'https://skillswap-campus-e41d7.web.app';
const String kPrivacyUrl = '$kSiteUrl/privacy';
const String kDownloadUrl = '$kSiteUrl/download';
const String kAppName = 'SkillSwap Campus';
const String kDeveloperName = 'Nikith Padmanabhuni';
const String kCreditLine = 'made by nikith padmanabhuni';
const String kSupportEmail = 'hjkg67773@gmail.com';

/// Badge unlock thresholds (web spec 2.4).
const int kMasterTutorHours = 10;
const double kFiveStarRating = 4.8;
const int kMultiDisciplineCategories = 2;

/// Skill categories — same keys as the web app.
const List<String> kSkillCategories = [
  'tech',
  'music',
  'arts',
  'cooking',
  'languages',
  'fitness',
  'academics',
];

const Map<String, String> kCategoryLabels = {
  'tech': 'Coding & Tech',
  'music': 'Music & Instruments',
  'arts': 'Design & Visual Arts',
  'cooking': 'Culinary & Cooking',
  'languages': 'Languages',
  'fitness': 'Fitness & Wellness',
  'academics': 'Academics & Tutoring',
};

const List<String> kSkillLevels = ['beginner', 'intermediate', 'expert'];

const Map<String, String> kLevelLabels = {
  'beginner': 'Beginner',
  'intermediate': 'Intermediate',
  'expert': 'Expert',
};

const Map<String, String> kStatusLabels = {
  'pending': 'Pending approval',
  'accepted': 'Accepted',
  'scheduled': 'Scheduled',
  'completed': 'Completed',
  'reviewed': 'Reviewed',
  'declined': 'Declined',
};

/// ISO-8601 UTC timestamp — the same format the web app writes.
String nowIso() => DateTime.now().toUtc().toIso8601String();

double round1(num n) => (n * 10).round() / 10;
