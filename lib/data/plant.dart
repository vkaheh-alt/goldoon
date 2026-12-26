import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../util/lux_math.dart';

/// سطح نور منبع: LOW, MEDIUM, HIGH, DIRECT
/// آفتاب مستقیم: NONE, SOME, FULL
/// سمیت برای حیوانات: TOXIC, NON_TOXIC, UNKNOWN
/// قاعده‌ی آب‌دهی: MOIST (همیشه مرطوب)، TOP_DRY (سطح خاک خشک)، MOSTLY_DRY (بیشتر خاک خشک)، CUSTOM (فاصله از منبع)

class PlantProblem {
  final String symptom, cause, fix;
  PlantProblem(this.symptom, this.cause, this.fix);
}

class PlantSource {
  final String title, url;
  const PlantSource(this.title, this.url);
}

class Plant {
  final String id, scientificName, nameFa, family;
  final List<String> aliasesFa;

  /// نام‌های علمی دیگر (مترادف/قدیمی) برای تطبیق نتیجه‌ی شناسایی
  final List<String> synonyms;
  final String lightLevel, directSun, directSunFa;
  final int luxMin, luxTargetMin, luxTargetMax;
  final String waterClass, waterRuleFa;
  final int waterDaysSummer, waterDaysWinter;
  final int? tempMinC;
  final String tempNoteFa;
  final String? humidity, soilFa, fertilizerFa, propagationFa;
  final String petToxicity, petToxicityNoteFa;
  final int? difficulty;
  final List<String> tags;
  final String descriptionFa;
  final List<PlantProblem> problems;
  final List<PlantSource> sources;

  /// گیاه‌های تازه‌ی دانشنامه تا وقتی متخصص تأییدشان نکرده «در انتظار تأیید» نشان داده می‌شوند
  final bool pendingReview;

  /// زون سرمایی USDA به نیم‌زون (9a = ۹٫۰، 9b = ۹٫۵)؛ null یعنی منبع معتبری نبود
  final double? zoneMin, zoneMax;
  final PlantSource? zoneSource;

  /// منبع فقط جنس یا گونه‌ی نزدیک را داشت
  final bool zoneApprox;

  Plant.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        scientificName = j['scientificName'] as String,
        nameFa = j['nameFa'] as String,
        family = (j['family'] as String?) ?? '',
        aliasesFa = ((j['aliasesFa'] as List?) ?? const []).cast<String>(),
        synonyms = ((j['synonyms'] as List?) ?? const []).cast<String>(),
        lightLevel = j['lightLevel'] as String,
        directSun = (j['directSun'] as String?) ?? 'NONE',
        directSunFa = (j['directSunFa'] as String?) ?? '',
        luxMin = (j['luxMin'] as num).toInt(),
        luxTargetMin = (j['luxTargetMin'] as num).toInt(),
        luxTargetMax = (j['luxTargetMax'] as num).toInt(),
        waterClass = (j['waterClass'] as String?) ?? 'TOP_DRY',
        waterRuleFa = (j['waterRuleFa'] as String?) ?? '',
        waterDaysSummer = (j['waterDaysSummer'] as num).toInt(),
        waterDaysWinter = (j['waterDaysWinter'] as num).toInt(),
        tempMinC = (j['tempMinC'] as num?)?.toInt(),
        tempNoteFa = (j['tempNoteFa'] as String?) ?? '',
        humidity = j['humidity'] as String?,
        soilFa = j['soilFa'] as String?,
        fertilizerFa = j['fertilizerFa'] as String?,
        propagationFa = j['propagationFa'] as String?,
        petToxicity = (j['petToxicity'] as String?) ?? 'UNKNOWN',
        petToxicityNoteFa = (j['petToxicityNoteFa'] as String?) ?? '',
        difficulty = (j['difficulty'] as num?)?.toInt(),
        tags = ((j['tags'] as List?) ?? const []).cast<String>(),
        descriptionFa = (j['descriptionFa'] as String?) ?? '',
        pendingReview = j['reviewed'] == false,
        zoneMin = (j['zoneMin'] as num?)?.toDouble(),
        zoneMax = (j['zoneMax'] as num?)?.toDouble(),
        zoneSource = j['zoneSource'] == null ? null : PlantSource(j['zoneSource']['title'] as String, j['zoneSource']['url'] as String),
        zoneApprox = j['zoneApprox'] == true,
        problems = ((j['problems'] as List?) ?? const [])
            .map((e) => PlantProblem(e['symptomFa'] as String, e['causeFa'] as String, e['fixFa'] as String))
            .toList(),
        sources = ((j['sources'] as List?) ?? const [])
            // منابع فارسیِ داخلی در فایل داده برای پیگیری می‌مانند ولی در اپ نشان داده نمی‌شوند
            .where((e) => !(e['url'] as String).contains('rezvangol'))
            .map((e) => PlantSource(e['title'] as String, e['url'] as String))
            .toList();

  bool get toxicPets => petToxicity == 'TOXIC';
  LuxTarget get target => LuxTarget(luxTargetMin, luxTargetMax);

  String get lightFa => switch (lightLevel) {
        'LOW' => 'نور کم',
        'MEDIUM' => 'نور متوسط',
        'HIGH' => 'نور زیاد',
        _ => 'آفتاب مستقیم',
      };

  String get waterShortFa => switch (waterClass) {
        'MOIST' => 'خاک مرطوب بماند',
        'TOP_DRY' => 'سطح خاک خشک شد',
        'MOSTLY_DRY' => 'بیشتر خاک خشک شد',
        _ => 'طبق راهنما',
      };

  String get toxicityFa => switch (petToxicity) {
        'TOXIC' => 'سمی برای حیوانات',
        'NON_TOXIC' => 'ایمن برای حیوانات',
        _ => 'سمیت نامشخص',
      };

  String? get humidityFa => switch (humidity) {
        'LOW' => 'کم',
        'MEDIUM' => 'متوسط',
        'HIGH' => 'زیاد',
        _ => null,
      };

  String? get difficultyFa => switch (difficulty) {
        1 => 'آسان',
        2 => 'متوسط',
        3 => 'حرفه‌ای',
        _ => null,
      };

  /// فاصله‌ی پیشنهادی آب‌دهی بر اساس فصل (آبان تا بهمن ≈ زمستان)
  int suggestedInterval() {
    final m = DateTime.now().month;
    final winter = m == 11 || m == 12 || m == 1 || m == 2;
    return winter ? waterDaysWinter : waterDaysSummer;
  }
}

/// نتیجه‌ی تطبیق؛ exact=false یعنی فقط جنس یکی است (گونه‌ی دقیق در دانشنامه نیست)
class PlantMatch {
  final Plant plant;
  final bool exact;
  PlantMatch(this.plant, {required this.exact});
}

class PhotoCredit {
  final String page, license, artist;
  PhotoCredit(this.page, this.license, this.artist);
}

/// دانشنامه: از assets/plants.json خوانده می‌شود و کاملاً آفلاین است.
class PlantRepository {
  List<Plant> _all = const [];
  Map<String, PhotoCredit> _credits = const {};

  List<Plant> get all => _all;

  Future<void> load() async {
    final text = await rootBundle.loadString('assets/plants.json');
    final data = jsonDecode(text) as Map<String, dynamic>;
    _all = (data['plants'] as List).map((e) => Plant.fromJson(e as Map<String, dynamic>)).toList()
      ..sort((a, b) => a.nameFa.compareTo(b.nameFa));
    try {
      final c = jsonDecode(await rootBundle.loadString('assets/photo_credits.json')) as Map<String, dynamic>;
      _credits = c.map((k, v) => MapEntry(k, PhotoCredit((v['page'] ?? '') as String, (v['license'] ?? '') as String, (v['artist'] ?? '') as String)));
    } catch (_) {
      _credits = const {};
    }
  }

  Plant? byId(String? id) {
    if (id == null) return null;
    for (final p in _all) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool hasPhoto(String? id) => id != null && _credits.containsKey(id);
  PhotoCredit? credit(String id) => _credits[id];
  static String photoAsset(String id) => 'assets/photos/$id.jpg';

  /// گیاه‌هایی که تصویر بدون زمینه (استودیویی) دارند؛ با اضافه شدن تصویر تازه این فهرست هم به‌روز می‌شود
  static const cutouts = {
    'abutilon',
    'acalypha-hispida',
    'adenium-obesum',
    'adiantum-capillus-veneris',
    'aechmea-fasciata',
    'aeonium',
    'aeschynanthus-radicans',
    'agave-americana',
    'agave-attenuata',
    'aglaonema',
    'allamanda-cathartica',
    'alocasia-amazonica',
    'alocasia-macrorrhizos',
    'alocasia-zebrina',
    'aloe-vera',
    'aloysia-citrodora',
    'ananas-comosus',
    'anthurium-andraeanum',
    'antirrhinum-majus',
    'aphelandra-squarrosa',
    'araucaria-heterophylla',
    'ardisia-crenata',
    'asparagus-densiflorus',
    'asparagus-setaceus',
    'aspidistra-elatior',
    'asplenium-nidus',
    'astrophytum',
    'beaucarnea-recurvata',
    'begonia',
    'begonia-cane',
    'begonia-rex',
    'billbergia-nutans',
    'bougainvillea',
    'buxus-sempervirens',
    'caladium-bicolor',
    'calathea',
    'calceolaria',
    'calendula-officinalis',
    'callisia-repens',
    'camellia-japonica',
    'campsis-radicans',
    'capsicum-annuum',
    'caryota-mitis',
    'catharanthus-roseus',
    'cattleya',
    'celosia-argentea',
    'cephalocereus-senilis',
    'cereus',
    'ceropegia-woodii',
    'chamaedorea-elegans',
    'chamaedorea-seifrizii',
    'chamaerops-humilis',
    'chlorophytum-comosum',
    'chrysanthemum-morifolium',
    'cissus-rhombifolia',
    'citrus-japonica',
    'citrus-limon',
    'clivia-miniata',
    'codiaeum-variegatum',
    'coffea-arabica',
    'coleus-scutellarioides',
    'colocasia-esculenta',
    'cordyline-fruticosa',
    'crassula-ovata',
    'crassula-perforata',
    'cryptanthus',
    'ctenanthe-burle-marxii',
    'ctenanthe-oppenheimiana',
    'curio-radicans',
    'curio-rowleyanus',
    'cycas-revoluta',
    'cyclamen-persicum',
    'cymbidium',
    'cyperus-alternifolius',
    'cyrtomium-falcatum',
    'davallia',
    'dendrobium',
    'dianthus',
    'dieffenbachia',
    'dionaea-muscipula',
    'dracaena-angolensis',
    'dracaena-fragrans',
    'dracaena-fragrans-compacta',
    'dracaena-marginata',
    'dracaena-reflexa',
    'dracaena-sanderiana',
    'dracaena-trifasciata',
    'dypsis-lutescens',
    'echeveria',
    'echinocactus-grusonii',
    'echinopsis',
    'epiphyllum',
    'epipremnum-aureum',
    'euonymus-japonicus',
    'euphorbia-lactea',
    'euphorbia-milii',
    'euphorbia-pulcherrima',
    'euphorbia-tirucalli',
    'euphorbia-tithymaloides',
    'euphorbia-trigona-rubra',
    'exacum-affine',
    'fatsia-japonica',
    'ficus-benghalensis',
    'ficus-benjamina',
    'ficus-binnendijkii-alii',
    'ficus-elastica',
    'ficus-lyrata',
    'ficus-maclellandii',
    'ficus-microcarpa',
    'ficus-natalensis',
    'ficus-pumila',
    'fittonia',
    'fuchsia',
    'gardenia-jasminoides',
    'gasteria',
    'gazania',
    'gerbera-jamesonii',
    'goeppertia-crocata',
    'goeppertia-lancifolia',
    'goeppertia-makoyana',
    'goeppertia-orbifolia',
    'goeppertia-ornata',
    'goeppertia-roseopicta',
    'goeppertia-rufibarba',
    'goeppertia-zebrina',
    'graptopetalum-paraguayense',
    'guzmania-lingulata',
    'gymnocalycium-mihanovichii',
    'gynura-aurantiaca',
    'haworthia-cooperi',
    'haworthiopsis-attenuata',
    'hedera-helix',
    'hibiscus-rosa-sinensis',
    'hippeastrum',
    'howea-forsteriana',
    'hoya-carnosa',
    'hoya-kerrii',
    'hyacinthus-orientalis',
    'hydrangea-macrophylla',
    'hypoestes-phyllostachya',
    'impatiens-walleriana',
    'ipomoea-batatas',
    'ipomoea-purpurea',
    'jasminum-nudiflorum',
    'jasminum-officinale',
    'jasminum-sambac',
    'kalanchoe-blossfeldiana',
    'kalanchoe-daigremontiana',
    'kalanchoe-thyrsiflora',
    'kalanchoe-tomentosa',
    'lantana-camara',
    'laurus-nobilis',
    'lavandula-angustifolia',
    'lilium',
    'lithops',
    'livistona-chinensis',
    'lobularia-maritima',
    'lonicera-japonica',
    'mammillaria',
    'mandevilla',
    'maranta-leuconeura',
    'matthiola-incana',
    'mentha',
    'mimosa-pudica',
    'mirabilis-jalapa',
    'monstera-adansonii',
    'monstera-deliciosa',
    'musa-acuminata-dwarf-cavendish',
    'myrtus-communis',
    'narcissus-tazetta',
    'nematanthus-gregarius',
    'neoregelia',
    'nepenthes',
    'nephrolepis-exaltata',
    'nerium-oleander',
    'ocimum-basilicum',
    'olea-europaea',
    'oncidium',
    'opuntia-microdasys',
    'oxalis-triangularis',
    'pachira-aquatica',
    'pachypodium-lamerei',
    'pandanus-amaryllifolius',
    'paphiopedilum',
    'parthenocissus-quinquefolia',
    'passiflora-caerulea',
    'pelargonium',
    'pelargonium-graveolens',
    'pelargonium-peltatum',
    'pentas-lanceolata',
    'peperomia-argyraea',
    'peperomia-caperata',
    'peperomia-obtusifolia',
    'peperomia-polybotrya',
    'peperomia-prostrata',
    'pericallis-hybrida',
    'persea-americana',
    'petunia',
    'phalaenopsis',
    'philodendron-bipinnatifidum',
    'philodendron-birkin',
    'philodendron-erubescens',
    'philodendron-hederaceum',
    'phlebodium-aureum',
    'phoenix-dactylifera',
    'phoenix-roebelenii',
    'pilea-cadierei',
    'pilea-peperomioides',
    'platycerium-bifurcatum',
    'plumbago-auriculata',
    'podocarpus-macrophyllus',
    'polyscias-fruticosa',
    'polyscias-scutellaria',
    'portulaca-grandiflora',
    'portulacaria-afra',
    'primula-obconica',
    'primula-vulgaris',
    'pteris-cretica',
    'punica-granatum-nana',
    'radermachera-sinica',
    'ravenala',
    'ravenea-rivularis',
    'rhaphidophora-tetrasperma',
    'rhapis-excelsa',
    'rhipsalidopsis-gaertneri',
    'rhipsalis',
    'rhododendron-simsii',
    'rosa',
    'rosa-damascena',
    'saintpaulia',
    'salvia-rosmarinus',
    'salvia-splendens',
    'schefflera-actinophylla',
    'schefflera-arboricola',
    'schlumbergera',
    'scindapsus-pictus',
    'sedum-morganianum',
    'sedum-rubrotinctum',
    'sempervivum',
    'senecio-candicans-angel-wings',
    'sinningia-speciosa',
    'solanum-pseudocapsicum',
    'soleirolia-soleirolii',
    'spathiphyllum-wallisii',
    'stephanotis-floribunda',
    'strelitzia-nicolai',
    'strelitzia-reginae',
    'streptocarpus',
    'stromanthe-thalia',
    'synadenium-grantii',
    'syngonium-podophyllum',
    'tagetes',
    'thaumatophyllum-xanadu',
    'thymus-vulgaris',
    'tillandsia',
    'trachycarpus-fortunei',
    'tradescantia-fluminensis',
    'tradescantia-pallida',
    'tradescantia-spathacea',
    'tradescantia-zebrina',
    'tropaeolum-majus',
    'vanda',
    'verbena-hybrida',
    'viola-wittrockiana',
    'vriesea-splendens',
    'washingtonia-filifera',
    'wisteria-sinensis',
    'yucca-gigantea',
    'zamia-furfuracea',
    'zamioculcas-zamiifolia',
    'zantedeschia',
    'zinnia-elegans',
  };
  static bool hasCutout(String? id) => id != null && cutouts.contains(id);
  static String cutoutAsset(String id) => 'assets/cutouts/$id.webp';

  /// تطبیق نام علمی شناسایی با دانشنامه.
  /// اول جنس + گونه (نام اصلی یا مترادف)، بعد فقط جنس اگر در دانشنامه یکتا باشد.
  PlantMatch? match(String name) {
    String binomial(String s) => s
        .replaceAll('×', ' ')
        .replaceAll(RegExp(r"'.*?'"), ' ')
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && w != 'x')
        .take(2)
        .join(' ');
    final n = binomial(name);
    if (n.isEmpty) return null;
    for (final p in _all) {
      if (binomial(p.scientificName) == n || p.synonyms.any((s) => binomial(s) == n)) {
        return PlantMatch(p, exact: true);
      }
    }
    final genus = n.split(' ').first;
    bool sameGenus(String s) => binomial(s).split(' ').first == genus;
    final same = _all.where((p) => sameGenus(p.scientificName) || p.synonyms.any(sameGenus)).toList();
    if (same.length != 1) return null;
    // مدخل‌هایی که خودشان در سطح جنس‌اند (مثل «فالانوپسیس» یا «تیلاندسیا») تطبیق کامل حساب می‌شوند
    final genusEntry = !binomial(same.first.scientificName).contains(' ');
    return PlantMatch(same.first, exact: genusEntry);
  }

  Plant? byScientificName(String name) => match(name)?.plant;

  static String normalize(String s) => s
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('‌', '')
      .replaceAll(' ', '')
      .replaceAll('آ', 'ا');

  /// جستجو با نام فارسی، نام‌های محلی و نام علمی
  List<Plant> search(String query, String? tag) {
    final q = normalize(query);
    return _all.where((p) {
      if (tag != null && !p.tags.contains(tag)) return false;
      if (q.isEmpty) return true;
      return normalize(p.nameFa).contains(q) ||
          normalize(p.scientificName).contains(q) ||
          p.aliasesFa.any((a) => normalize(a).contains(q));
    }).toList();
  }
}
