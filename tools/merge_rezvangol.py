#!/usr/bin/env python3
"""
ادغام فایل «rezvangol-plants-care-with-photos.xlsx» با دانشنامه‌ی گلدون (نسخه‌ی ۳)

قواعد (تصمیم کاربر: حالت ترکیبی):
  - ۴۰ گیاه فعلی با داده‌ی منبع‌دار دانشگاهی/ASPCA می‌مانند؛ فقط عکس، نام‌های محلی و لینک مقاله‌ی رضوان‌گل اضافه می‌شود.
  - گیاه‌های آپارتمانی جدید از جدول نگهداری اضافه می‌شوند (نکته‌های کوتاه نور/آب/دما/خاک/کود).
    متن مقاله‌ها کپی نمی‌شود (حق نشر رضوان‌گل)؛ فقط لینک «مطالعه‌ی کامل» داده می‌شود.
  - سمیت گیاه‌های جدید «نامشخص» می‌ماند تا با ASPCA بررسی شود (فایل اطلاعات سمیت ندارد).
  - گیاه‌های باغچه‌ای، «رز جاودان» (گل خشک‌شده) و «بونسای» (گونه نیست) حذف می‌شوند.
  - اشتباه‌های آشکار با برچسب «اصلاح‌شده» در جدول بازبینی ثبت می‌شوند.
  - عکس فقط با مجوز CC0 / Public domain / CC BY / CC BY-SA (نه NC/ND، نه GFDL تنها، نه مجوز شخصی).

خروجی:
  <out>/assets/plants.json, <out>/assets/photos/<id>.jpg, <out>/assets/photo_credits.json, <out>/tools/review_rezvangol.csv
"""
import csv, json, os, re, sys, warnings, zipfile, io
warnings.filterwarnings("ignore")
import openpyxl
from PIL import Image

XLSX, OLD_JSON, OUT = sys.argv[1], sys.argv[2], sys.argv[3]

FC = 10.764
def fc(x): return int(round(x * FC, -1))
CAT_MIN = {"LOW": fc(50), "MEDIUM": fc(250), "HIGH": fc(1000), "DIRECT": fc(1000)}
SUN_MAX = {"NONE": fc(1000), "SOME": fc(2000), "FULL": fc(5000)}
WATER_DAYS = {"MOIST": (4, 7), "TOP_DRY": (7, 14), "MOSTLY_DRY": (14, 28)}
SUN_FA = {"NONE": "بدون آفتاب مستقیم", "SOME": "کمی آفتاب مستقیم را تحمل می‌کند", "FULL": "آفتاب مستقیم را دوست دارد"}
FA_DIG = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")
EN_DIG = str.maketrans("۰۱۲۳۴۵۶۷۸۹", "0123456789")

# ردیف‌هایی که حذف می‌شوند (شماره‌ی ردیف فایل) و دلیلش
DROP = {
    7: "باغچه‌ای", 10: "باغچه‌ای", 11: "باغچه‌ای/فضای باز", 15: "باغچه‌ای", 17: "باغچه‌ای", 18: "باغچه‌ای",
    19: "نام جنس، گونه مشخص نیست", 29: "باغچه‌ای", 31: "درختچه‌ی فضای باز", 37: "بونسای گونه نیست",
    49: "باغچه‌ای", 50: "باغچه‌ای", 51: "باغچه‌ای", 52: "باغچه‌ای", 53: "باغچه‌ای", 57: "درختچه‌ی فضای باز",
    61: "درختچه‌ی فضای باز", 64: "گل خشک‌شده، گیاه زنده نیست", 78: "باغچه‌ای", 92: "فضای باز",
    96: "درخت فضای باز", 105: "باغچه‌ای", 106: "باغچه‌ای", 109: "درختچه‌ی فضای باز", 111: "درختچه‌ی فضای باز",
    123: "باغچه‌ای", 126: "درختچه‌ی فضای باز",
}
# ردیف‌هایی که همان گیاه‌های فعلی‌اند → id فعلی
OVERLAP = {
    6: "aglaonema", 12: "phalaenopsis", 13: "spathiphyllum-wallisii", 25: "monstera-deliciosa", 33: "begonia",
    36: "saintpaulia", 39: "hedera-helix", 40: "pachira-aquatica", 43: "epipremnum-aureum", 47: "dracaena-fragrans",
    62: "dieffenbachia", 63: "dieffenbachia", 65: "zamioculcas-zamiifolia", 67: "dracaena-trifasciata",
    70: "nephrolepis-exaltata", 75: "cyclamen-persicum", 76: "syngonium-podophyllum", 77: "schefflera-arboricola",
    79: "pelargonium", 80: "asparagus-densiflorus", 81: "aspidistra-elatior", 85: "fittonia", 86: "ficus-benjamina",
    87: "ficus-benjamina", 88: "ficus-lyrata", 89: "philodendron-hederaceum", 90: "peperomia-obtusifolia",
    94: "calathea", 95: "kalanchoe-blossfeldiana", 98: "crassula-ovata", 100: "codiaeum-variegatum",
    103: "chlorophytum-comosum", 107: "beaucarnea-recurvata", 114: "dypsis-lutescens", 115: "chamaedorea-elegans",
    124: "hoya-carnosa",
}
# برای گیاه‌هایی که دو ردیف دارند، عکس کدام ردیف استفاده شود
PHOTO_ROW = {"ficus-benjamina": 87, "dieffenbachia": 62}

# نام علمی تمیز برای ردیف‌هایی که ستون نام علمی‌شان توضیح عکس است
SCI_FIX = {
    12: "Phalaenopsis", 30: "Philodendron bipinnatifidum", 32: "Ficus binnendijkii 'Alii'", 44: "Ipomoea batatas",
    47: "Dracaena fragrans", 51: "Passiflora incarnata", 55: "Coleus scutellarioides", 59: "Dracaena fragrans 'Compacta'",
    60: "Citrus japonica", 72: "Senecio candicans 'Angel Wings'", 79: "Pelargonium × hortorum",
    83: "Capsicum annuum", 86: "Ficus benjamina", 88: "Ficus lyrata", 91: "Araucaria heterophylla",
    110: "Musa acuminata 'Dwarf Cavendish'", 33: "Begonia", 36: "Saintpaulia ionantha",
}

# اصلاح اشتباه‌های آشکار (در جدول بازبینی با «اصلاح‌شده» ثبت می‌شود)
FIX = {
    1: dict(light="HIGH", sun="FULL", humidity="LOW",
            note="فایل «نور متوسط غیرمستقیم» و «رطوبت‌پسند» نوشته بود؛ آدنیوم گیاه آفتاب مستقیم و هوای خشک است."),
    74: dict(water="TOP_DRY",
             note="فایل «حساس به خشکی» نوشته بود؛ سیکاس به آب زیاد و خاک خیس حساس است، پس قاعده‌ی «سطح خاک خشک شد» گذاشته شد."),
}

# نوع تصویرسازی جایگزین (فقط وقتی عکس نیست)
def art_for(sci, fa):
    s = sci.lower()
    if any(k in s for k in ("palm", "howea", "rhapis", "cyperus", "dracaena", "cordyline", "chlorophytum", "pandanus", "yucca", "ravenala", "strelitzia", "musa")) or "نخل" in fa:
        return "GRASS"
    if any(k in s for k in ("agave", "sansevieria", "euphorbia trigona", "aloe", "pachypodium")):
        return "SNAKE"
    if any(k in s for k in ("philodendron", "alocasia", "anthurium", "monstera", "fatsia")):
        return "MONSTERA"
    if any(k in s for k in ("hoya", "ipomoea", "cissus", "aeschynanthus", "nematanthus", "sedum morganianum", "senecio")):
        return "POTHOS"
    return "ROUND"

def light_of(t):
    t = t.replace("‌", " ")
    direct = re.search(r"(?<!غیر )مستقیم|خورشید|آفتاب", t) and "بدون تابش مستقیم" not in t and "حساس به نور مستقیم" not in t and "حساس به آفتاب" not in t
    if direct:
        full = re.search(r"کامل خورشید|مستقیم و زیاد|زیاد و مستقیم|فراوان و مستقیم|نور مستقیم|آفتاب دوست|آفتاب پسند|آفتاب کامل|کامل و مستقیم|نور خورشید|نور زیاد خورشید", t)
        return "HIGH", ("FULL" if full else "SOME")
    if re.search(r"کم نور|کم‌نور|سایه|ملایم|حساس به نور مستقیم", t):
        return "LOW", "NONE"
    if re.search(r"متوسط|فیلتر|کافی", t):
        return "MEDIUM", "NONE"
    if re.search(r"ساعت", t):  # «۶ تا ۸ ساعت روشنایی/نور غیرمستقیم»
        return "MEDIUM", "NONE"
    return "MEDIUM", "NONE"  # «نور زیاد/فراوان/کامل ولی غیرمستقیم» = روشن غیرمستقیم ≈ دسته‌ی متوسط UMN

def water_of(t):
    t = t.replace("‌", " ")
    if re.search(r"نم ?دار|نمناک|پر آب|آبزی|حساس به خشکی|حساس به کم آبی|روزانه|کمی نم", t):
        return "MOIST"
    if re.search(r"کامل|چند سانت|۳ تا|3 تا|۳-۴|3-4|۲ تا ۳|2 تا 3|مقاوم به خشکی|مقاوم به کم آبی|نیاز آبی کم|کم آبی|حساس به آبیاری زیاد|حساس به غرقابی|بین دو آبیاری|خشکی خاک|خشک شدن خاک|خشک شدن آب", t):
        return "MOSTLY_DRY" if re.search(r"کامل|چند سانت|۳|3|مقاوم|نیاز آبی کم|بین دو", t) else "TOP_DRY"
    return "TOP_DRY"

def humidity_of(t):
    t = (t or "").replace("‌", " ")
    if not t: return None
    if re.search(r"حساس به (رطوبت|هوای مرطوب)|خشک و|رطوبت کم|مقاوم به خشکی هوا", t): return "LOW"
    if re.search(r"پسند|دوست|مرطوب|مربوط|۶۰ تا ۸۰|60-80|60 تا 80|۷۰ تا ۹۰|غبارپاشی", t): return "HIGH"
    if re.search(r"متوسط|معمول|۴۰|40|۵۰|50|محیط", t): return "MEDIUM"
    return None

def temp_note(t):
    t = (t or "").strip()
    if not t: return ""
    nums = re.findall(r"\d+", t.translate(EN_DIG))
    if len(nums) >= 2: return f"دمای مناسب: {nums[0]} تا {nums[1]} درجه".translate(FA_DIG)
    return "دمای مناسب: " + t

def clean(t):
    t = (t or "").strip().rstrip(".،")
    return t or None

def slug(s): return re.sub(r"[^a-z0-9]+", "-", re.sub(r"'.*?'", lambda m: m.group(0).strip("'"), s.lower())).strip("-")

def license_ok(lic):
    lic = (lic or "").replace("\n", " ")
    if re.search(r"\bNC\b|\bND\b|NonCommercial|NoDerivs", lic): return False
    if re.search(r"CC0|Public domain|CC BY(-SA)? [\d.]+|Creative Commons Attri", lic): return True
    return False

def credit_of(lic):
    lic = re.sub(r"\s+", " ", (lic or "")).strip()
    m = re.match(r"(.*?)\s+—\s+(CC0|Public domain|CC BY(?:-SA)? [\d.]+(?: \w+)?)\s*$", lic)
    if m: return m.group(1).strip() or "Wikimedia Commons", m.group(2)
    if re.fullmatch(r"CC BY(-SA)? [\d.]+", lic): return "Wikimedia Commons", lic
    m = re.match(r"(\S+).*?(CC BY-SA [\d.]+|Creative Commons Attribution-Share Alike [\d.]+)", lic)
    if m: return m.group(1), "CC BY-SA 4.0" if "4.0" in m.group(2) else m.group(2)
    return "Wikimedia Commons", "CC BY-SA"

# ---------------------------------------------------------------- خواندن فایل
wb = openpyxl.load_workbook(XLSX)
ws = wb["جدول نگهداری"]
rows = [r for r in ws.iter_rows(values_only=True)][1:]
byno = {r[0]: r for r in rows}

# عکس‌های داخل فایل → شماره‌ی ردیف
z = zipfile.ZipFile(XLSX)
rel = z.read("xl/worksheets/_rels/sheet1.xml.rels").decode()
drawing = re.search(r'Target="\.\./drawings/(drawing\d+\.xml)"', rel).group(1)
dx = z.read(f"xl/drawings/{drawing}").decode()
drels = dict(re.findall(r'Id="(rId\d+)"[^>]*Target="\.\./media/([^"]+)"', z.read(f"xl/drawings/_rels/{drawing}.rels").decode()))
row_img = {}
for col, row, rid in re.findall(r"<xdr:from><xdr:col>(\d+)</xdr:col>.*?<xdr:row>(\d+)</xdr:row>.*?r:embed=\"(rId\d+)\"", dx, re.S):
    row_img[rows[int(row) - 1][0]] = "xl/media/" + drels[rid]

old = json.load(open(OLD_JSON, encoding="utf-8"))
plants = {p["id"]: p for p in old["plants"]}

os.makedirs(f"{OUT}/assets/photos", exist_ok=True)
os.makedirs(f"{OUT}/tools", exist_ok=True)
credits, review = {}, []

def save_photo(no, pid):
    r = byno[no]
    if not license_ok(r[14]) or no not in row_img: return False
    img = Image.open(io.BytesIO(z.read(row_img[no]))).convert("RGB")
    img.thumbnail((960, 960))
    img.save(f"{OUT}/assets/photos/{pid}.jpg", "JPEG", quality=82, optimize=True, progressive=True)
    artist, lic = credit_of(r[14])
    credits[pid] = {"file": (r[13] or "").rsplit("/", 1)[-1], "page": r[13] or "", "license": lic, "licenseUrl": "", "artist": artist}
    return True

def rez_source(r):
    return {"title": "باغ گل رضوان – " + (r[10] or r[1]), "url": r[11]}

# ---------------------------------------------------------------- گیاه‌های فعلی
for no, pid in OVERLAP.items():
    r = byno[no]; p = plants[pid]
    alias = r[1].strip()
    if alias != p["nameFa"] and alias not in p["aliasesFa"]: p["aliasesFa"].append(alias)
    if r[11] and all(s["url"] != r[11] for s in p["sources"]): p["sources"].append(rez_source(r))
    if PHOTO_ROW.get(pid, no) == no:
        ok = save_photo(no, pid)
        review.append([pid, p["nameFa"], p["scientificName"], "موجود (داده‌ی قبلی حفظ شد)", "عکس اضافه شد" if ok else "عکس رد شد (مجوز)", "", "", "", ""])

# ---------------------------------------------------------------- گیاه‌های جدید
for r in rows:
    no = r[0]
    if no in OVERLAP: continue
    if no in DROP:
        review.append(["", r[1], r[3], "حذف شد", DROP[no], "", "", "", ""]); continue
    sci = SCI_FIX.get(no, r[3]).strip()
    pid = slug(sci)
    fix = FIX.get(no, {})
    light, sun = light_of(r[4] or "")
    light, sun = fix.get("light", light), fix.get("sun", sun)
    water = water_of(r[5] or "")
    # ساکولنت‌ها و کاکتوس‌ها: «خشک شدن خاک» یعنی تقریباً کل خاک (نه فقط سطح)
    if re.search(r"agave|echinocactus|euphorbia|yucca|pachypodium|portulacaria|sedum|senecio|synadenium|adenium", sci.lower()):
        water = "MOSTLY_DRY"
    water = fix.get("water", water)
    ws_, ww = WATER_DAYS[water]
    lux_min = CAT_MIN[light]
    lux_max = max(SUN_MAX[sun], lux_min * 2)
    hum = fix.get("humidity", humidity_of(r[7]))
    p = dict(
        id=pid, scientificName=sci, nameFa=r[1].strip(), aliasesFa=[], family="",
        lightLevel=light, directSun=sun, directSunFa=SUN_FA[sun],
        luxMin=lux_min, luxTargetMin=lux_min, luxTargetMax=lux_max,
        waterClass=water, waterDaysSummer=ws_, waterDaysWinter=ww,
        waterRuleFa=(clean(r[5]) or "بگذار سطح خاک خشک شود، بعد آب بده.") + ".",
        tempMinC=None, tempNoteFa=temp_note(r[6]), humidity=hum,
        soilFa=clean(r[8]), fertilizerFa=clean(r[9]), propagationFa=None,
        petToxicity="UNKNOWN",
        petToxicityNoteFa="سمی بودن این گیاه برای سگ و گربه هنوز از منبع معتبر (ASPCA) بررسی نشده؛ اگر حیوان داری، دور از دسترسش بگذار.",
        difficulty=None, art=art_for(sci, r[1]), tags=[],
        descriptionFa="نور: " + (clean(r[4]) or "—") + ".",
        problems=[], sources=[rez_source(r)] if r[11] else [],
    )
    if light == "LOW": p["tags"].append("LOW_LIGHT")
    plants[pid] = p
    ok = save_photo(no, pid)
    review.append([pid, p["nameFa"], sci, "جدید", "عکس اضافه شد" if ok else "بدون عکس (مجوز نامناسب)",
                   f"{light}/{sun}", water, hum or "", ("اصلاح‌شده: " + fix["note"]) if fix else ""])

method = dict(old.get("method") or {})
method["v3"] = "گیاه‌های جدید از جدول نگهداری باغ گل رضوان (rezvangol.ir)؛ نور با همان قرارداد فوت‌کندل UMN به لوکس تبدیل شده؛ سمیت گیاه‌های جدید بررسی نشده."
out = dict(version=3, reviewed=False, method=method,
           plants=sorted(plants.values(), key=lambda p: p["nameFa"]))
json.dump(out, open(f"{OUT}/assets/plants.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
json.dump(credits, open(f"{OUT}/assets/photo_credits.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
with open(f"{OUT}/tools/review_rezvangol.csv", "w", encoding="utf-8-sig", newline="") as f:
    w = csv.writer(f); w.writerow(["id", "نام", "نام علمی", "وضعیت", "عکس", "نور/آفتاب", "آب", "رطوبت", "یادداشت"]); w.writerows(review)
print("plants:", len(out["plants"]), "photos:", len(credits), "new:", sum(1 for x in review if x[3] == "جدید"),
      "dropped:", sum(1 for x in review if x[3] == "حذف شد"))
