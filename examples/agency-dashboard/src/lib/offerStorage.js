const OFFERS_KEY = "earntab_offers_v1";
const DECISIONS_KEY = "earntab_offer_decisions_v1";

function parseJSON(raw, fallback) {
  try {
    return JSON.parse(raw);
  } catch {
    return fallback;
  }
}

function getRawOffers() {
  if (typeof window === "undefined") return [];
  const raw = window.localStorage.getItem(OFFERS_KEY);
  if (!raw) return [];
  const parsed = parseJSON(raw, []);
  return Array.isArray(parsed) ? parsed : [];
}

function saveOffers(offers) {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(OFFERS_KEY, JSON.stringify(offers));
}

function getRawDecisions() {
  if (typeof window === "undefined") return [];
  const raw = window.localStorage.getItem(DECISIONS_KEY);
  if (!raw) return [];
  const parsed = parseJSON(raw, []);
  return Array.isArray(parsed) ? parsed : [];
}

function saveDecisions(decisions) {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(DECISIONS_KEY, JSON.stringify(decisions));
}

function offerTemplate(agency, suffix) {
  const templates = [
    {
      title: "Front Desk Agent",
      category: "Hotel",
      employer: "Grand Hyatt",
      location: "New York",
      state: "New York",
      compensation: 18,
      commitment: 40,
      housing: true,
      interviewType: "Video",
      startDate: "2026-06-20",
      endDate: "2026-10-01",
      deadline: "2026-01-12",
      positionCode: "FD-968",
      benefits: "Housing support, onboarding training, overtime eligible.",
      description:
        "Guest-facing role focused on check-in and guest requests. Great for communication skills.",
      requirements:
        "Intermediate English, customer focus, and ability to work 8-hour shifts.",
    },
    {
      title: "Theme Park Associate",
      category: "Theme Park",
      employer: "Walt Disney World",
      location: "Orlando",
      state: "Florida",
      compensation: 16,
      commitment: 40,
      housing: true,
      interviewType: "Video",
      startDate: "2026-06-12",
      endDate: "2026-09-14",
      deadline: "2026-01-20",
      positionCode: "TP-412",
      benefits: "Free transport, meal discount, second job allowed.",
      description:
        "Operate guest experience points and support crowd flow at attractions.",
      requirements:
        "Comfortable standing long shifts and handling peak-hour communication.",
    },
    {
      title: "Hotel Housekeeper",
      category: "Hotel",
      employer: "Marriott",
      location: "Boston",
      state: "Massachusetts",
      compensation: 17,
      commitment: 38,
      housing: false,
      interviewType: "Phone",
      startDate: "2026-06-18",
      endDate: "2026-10-05",
      deadline: "2026-01-09",
      positionCode: "HK-221",
      benefits: "Second job available, cleaning bonus, schedule flexibility.",
      description:
        "Maintain room cleanliness and support hotel operation quality standards.",
      requirements:
        "Detail-oriented work ethic and physical readiness for active shifts.",
    },
    {
      title: "Server Assistant",
      category: "Restaurant",
      employer: "CityHub Dining",
      location: "Miami",
      state: "Florida",
      compensation: 14,
      commitment: 36,
      housing: false,
      interviewType: "Video",
      startDate: "2026-06-16",
      endDate: "2026-09-30",
      deadline: "2026-01-15",
      positionCode: "SA-553",
      benefits: "Tip pool, food discount, weekend overtime bonus.",
      description:
        "Support service team with guest setup, order prep, and shift operations.",
      requirements:
        "Fast-paced work comfort and basic spoken English for guest interactions.",
    },
  ];
  const seed = templates[suffix % templates.length];
  return {
    id: `OFF-${Date.now()}-${Math.floor(Math.random() * 10000)}-${suffix}`,
    agency,
    ...seed,
    status: "open",
    createdAt: new Date().toISOString(),
    note: "Seasonal Work & Travel role",
  };
}

function normalizeOffer(offer) {
  return {
    interviewType: offer.interviewType || "Video",
    startDate: offer.startDate || "2026-06-15",
    endDate: offer.endDate || "2026-10-01",
    deadline: offer.deadline || "2026-01-15",
    positionCode: offer.positionCode || "GEN-100",
    benefits: offer.benefits || "Work & Travel package benefits included.",
    description:
      offer.description ||
      "Seasonal role in hospitality and service operations.",
    requirements:
      offer.requirements ||
      "Basic English and adaptation to shift-based working schedule.",
    ...offer,
  };
}

export function bootstrapOfferStorage(accounts = []) {
  const agencies = accounts
    .filter((account) => account.role === "agency" || account.role === "admin")
    .map((account) => account.agency);
  const uniqueAgencies = [...new Set(agencies)];
  const existing = getRawOffers();

  if (existing.length === 0) {
    const initialOffers = uniqueAgencies.flatMap((agency, index) => [
      offerTemplate(agency, index * 2),
      offerTemplate(agency, index * 2 + 1),
    ]);
    saveOffers(initialOffers);
    return initialOffers;
  }

  const next = [...existing];
  uniqueAgencies.forEach((agency, index) => {
    const count = next.filter((offer) => offer.agency === agency).length;
    if (count >= 2) return;
    const needed = 2 - count;
    for (let i = 0; i < needed; i += 1) {
      next.push(offerTemplate(agency, index * 10 + i));
    }
  });
  saveOffers(next);
  return next;
}

export function getOffers() {
  return getRawOffers().map(normalizeOffer);
}

export function createOffer(offerInput) {
  const offers = getRawOffers();
  const nextOffer = {
    id: `OFF-${Date.now()}-${Math.floor(Math.random() * 10000)}`,
    status: "open",
    createdAt: new Date().toISOString(),
    ...offerInput,
  };
  const nextOffers = [nextOffer, ...offers];
  saveOffers(nextOffers);
  return nextOffer;
}

export function getOfferDecisions() {
  return getRawDecisions();
}

export function decideOffer({ offerId, studentEmail, decision }) {
  const current = getRawDecisions();
  const filtered = current.filter(
    (item) =>
      !(item.offerId === offerId && item.studentEmail.toLowerCase() === studentEmail.toLowerCase())
  );
  const nextDecision = {
    offerId,
    studentEmail: studentEmail.toLowerCase(),
    decision,
    decidedAt: new Date().toISOString(),
  };
  const next = [nextDecision, ...filtered];
  saveDecisions(next);
  return nextDecision;
}
