/// Standard 604-page Madani Mushaf data for Quran Khatmah tracking.
const int kQuranTotalPages = 604;

class SurahStart {
  const SurahStart(this.number, this.nameAr, this.startPage);

  final int number;
  final String nameAr;
  final int startPage;
}

const List<int> kJuzStartPages = [
  1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
  201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
  402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
];

const List<SurahStart> kSurahStarts = [
  SurahStart(1, 'الفاتحة', 1),
  SurahStart(2, 'البقرة', 2),
  SurahStart(3, 'آل عمران', 50),
  SurahStart(4, 'النساء', 77),
  SurahStart(5, 'المائدة', 106),
  SurahStart(6, 'الأنعام', 128),
  SurahStart(7, 'الأعراف', 151),
  SurahStart(8, 'الأنفال', 177),
  SurahStart(9, 'التوبة', 187),
  SurahStart(10, 'يونس', 208),
  SurahStart(11, 'هود', 221),
  SurahStart(12, 'يوسف', 235),
  SurahStart(13, 'الرعد', 249),
  SurahStart(14, 'إبراهيم', 255),
  SurahStart(15, 'الحجر', 262),
  SurahStart(16, 'النحل', 267),
  SurahStart(17, 'الإسراء', 282),
  SurahStart(18, 'الكهف', 293),
  SurahStart(19, 'مريم', 305),
  SurahStart(20, 'طه', 312),
  SurahStart(21, 'الأنبياء', 322),
  SurahStart(22, 'الحج', 332),
  SurahStart(23, 'المؤمنون', 342),
  SurahStart(24, 'النور', 350),
  SurahStart(25, 'الفرقان', 359),
  SurahStart(26, 'الشعراء', 367),
  SurahStart(27, 'النمل', 377),
  SurahStart(28, 'القصص', 385),
  SurahStart(29, 'العنكبوت', 396),
  SurahStart(30, 'الروم', 404),
  SurahStart(31, 'لقمان', 411),
  SurahStart(32, 'السجدة', 415),
  SurahStart(33, 'الأحزاب', 418),
  SurahStart(34, 'سبأ', 428),
  SurahStart(35, 'فاطر', 434),
  SurahStart(36, 'يس', 440),
  SurahStart(37, 'الصافات', 446),
  SurahStart(38, 'ص', 453),
  SurahStart(39, 'الزمر', 458),
  SurahStart(40, 'غافر', 467),
  SurahStart(41, 'فصلت', 477),
  SurahStart(42, 'الشورى', 483),
  SurahStart(43, 'الزخرف', 489),
  SurahStart(44, 'الدخان', 496),
  SurahStart(45, 'الجاثية', 499),
  SurahStart(46, 'الأحقاف', 502),
  SurahStart(47, 'محمد', 507),
  SurahStart(48, 'الفتح', 511),
  SurahStart(49, 'الحجرات', 515),
  SurahStart(50, 'ق', 518),
  SurahStart(51, 'الذاريات', 520),
  SurahStart(52, 'الطور', 523),
  SurahStart(53, 'النجم', 526),
  SurahStart(54, 'القمر', 528),
  SurahStart(55, 'الرحمن', 531),
  SurahStart(56, 'الواقعة', 534),
  SurahStart(57, 'الحديد', 537),
  SurahStart(58, 'المجادلة', 542),
  SurahStart(59, 'الحشر', 545),
  SurahStart(60, 'الممتحنة', 549),
  SurahStart(61, 'الصف', 551),
  SurahStart(62, 'الجمعة', 553),
  SurahStart(63, 'المنافقون', 554),
  SurahStart(64, 'التغابن', 556),
  SurahStart(65, 'الطلاق', 558),
  SurahStart(66, 'التحريم', 560),
  SurahStart(67, 'الملك', 562),
  SurahStart(68, 'القلم', 564),
  SurahStart(69, 'الحاقة', 566),
  SurahStart(70, 'المعارج', 568),
  SurahStart(71, 'نوح', 570),
  SurahStart(72, 'الجن', 572),
  SurahStart(73, 'المزمل', 574),
  SurahStart(74, 'المدثر', 575),
  SurahStart(75, 'القيامة', 577),
  SurahStart(76, 'الإنسان', 578),
  SurahStart(77, 'المرسلات', 580),
  SurahStart(78, 'النبأ', 582),
  SurahStart(79, 'النازعات', 583),
  SurahStart(80, 'عبس', 585),
  SurahStart(81, 'التكوير', 586),
  SurahStart(82, 'الانفطار', 587),
  SurahStart(83, 'المطففين', 587),
  SurahStart(84, 'الانشقاق', 589),
  SurahStart(85, 'البروج', 590),
  SurahStart(86, 'الطارق', 591),
  SurahStart(87, 'الأعلى', 591),
  SurahStart(88, 'الغاشية', 592),
  SurahStart(89, 'الفجر', 593),
  SurahStart(90, 'البلد', 594),
  SurahStart(91, 'الشمس', 595),
  SurahStart(92, 'الليل', 595),
  SurahStart(93, 'الضحى', 596),
  SurahStart(94, 'الشرح', 596),
  SurahStart(95, 'التين', 597),
  SurahStart(96, 'العلق', 597),
  SurahStart(97, 'القدر', 598),
  SurahStart(98, 'البينة', 598),
  SurahStart(99, 'الزلزلة', 599),
  SurahStart(100, 'العاديات', 599),
  SurahStart(101, 'القارعة', 600),
  SurahStart(102, 'التكاثر', 600),
  SurahStart(103, 'العصر', 601),
  SurahStart(104, 'الهمزة', 601),
  SurahStart(105, 'الفيل', 601),
  SurahStart(106, 'قريش', 602),
  SurahStart(107, 'الماعون', 602),
  SurahStart(108, 'الكوثر', 602),
  SurahStart(109, 'الكافرون', 603),
  SurahStart(110, 'النصر', 603),
  SurahStart(111, 'المسد', 603),
  SurahStart(112, 'الإخلاص', 604),
  SurahStart(113, 'الفلق', 604),
  SurahStart(114, 'الناس', 604),
];

int juzForPage(int page) {
  final p = page.clamp(1, kQuranTotalPages);
  for (var i = kJuzStartPages.length - 1; i >= 0; i--) {
    if (p >= kJuzStartPages[i]) return i + 1;
  }
  return 1;
}

SurahStart surahForPage(int page) {
  final p = page.clamp(1, kQuranTotalPages);
  for (var i = kSurahStarts.length - 1; i >= 0; i--) {
    if (p >= kSurahStarts[i].startPage) return kSurahStarts[i];
  }
  return kSurahStarts.first;
}
