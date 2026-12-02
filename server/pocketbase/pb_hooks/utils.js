// تبدیل ارقام فارسی/عربی به لاتین و یکسان‌سازی شماره موبایل ایران به شکل 09xxxxxxxxx
module.exports = {
  toLatinDigits: (s) =>
    String(s || "")
      .replace(/[۰-۹]/g, (d) => String("۰۱۲۳۴۵۶۷۸۹".indexOf(d)))
      .replace(/[٠-٩]/g, (d) => String("٠١٢٣٤٥٦٧٨٩".indexOf(d))),
  normalizePhone: (raw) => {
    let p = module.exports.toLatinDigits(raw).replace(/[\s\-()]/g, "");
    if (p.startsWith("+98")) p = "0" + p.slice(3);
    else if (p.startsWith("0098")) p = "0" + p.slice(4);
    else if (p.startsWith("98") && p.length === 12) p = "0" + p.slice(2);
    else if (p.startsWith("9") && p.length === 10) p = "0" + p;
    return /^09[0-9]{9}$/.test(p) ? p : null;
  },
};
