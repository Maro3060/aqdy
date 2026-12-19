"""EN/AR copy for the exported PDF. Enum values are never printed raw: always through enum_label."""

ENUMS: dict[str, tuple[str, ...]] = {
    "contract_type": ("employment", "rental", "sale", "service", "loan", "partnership", "nda", "other"),
    "risk_level": ("safe", "caution", "danger"),
    "severity": ("low", "medium", "high"),
    "category": ("payment", "termination", "penalty", "liability", "renewal", "confidentiality",
                 "non_compete", "jurisdiction", "hidden_fee", "other"),
    "kind": ("renewal", "notice", "payment", "end"),
}

_TEXT: dict[str, dict[str, str]] = {
    "en": {
        "report_title": "Contract review",
        "risk_level": "Risk level",
        "summary": "Summary",
        "parties": "Parties",
        "party_balance": "Party balance",
        "favors": "Favors",
        "balanced": "Balanced",
        "flagged_clauses": "Flagged clauses",
        "quote": "Quote",
        "issue": "Issue",
        "suggestion": "Suggestion",
        "severity": "Severity",
        "category": "Category",
        "key_dates": "Key dates",
        "explanation": "Explanation",
        "contract_type": "Contract type",
        "user_side": "Your side",
        "none_flagged": "No clauses were flagged.",
        "no_dates": "No key dates were found.",
        "disclaimer": "This report is an automated review, not legal advice. "
                      "Ask a lawyer before important decisions.",
        "page": "Page {n}",
    },
    "ar": {
        "report_title": "مراجعة العقد",
        "risk_level": "مستوى الخطر",
        "summary": "الملخص",
        "parties": "الأطراف",
        "party_balance": "توازن الأطراف",
        "favors": "لصالح",
        "balanced": "متوازن",
        "flagged_clauses": "البنود المميزة",
        "quote": "الاقتباس",
        "issue": "المشكلة",
        "suggestion": "الاقتراح",
        "severity": "الخطورة",
        "category": "الفئة",
        "key_dates": "التواريخ المهمة",
        "explanation": "الشرح",
        "contract_type": "نوع العقد",
        "user_side": "طرفك",
        "none_flagged": "لم يتم تمييز أي بنود.",
        "no_dates": "لم يتم العثور على تواريخ مهمة.",
        "disclaimer": "هذا التقرير مراجعة آلية وليس استشارة قانونية. استشر محاميًا قبل القرارات المهمة.",
        "page": "صفحة {n}",
    },
}

_ENUM: dict[str, dict[str, dict[str, str]]] = {
    "en": {
        "contract_type": {"employment": "Employment", "rental": "Rental", "sale": "Sale", "service": "Service",
                          "loan": "Loan", "partnership": "Partnership", "nda": "NDA", "other": "Other"},
        "risk_level": {"safe": "Safe", "caution": "Caution", "danger": "Danger"},
        "severity": {"low": "Low", "medium": "Medium", "high": "High"},
        "category": {"payment": "Payment", "termination": "Termination", "penalty": "Penalty",
                     "liability": "Liability", "renewal": "Renewal", "confidentiality": "Confidentiality",
                     "non_compete": "Non-compete", "jurisdiction": "Jurisdiction", "hidden_fee": "Hidden fee",
                     "other": "Other"},
        "kind": {"renewal": "Renewal", "notice": "Notice", "payment": "Payment", "end": "End"},
    },
    "ar": {
        "contract_type": {"employment": "عمل", "rental": "إيجار", "sale": "بيع", "service": "خدمة",
                          "loan": "قرض", "partnership": "شراكة", "nda": "عدم إفصاح", "other": "أخرى"},
        "risk_level": {"safe": "آمن", "caution": "تنبيه", "danger": "خطر"},
        "severity": {"low": "منخفضة", "medium": "متوسطة", "high": "عالية"},
        "category": {"payment": "الدفع", "termination": "الإنهاء", "penalty": "الغرامة",
                     "liability": "المسؤولية", "renewal": "التجديد", "confidentiality": "السرية",
                     "non_compete": "عدم المنافسة", "jurisdiction": "الاختصاص القضائي",
                     "hidden_fee": "رسوم خفية", "other": "أخرى"},
        "kind": {"renewal": "تجديد", "notice": "إخطار", "payment": "دفع", "end": "انتهاء"},
    },
}


def t(lang: str, key: str) -> str:
    return _TEXT[lang][key]


def enum_label(lang: str, field: str, value: str) -> str:
    return _ENUM[lang][field][value]
