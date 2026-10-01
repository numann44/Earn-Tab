const ACCOUNTS_KEY = "earntab_accounts_v2";
const SESSION_KEY = "earntab_session_v2";

function toEmail(value) {
  return String(value || "").trim().toLowerCase();
}

function normalizeAgencyCode(value) {
  return String(value || "")
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9-]/g, "");
}

function parseJSON(raw, fallback) {
  try {
    return JSON.parse(raw);
  } catch {
    return fallback;
  }
}

function generateAgencyCode(agencyName, accounts) {
  const base =
    String(agencyName || "")
      .toUpperCase()
      .replace(/[^A-Z0-9]/g, "")
      .slice(0, 6) || "AGENCY";
  const year = new Date().getFullYear();
  const used = new Set(
    accounts
      .filter((item) => item.role === "agency" || item.role === "admin")
      .map((item) => item.agencyCode)
  );

  let attempt = 0;
  while (attempt < 5000) {
    const suffix = String(Math.floor(100 + Math.random() * 900));
    const candidate = `${base}-${year}-${suffix}`;
    if (!used.has(candidate)) return candidate;
    attempt += 1;
  }
  return `${base}-${year}-${Date.now().toString().slice(-4)}`;
}

export const defaultAccounts = [
  {
    email: "admin@earntab.com",
    password: "Admin123!",
    role: "admin",
    agency: "EarnTab HQ",
    agencyCode: "ADMIN-2026-ALL",
    premium: true,
    displayName: "EarnTab Admin",
  },
  {
    email: "atlas@agency.com",
    password: "Agency123!",
    role: "agency",
    agency: "Atlas Exchange",
    agencyCode: "ATLAS-2026-114",
    premium: false,
    displayName: "Atlas Agency",
  },
  {
    email: "global@agency.com",
    password: "Agency123!",
    role: "agency",
    agency: "Global WAT Agency",
    agencyCode: "GLOBAL-2026-212",
    premium: false,
    displayName: "Global WAT",
  },
  {
    email: "bridge@agency.com",
    password: "Agency123!",
    role: "agency",
    agency: "Bridge USA WAT",
    agencyCode: "BRIDGE-2026-309",
    premium: true,
    displayName: "Bridge USA",
  },
  {
    email: "student@sample.com",
    password: "Student123!",
    role: "student",
    agency: "Global WAT Agency",
    agencyCode: "GLOBAL-2026-212",
    premium: false,
    displayName: "Sample Student",
  },
];

function normalizeAccount(account, allAccounts) {
  const role = account.role === "student" ? "student" : account.role === "admin" ? "admin" : "agency";
  const email = toEmail(account.email);
  const agency = String(account.agency || "").trim();

  let agencyCode = normalizeAgencyCode(account.agencyCode);
  if ((role === "agency" || role === "admin") && !agencyCode) {
    agencyCode = generateAgencyCode(agency, allAccounts);
  }

  return {
    email,
    password: String(account.password || ""),
    role,
    agency: agency || "Unknown Agency",
    agencyCode,
    premium: role === "student" ? false : !!account.premium || role === "admin",
    displayName: String(account.displayName || agency || email),
  };
}

function getStoredAccountsRaw() {
  if (typeof window === "undefined") return [...defaultAccounts];
  const raw = window.localStorage.getItem(ACCOUNTS_KEY);
  if (!raw) return [...defaultAccounts];
  const parsed = parseJSON(raw, []);
  return Array.isArray(parsed) ? parsed : [...defaultAccounts];
}

function saveAccounts(accounts) {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(ACCOUNTS_KEY, JSON.stringify(accounts));
}

function buildSessionUser(account) {
  return {
    email: account.email,
    role: account.role,
    agency: account.agency,
    agencyCode: account.agencyCode || "",
    premium: !!account.premium,
    displayName: account.displayName || account.agency,
  };
}

export function getAllAccounts() {
  return getStoredAccountsRaw();
}

export function bootstrapAuthStorage() {
  const existing = getStoredAccountsRaw();
  const normalized = existing.map((item) => normalizeAccount(item, existing));

  const byEmail = new Map(normalized.map((item) => [item.email, item]));
  defaultAccounts.forEach((item) => {
    const email = toEmail(item.email);
    if (!byEmail.has(email)) {
      const next = normalizeAccount(item, [...byEmail.values()]);
      byEmail.set(email, next);
    }
  });

  const finalAccounts = [...byEmail.values()];
  saveAccounts(finalAccounts);
  return finalAccounts;
}

export function getSessionUser() {
  if (typeof window === "undefined") return null;
  const raw = window.localStorage.getItem(SESSION_KEY);
  if (!raw) return null;
  return parseJSON(raw, null);
}

export function setSessionUser(user) {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(SESSION_KEY, JSON.stringify(user));
}

export function clearSessionUser() {
  if (typeof window === "undefined") return;
  window.localStorage.removeItem(SESSION_KEY);
}

export function loginUser({ email, password, accountType }) {
  const accounts = bootstrapAuthStorage();
  const normalizedEmail = toEmail(email);

  const account = accounts.find(
    (item) => item.email === normalizedEmail && item.password === password
  );
  if (!account) return { ok: false, error: "INVALID_CREDENTIALS" };

  const wantsStudent = accountType === "student";
  if (wantsStudent && account.role !== "student") {
    return { ok: false, error: "ACCOUNT_TYPE_MISMATCH" };
  }
  if (!wantsStudent && account.role === "student") {
    return { ok: false, error: "ACCOUNT_TYPE_MISMATCH" };
  }

  const sessionUser = buildSessionUser(account);
  setSessionUser(sessionUser);
  return { ok: true, user: sessionUser };
}

export function registerAgency({ email, password, agency, displayName }) {
  const normalizedEmail = toEmail(email);
  const agencyName = String(agency || "").trim();
  if (!normalizedEmail || !password || !agencyName) {
    return { ok: false, error: "MISSING_FIELDS" };
  }

  const accounts = bootstrapAuthStorage();
  const exists = accounts.some((item) => item.email === normalizedEmail);
  if (exists) return { ok: false, error: "EMAIL_EXISTS" };

  const agencyCode = generateAgencyCode(agencyName, accounts);
  const account = normalizeAccount(
    {
      email: normalizedEmail,
      password,
      role: "agency",
      agency: agencyName,
      agencyCode,
      premium: false,
      displayName: displayName?.trim() || agencyName,
    },
    accounts
  );

  const nextAccounts = [...accounts, account];
  saveAccounts(nextAccounts);

  const sessionUser = buildSessionUser(account);
  setSessionUser(sessionUser);
  return { ok: true, user: sessionUser };
}

export function registerStudent({ email, password, displayName, agencyCode }) {
  const normalizedEmail = toEmail(email);
  const normalizedCode = normalizeAgencyCode(agencyCode);
  const name = String(displayName || "").trim();
  if (!normalizedEmail || !password || !name || !normalizedCode) {
    return { ok: false, error: "MISSING_FIELDS" };
  }

  const accounts = bootstrapAuthStorage();
  const exists = accounts.some((item) => item.email === normalizedEmail);
  if (exists) return { ok: false, error: "EMAIL_EXISTS" };

  const agencyAccount = accounts.find(
    (item) => (item.role === "agency" || item.role === "admin") && item.agencyCode === normalizedCode
  );
  if (!agencyAccount) return { ok: false, error: "INVALID_AGENCY_CODE" };

  const studentAccount = normalizeAccount(
    {
      email: normalizedEmail,
      password,
      role: "student",
      agency: agencyAccount.agency,
      agencyCode: agencyAccount.agencyCode,
      displayName: name,
      premium: false,
    },
    accounts
  );

  const nextAccounts = [...accounts, studentAccount];
  saveAccounts(nextAccounts);
  const sessionUser = buildSessionUser(studentAccount);
  setSessionUser(sessionUser);
  return { ok: true, user: sessionUser };
}

export function upgradeAgencyPlan(userEmail) {
  const normalizedEmail = toEmail(userEmail);
  const accounts = bootstrapAuthStorage();
  const nextAccounts = accounts.map((item) => {
    if (item.email !== normalizedEmail) return item;
    if (item.role !== "agency") return item;
    return { ...item, premium: true };
  });
  saveAccounts(nextAccounts);

  const updated = nextAccounts.find((item) => item.email === normalizedEmail);
  if (!updated) return getSessionUser();
  const nextSession = buildSessionUser(updated);
  setSessionUser(nextSession);
  return nextSession;
}
