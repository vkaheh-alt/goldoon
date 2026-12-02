#!/usr/bin/env python3
"""
دانشنامه‌ی نسخه‌ی ۴:
  - متن‌های تکه‌تکه‌ی ۶۴ گیاه رضوان‌گل به جمله‌های کامل و یکدست برگردانده می‌شود (بدون افزودن واقعیت تازه).
  - سمیت از صفحه‌های ASPCA (tools/aspca_checks.tsv) با لینک منبع.
  - تیره (family) و نام‌های مترادف علمی برای تطبیق نتیجه‌ی شناسایی (Pl@ntNet) اضافه می‌شود.
اجرا:  python3 tools/rewrite_v4.py assets/plants.json
"""
import csv
import json
import os
import sys

PATH = sys.argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
data = json.load(open(PATH, encoding="utf-8"))
plants = {p["id"]: p for p in data["plants"]}

# ------------------------------------------------------------------ متن‌های بازنویسی‌شده
# (نور، آب، خاک، کود) — همان محتوای جدول رضوان‌گل، فقط به جمله‌ی کامل
T = {
 "adenium-obesum": ("آفتاب مستقیم و پرنورترین جای خانه را می‌خواهد.",
   "بگذار چند سانتی‌متر بالای خاک خشک شود، بعد آب بده.",
   "خاک مخصوص کاکتوس، همراه با کوکوپیت و ورمی‌کولیت.", "در بهار و تابستان کود بده."),
 "fatsia-japonica": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک باغچه همراه با کمی کمپوست و خاک‌برگ.", "در بهار و تابستان کود بده."),
 "rhododendron-simsii": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی خاک نسبتاً خشک شد آب بده.", "خاک اسیدی با pH حدود ۴ تا ۶.",
   "در فصل رشد هر دو هفته یک‌بار کود اسیدی یا کود مخصوص آزالیا بده."),
 "ficus-maclellandii": ("نور خیلی زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی ۳ تا ۵ سانتی‌متر بالای خاک خشک شد آب بده.", "مخلوط پرلیت، کوکوپیت و کمی ماده‌ی آلی.",
   "در بهار و تابستان ماهی یک‌بار کود بده."),
 "anthurium-andraeanum": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "خاک را کمی نم‌دار نگه دار.", "بستر سبک: مخلوط پوست کاج، پرلیت و زغال، یا خاک‌برگ و خاک چوب.",
   "در بهار و تابستان هر دو هفته یک‌بار کود بده."),
 "acalypha-hispida": ("روزانه حدود ۶ ساعت روشنایی کامل می‌خواهد.",
   "وقتی لایه‌ی رویی خاک خشک شد آب بده.", "مخلوط پیت‌ماس، کوکوپیت و پرلیت.", "در بهار و تابستان کود بده."),
 "agave-americana": ("نور زیاد و آفتاب مستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "به نوع خاک حساس نیست.", "یک‌بار در بهار یا تابستان کود بده."),
 "strelitzia-reginae": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "در فصل رشد آب کافی بده؛ به خشکی حساس است.", "مخلوط خاک‌برگ، کوکوپیت و پرلیت با زهکش مناسب.",
   "در بهار و تابستان کود بده."),
 "aeschynanthus-radicans": ("نور زیاد می‌خواهد ولی آفتاب تند و سوزان برگ‌هایش را می‌سوزاند.",
   "وقتی ۱ تا ۲ سانتی‌متر بالای خاک خشک شد آب بده.", "مخلوط خاک‌برگ و پیت‌ماس.", "در فصل رشد کود بده."),
 "euphorbia-tithymaloides": ("روشنایی زیاد ولی غیرمستقیم می‌خواهد.",
   "کم آب بده؛ به آب زیاد حساس است.", "خاک مخصوص کاکتوس.", "در فصل رشد ماهی یک‌بار کود بده."),
 "euphorbia-trigona-rubra": ("روشنایی زیاد ولی غیرمستقیم می‌خواهد.",
   "کم آب بده؛ خشکی را تحمل می‌کند ولی به آب زیاد حساس است.", "بستر کشت کاکتوس.", "یک‌بار در فصل رشد کود بده."),
 "impatiens-walleriana": ("سایه‌پسند است؛ دور از آفتاب مستقیم بگذار.",
   "پرآب است؛ خاک را مرطوب نگه دار.", "خاک باغچه، پیت‌ماس و کمی ورمی‌کمپوست.",
   "در فصل رشد هر دو هفته یک‌بار کود بده."),
 "punica-granatum-nana": ("روزانه ۶ تا ۸ ساعت نور غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک باغچه، پرلیت، پیت‌ماس و کوکوپیت (یا خاک آماده).", "در فصل رشد کود بده."),
 "oxalis-triangularis": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "وقتی چند سانتی‌متر بالای خاک خشک شد آب بده.", "مخلوط پیت‌ماس، پرلیت و خاک باغچه.", "در بهار و تابستان کود بده."),
 "aechmea-fasciata": ("روشنایی کامل و غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "مخلوط خاک‌برگ و پیت‌ماس، بدون گچ و آهک.", "در بهار و تابستان کود بده."),
 "alocasia-macrorrhizos": ("نور ملایم و غیرمستقیم می‌خواهد.",
   "منظم آب بده؛ هم به کم‌آبی حساس است هم به غرقابی.", "خاک گیاهان آپارتمانی مخلوط با کمپوست.",
   "در فصل رشد (بهار و تابستان) کود بده."),
 "dracaena-sanderiana": ("روزانه ۶ تا ۸ ساعت نور غیرمستقیم می‌خواهد.",
   "به خشکی حساس است؛ منظم آب بده و در تابستان هر روز سر بزن.", "خاک با زهکش مناسب و مغذی.",
   "در بهار و تابستان کود بده."),
 "philodendron-bipinnatifidum": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک سبک همراه با کمپوست.", "در بهار و تابستان ماهی یک‌بار کود بده."),
 "ficus-binnendijkii-alii": ("نور فراوان ولی غیرمستقیم می‌خواهد.",
   "به خشکی حساس است؛ منظم آب بده.", "خاک گیاهان آپارتمانی.", "هر دو ماه یک‌بار کود تقویتی با دوز توصیه‌شده."),
 "euphorbia-pulcherrima": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "پیت‌ماس، خاک باغچه، کمپوست و ماسه به نسبت مساوی.",
   "در فصل رشد هر دو تا چهار هفته یک‌بار کود بده."),
 "exacum-affine": ("روزانه ۶ تا ۸ ساعت آفتاب کامل می‌خواهد.",
   "به خشکی حساس است؛ منظم آب بده.", "خاک باغچه همراه با کود دامی.", "کود را به‌صورت سرک بده."),
 "billbergia-nutans": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "وقتی چند سانتی‌متر بالای خاک خشک شد آب بده.", "مخلوط پیت‌ماس، پرلیت و خاک باغچه.", "در بهار و تابستان کود بده."),
 "tillandsia": ("روزانه ۴ تا ۶ ساعت روشنایی می‌خواهد.",
   "گیاه را چند دقیقه در آب غوطه‌ور کن، بعد بگذار کاملاً خشک شود.", "بدون خاک هم رشد می‌کند.", "نیاز کودی خیلی کمی دارد."),
 "coleus-scutellarioides": ("روشنایی غیرمستقیم می‌خواهد.",
   "خاک را کمی نم‌دار نگه دار.", "مخلوط خاک‌برگ، خاک باغچه و کمپوست.", "در فصل رشد ماهی یک‌بار کود بده."),
 "hibiscus-rosa-sinensis": ("نورپسند است؛ نور مستقیم و کامل می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک غنی از ماده‌ی آلی با زهکش خوب.", "در تابستان هر یک تا دو ماه یک‌بار کود بده."),
 "chrysanthemum-morifolium": ("روزانه دست‌کم ۶ ساعت روشنایی کامل می‌خواهد.",
   "خاک را کمی نم‌دار نگه دار.", "خاک لوم و شن، یا خاک باغچه، خاک‌برگ و کود دامی به نسبت مساوی.",
   "در فصل رشد کود ازت و پتاسیم بده."),
 "dracaena-fragrans-compacta": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک معمولی با زهکش خوب.", "در بهار و تابستان ماهی یک‌بار کود بده."),
 "citrus-japonica": ("روزانه ۶ تا ۷ ساعت آفتاب مستقیم می‌خواهد.",
   "خاک را کمی نم‌دار نگه دار.", "خاک اسیدی با زهکش خوب.", "در بهار و تابستان کود بده."),
 "tradescantia-spathacea": ("روزانه ۶ تا ۸ ساعت روشنایی غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک گیاهان آپارتمانی با پرلیت و پیت‌ماس.", "در بهار و تابستان کود بده."),
 "sedum-rubrotinctum": ("روزانه حدود ۴ ساعت روشنایی کامل می‌خواهد.",
   "وقتی چند سانتی‌متر بالای خاک خشک شد آب بده.", "خاک مخصوص کاکتوس.", "در بهار و تابستان کود بده."),
 "sedum-morganianum": ("روزانه دست‌کم ۴ ساعت روشنایی کامل می‌خواهد.",
   "وقتی ۳ تا ۴ سانتی‌متر بالای خاک خشک شد آب بده.", "خاک مخصوص کاکتوس.", "در بهار و تابستان کود بده."),
 "platycerium-bifurcatum": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "وقتی بستر نسبتاً خشک شد آب بده.", "بستر سبک و متخلخل.", "در فصل رشد کود متعادل، به اندازه‌ی سن گیاه."),
 "senecio-candicans-angel-wings": ("روزانه ۷ تا ۸ ساعت روشنایی کامل ولی فیلترشده می‌خواهد.",
   "وقتی ۳ سانتی‌متر بالای خاک خشک شد آب بده.", "خاک مخصوص کاکتوس و ساکولنت.", "در بهار و تابستان کود بده."),
 "cissus-rhombifolia": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "مخلوط پیت‌ماس، پرلیت و کوکوپیت.", "در بهار و تابستان ماهی یک‌بار کود بده."),
 "cycas-revoluta": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده؛ نگذار خاک خیس بماند.", "خاک‌برگ، ماسه و رس با مقدار زیادی ماده‌ی آلی.",
   "در بهار و تابستان ماهی یک‌بار کود بده."),
 "synadenium-grantii": ("روشنایی کامل و غیرمستقیم می‌خواهد.",
   "بگذار خاک کاملاً خشک شود، بعد آب بده.", "خاک باغچه، کوکوپیت، ماسه و پرلیت.", "در بهار و تابستان کود بده."),
 "capsicum-annuum": ("روزانه دست‌کم ۴ ساعت آفتاب مستقیم می‌خواهد.",
   "خاک را نمناک نگه دار.", "خاک سبک با زهکش خوب.", "در بهار و تابستان ماهی یک‌بار کود بده."),
 "fuchsia": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "نیاز آبی بسته به گونه فرق می‌کند؛ قبل از آب دادن خاک را لمس کن.", "مخلوط کوکوپیت، ورمی‌کمپوست، ماسه و پیت‌ماس.",
   "در بهار و تابستان کود بده."),
 "rhapis-excelsa": ("نور زیاد ولی فیلترشده می‌خواهد.",
   "وقتی چند سانتی‌متر بالای خاک خشک شد، کامل آب بده.", "خاک سبک، متخلخل و با زهکش خوب.",
   "در دوره‌ی رشد کود کامل به مقدار متعادل بده."),
 "euphorbia-milii": ("نور زیاد و آفتاب مستقیم می‌خواهد.",
   "به اندازه آب بده؛ هم به آب زیاد حساس است هم به کم‌آبی.", "خاک سبک، غنی از ماده‌ی آلی و با زهکش خوب.",
   "در فصل رشد هر دو هفته یک‌بار کود مایع بده."),
 "musa-acuminata-dwarf-cavendish": ("روزانه دست‌کم ۶ ساعت روشنایی مستقیم می‌خواهد.",
   "به خشکی حساس است؛ خاک را مرطوب نگه دار.", "خاک خنثی تا کمی اسیدی: کوکوپیت، پیت‌ماس و پرلیت.",
   "در بهار و تابستان کود بده."),
 "ficus-natalensis": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "پیت‌ماس، پرلیت و خاک باغچه.", "کود مایع یا کود آهسته‌رها بده."),
 "pachypodium-lamerei": ("روزانه دست‌کم ۵ تا ۶ ساعت روشنایی می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "ورمی‌کمپوست، پیت‌ماس، ماسه و پوشال برنج.",
   "در فصل رشد هر دو هفته و در فصل سرما ماهی یک‌بار کود بده."),
 "cyperus-alternifolius": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "گیاه نیمه‌آبزی است؛ خاکش همیشه خیس بماند.", "مخلوط پیت‌ماس، ماسه و لوم.", "در فصل رشد هر دو هفته یک‌بار کود بده."),
 "ravenala": ("نور زیاد ولی بدون تابش مستقیم می‌خواهد.",
   "آب کافی می‌خواهد؛ وقتی خاک خشک شد آب بده.", "خاک سبک با زهکش مناسب.", "در بهار و تابستان کود بده."),
 "strelitzia-nicolai": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک سبک با زهکش خوب: پیت‌ماس یا خاک‌برگ با پرلیت.",
   "در فصل رشد هر دو تا چهار هفته یک‌بار کود بده."),
 "howea-forsteriana": ("نیمه‌سایه را تحمل می‌کند.",
   "به خشکی حساس است؛ در فصل رشد منظم آب بده.", "خاک سبک با زهکش کافی.", "در فصل رشد ماهی یک‌بار کود مایع بده."),
 "nematanthus-gregarius": ("نور زیاد و غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک سبک با زهکش خوب.", "با شروع گل‌دهی کود بده."),
 "nepenthes": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی چند سانتی‌متر بالای خاک خشک شد آب بده.", "خاک‌برگ، کوکوپیت، پرلیت و پیت‌ماس یا ورمی‌کمپوست.",
   "از اواخر زمستان تا تابستان کود بده."),
 "vriesea-splendens": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "هفته‌ای دو بار با آب جوشیده‌ی سردشده آب بده.", "پیت‌ماس، پرلیت، پوکه‌ی کشاورزی و کمی خاک‌برگ.",
   "با شروع فصل رشد ماهی یک تا دو بار کود بده."),
 "primula-vulgaris": ("نور زیاد می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک باغچه، پیت‌ماس و خاک‌برگ.", "در بهار کود بده."),
 "pandanus-amaryllifolius": ("روزانه ۶ تا ۸ ساعت روشنایی می‌خواهد.",
   "با آب جوشیده‌ی سردشده آب بده.", "خاک باغچه، خاک‌برگ و پیت‌ماس.", "در بهار و تابستان کود بده."),
 "ipomoea-batatas": ("روشنایی زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "خاک باغچه با کمی خاک‌برگ.", "در بهار و تابستان کود بده."),
 "adiantum-capillus-veneris": ("نور فیلترشده می‌خواهد.",
   "وقتی سطح خاک خشک شد آب بده.", "بستر متوسط با pH حدود ۵ تا ۶.", "در بهار و تابستان ماهی یک‌بار کود بده."),
 "catharanthus-roseus": ("آفتاب‌پسند است.",
   "خاک را کمی نم‌دار نگه دار.", "خاک‌برگ، خاک باغچه و ماسه.", "در بهار و تابستان کود بده."),
 "pilea-peperomioides": ("نور متوسط و غیرمستقیم می‌خواهد.",
   "خاک را کمی نم‌دار نگه دار.", "خاک باغچه، پرلیت و خاک‌برگ.", "در بهار و تابستان کود بده."),
 "araucaria-heterophylla": ("روشنایی غیرمستقیم می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک‌برگ، پیت‌ماس و ماسه.", "در فصل رشد ماهی یک‌بار کود بده."),
 "echinocactus-grusonii": ("روزانه ۴ تا ۶ ساعت آفتاب می‌خواهد.",
   "وقتی خاک خشک شد آب بده.", "خاک آماده‌ی کاکتوس.", "در فصل رشد ماهی یک‌بار کود بده."),
 "portulacaria-afra": ("روزانه ۴ تا ۵ ساعت آفتاب مستقیم می‌خواهد.",
   "وقتی ۲ تا ۳ سانتی‌متر بالای خاک خشک شد آب بده.", "خاک مخصوص ساکولنت و کاکتوس.", "در بهار و تابستان کود بده."),
 "cordyline-fruticosa": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "وقتی ۱ تا ۲ سانتی‌متر بالای خاک خشک شد آب بده.", "خاک معمولی یا خاک باغچه با خاک‌برگ و کوکوپیت.",
   "در بهار و تابستان کود بده."),
 "gardenia-jasminoides": ("جای پرنور ولی بدون آفتاب مستقیم می‌خواهد.",
   "وقتی ۲ تا ۳ سانتی‌متر بالای خاک خشک شد آب بده.", "پیت‌ماس، پرلیت و کوکوپیت؛ خاک کمی اسیدی.",
   "در بهار و تابستان، هم‌زمان با رشد و گل‌دهی، کود بده."),
 "guzmania-lingulata": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "کم‌آبی را تحمل می‌کند؛ زیاد آب نده.", "خاک سبک با زهکش خوب.", "در بهار و تابستان کود بده."),
 "jasminum-sambac": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "به خشکی حساس است؛ وقتی خاک خشک شد آب بده.", "پیت‌ماس، پرلیت و کوکوپیت.", "در فصل رشد هر دو ماه یک‌بار کود بده."),
 "yucca-gigantea": ("نور زیاد ولی غیرمستقیم می‌خواهد.",
   "نیاز آبی متوسطی دارد؛ وقتی خاک خشک شد آب بده.", "خاک باغچه، پرلیت و پیت‌ماس.", "در بهار و تابستان کود بده."),
}

HUM = {"LOW": "هوای خشک را ترجیح می‌دهد.", "MEDIUM": "رطوبت معمول خانه برایش کافی است.", "HIGH": "هوای مرطوب را دوست دارد."}

# ------------------------------------------------------------------ تیره و مترادف‌ها
FAMILY = {
 "agave-americana": "Asparagaceae", "impatiens-walleriana": "Balsaminaceae", "punica-granatum-nana": "Lythraceae",
 "aechmea-fasciata": "Bromeliaceae", "billbergia-nutans": "Bromeliaceae", "tillandsia": "Bromeliaceae",
 "vriesea-splendens": "Bromeliaceae", "tradescantia-spathacea": "Commelinaceae", "sedum-rubrotinctum": "Crassulaceae",
 "sedum-morganianum": "Crassulaceae", "senecio-candicans-angel-wings": "Asteraceae", "capsicum-annuum": "Solanaceae",
 "pachypodium-lamerei": "Apocynaceae", "cyperus-alternifolius": "Cyperaceae", "ravenala": "Strelitziaceae",
 "nematanthus-gregarius": "Gesneriaceae", "nepenthes": "Nepenthaceae", "pandanus-amaryllifolius": "Pandanaceae",
 "ipomoea-batatas": "Convolvulaceae", "adiantum-capillus-veneris": "Pteridaceae", "catharanthus-roseus": "Apocynaceae",
 "pilea-peperomioides": "Urticaceae", "echinocactus-grusonii": "Cactaceae", "portulacaria-afra": "Didiereaceae",
}

# نام‌های دیگری که سرویس شناسایی ممکن است برگرداند (مترادف یا نام قدیمی/جدید)
SYN = {
 "dracaena-trifasciata": ["Sansevieria trifasciata"], "schefflera-arboricola": ["Heptapleurum arboricola"],
 "dypsis-lutescens": ["Chrysalidocarpus lutescens"], "calathea": ["Goeppertia"], "zamioculcas-zamiifolia": [],
 "epipremnum-aureum": ["Scindapsus aureus", "Pothos aureus"], "philodendron-hederaceum": ["Philodendron scandens", "Philodendron oxycardium"],
 "philodendron-bipinnatifidum": ["Philodendron selloum", "Thaumatophyllum bipinnatifidum"],
 "dracaena-fragrans": ["Dracaena deremensis"], "dracaena-marginata": ["Dracaena reflexa", "Dracaena cincta"],
 "chamaedorea-elegans": ["Neanthe bella"], "nephrolepis-exaltata": [], "spathiphyllum-wallisii": ["Spathiphyllum"],
 "beaucarnea-recurvata": ["Nolina recurvata"], "saintpaulia": ["Streptocarpus ionanthus", "Saintpaulia ionantha"],
 "hedera-helix": [], "codiaeum-variegatum": [], "aglaonema": [], "phalaenopsis": [],
 "coleus-scutellarioides": ["Plectranthus scutellarioides", "Solenostemon scutellarioides"],
 "tradescantia-spathacea": ["Rhoeo spathacea", "Rhoeo discolor"], "synadenium-grantii": ["Euphorbia umbellata"],
 "euphorbia-tithymaloides": ["Pedilanthus tithymaloides"], "euphorbia-trigona-rubra": ["Euphorbia trigona"],
 "cordyline-fruticosa": ["Cordyline terminalis"], "howea-forsteriana": ["Kentia forsteriana"],
 "rhapis-excelsa": ["Rhapis flabelliformis"], "cyperus-alternifolius": ["Cyperus involucratus"],
 "vriesea-splendens": ["Lutheria splendens"], "citrus-japonica": ["Fortunella japonica", "Fortunella margarita", "Citrus margarita"],
 "senecio-candicans-angel-wings": ["Senecio candicans"], "musa-acuminata-dwarf-cavendish": ["Musa acuminata", "Musa × paradisiaca"],
 "ficus-binnendijkii-alii": ["Ficus binnendijkii", "Ficus maclellandii 'Alii'"], "rhododendron-simsii": ["Rhododendron indicum"],
 "anthurium-andraeanum": ["Anthurium × andraeanum"], "punica-granatum-nana": ["Punica granatum"],
 "dracaena-fragrans-compacta": [], "sedum-morganianum": ["Sedum burrito"], "adenium-obesum": [],
 "strelitzia-nicolai": [], "ravenala": ["Ravenala madagascariensis"], "tillandsia": [], "nepenthes": [], "fuchsia": [],
 "aechmea-fasciata": ["Billbergia rhodocyanea"], "kalanchoe-blossfeldiana": [], "crassula-ovata": ["Crassula argentea", "Crassula portulacea"],
 "schlumbergera": ["Schlumbergera × buckleyi", "Schlumbergera truncata"], "pelargonium": ["Pelargonium × hortorum"],
 "echeveria": [], "maranta-leuconeura": [], "chlorophytum-comosum": [], "asparagus-densiflorus": ["Asparagus aethiopicus", "Protasparagus densiflorus"],
}

# ------------------------------------------------------------------ سمیت از ASPCA
aspca = {}
with open(os.path.join(HERE, "aspca_checks.tsv"), encoding="utf-8") as f:
    for row in csv.DictReader(f, delimiter="\t"):
        aspca[row["id"]] = row

FA_FAMILY_FIX = {"Agavaceae": "Asparagaceae", "Compositae": "Asteraceae", "Labiatae": "Lamiaceae", "Bromiliaceae": "Bromeliaceae"}

def tox_note(r):
    genus = "genus-level" in r["note"]
    if r["tox"] == "NON_TOXIC":
        return "طبق ASPCA برای سگ و گربه غیرسمی است."
    base = (f"ASPCA این گونه را جداگانه بررسی نکرده، ولی «{r['aspca_name']}» ({r['aspca_sci']}) از همین جنس را برای سگ و گربه سمی می‌داند؛ احتیاط کن."
            if genus else "طبق ASPCA برای سگ و گربه سمی است.")
    if "cycasin" in r["note"]:
        base += " این گیاه می‌تواند به کبد آسیب جدی بزند و حتی کشنده باشد؛ دور از دسترس حیوانات بگذار."
    elif "calcium oxalate" in r["note"]:
        base += " علائم: سوزش و تورم دهان، آب‌ریزش دهان، استفراغ."
    elif "saponins" in r["note"]:
        base += " علائم: استفراغ، بی‌حالی، بی‌اشتهایی."
    return base

changed = 0
for pid, p in plants.items():
    # مترادف‌ها برای همه
    p["synonyms"] = SYN.get(pid, p.get("synonyms", []))
    if pid in T:
        light, water, soil, fert = T[pid]
        p["waterRuleFa"] = water
        p["soilFa"] = soil
        p["fertilizerFa"] = fert
        hum = HUM.get(p.get("humidity") or "", "")
        p["descriptionFa"] = (light + " " + hum).strip()
        changed += 1
    if pid in FAMILY and not p.get("family"):
        p["family"] = FAMILY[pid]
    if pid in aspca:
        r = aspca[pid]
        p["petToxicity"] = r["tox"]
        p["petToxicityNoteFa"] = tox_note(r)
        if not p.get("family"):
            p["family"] = FA_FAMILY_FIX.get(r["family"], r["family"])
        src = {"title": "ASPCA – " + r["aspca_name"], "url": r["url"]}
        if all(s["url"] != src["url"] for s in p["sources"]):
            p["sources"].insert(0, src)
    # برچسب‌ها
    tags = [t for t in p.get("tags", []) if t != "PET_SAFE"]
    if p["petToxicity"] == "NON_TOXIC":
        tags.append("PET_SAFE")
    if p["lightLevel"] == "LOW" and "LOW_LIGHT" not in tags:
        tags.append("LOW_LIGHT")
    p["tags"] = tags

data["version"] = 4
data["method"]["v4"] = ("متن گیاه‌های رضوان‌گل به جمله‌ی کامل بازنویسی شد؛ سمیت ۴۰ گیاه از صفحه‌های ASPCA "
                        "(در صورت نبودن گونه، با احتیاط از روی همان جنس)؛ مترادف‌های علمی برای تطبیق شناسایی.")
data["plants"] = sorted(plants.values(), key=lambda p: p["nameFa"])
json.dump(data, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

import collections
print("بازنویسی:", changed, "| سمیت:", dict(collections.Counter(p["petToxicity"] for p in data["plants"])),
      "| بدون تیره:", [p["id"] for p in data["plants"] if not p.get("family")])
