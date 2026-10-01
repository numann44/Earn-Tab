const stateCityMap = [
  { state: "Florida", cities: ["Orlando", "Miami", "Tampa", "Jacksonville"] },
  { state: "New York", cities: ["New York City", "Buffalo", "Albany"] },
  { state: "California", cities: ["Los Angeles", "San Diego", "San Jose"] },
  { state: "Texas", cities: ["Houston", "Dallas", "Austin"] },
  { state: "Massachusetts", cities: ["Boston", "Cambridge", "Worcester"] },
  { state: "Illinois", cities: ["Chicago", "Naperville", "Peoria"] },
  { state: "Virginia", cities: ["Virginia Beach", "Richmond", "Norfolk"] },
  { state: "Colorado", cities: ["Denver", "Boulder", "Colorado Springs"] },
  { state: "Arizona", cities: ["Phoenix", "Scottsdale", "Tucson"] },
  { state: "Washington", cities: ["Seattle", "Tacoma", "Spokane"] },
  { state: "Pennsylvania", cities: ["Philadelphia", "Pittsburgh", "Allentown"] },
  { state: "Ohio", cities: ["Columbus", "Cleveland", "Cincinnati"] },
  { state: "New Jersey", cities: ["Atlantic City", "Newark", "Jersey City"] },
  { state: "South Carolina", cities: ["Charleston", "Myrtle Beach", "Columbia"] },
  { state: "North Carolina", cities: ["Charlotte", "Raleigh", "Greensboro"] },
];

const jobCatalog = [
  { type: "Lifeguarding", baseWage: 18.6, tipRange: [0.5, 2.6] },
  { type: "Housekeeping", baseWage: 16.2, tipRange: [0.3, 1.2] },
  { type: "Server", baseWage: 11.8, tipRange: [6.5, 14.8] },
  { type: "Kitchen Crew", baseWage: 17.4, tipRange: [1.1, 3.4] },
  { type: "Retail Associate", baseWage: 15.8, tipRange: [0.7, 2.3] },
  { type: "Ride Operator", baseWage: 16.9, tipRange: [0.4, 1.6] },
];

const employerBrands = [
  "Sunline Resorts",
  "Blue Harbor Hospitality",
  "AmeriWork Partners",
  "Northstar Lodging",
  "MainStreet Service Co.",
  "Coastal Fun Parks",
  "CityHub Dining Group",
];

const agencies = [
  "Global WAT Agency",
  "Atlas Exchange",
  "Bridge USA WAT",
  "NorthWind Students",
  "BlueRoute Agency",
];

const branches = ["Istanbul HQ", "Ankara", "Izmir", "Bursa", "Antalya"];

const firstNames = [
  "Ava",
  "Noah",
  "Elif",
  "Mert",
  "Lina",
  "Arda",
  "Mia",
  "Efe",
  "Sofia",
  "Kaan",
  "Luca",
  "Duru",
  "Mason",
  "Mina",
];

const lastNames = [
  "Demir",
  "Yilmaz",
  "Kaya",
  "Smith",
  "Brown",
  "Patel",
  "Garcia",
  "Johnson",
  "Taylor",
  "Nguyen",
  "Miller",
];

function seededRandom(seed) {
  const x = Math.sin(seed) * 10000;
  return x - Math.floor(x);
}

function pick(arr, seed) {
  return arr[Math.floor(seededRandom(seed) * arr.length)];
}

function pickNumber(min, max, seed) {
  return min + seededRandom(seed) * (max - min);
}

function dateBetween(seed) {
  const start = new Date("2025-05-10T00:00:00Z").getTime();
  const end = new Date("2026-03-10T00:00:00Z").getTime();
  return new Date(start + seededRandom(seed) * (end - start));
}

export const students = Array.from({ length: 220 }, (_, idx) => {
  const id = idx + 1;
  const stateItem = pick(stateCityMap, id * 1.7);
  const city = pick(stateItem.cities, id * 2.1);
  const job = pick(jobCatalog, id * 2.7);
  const branch = pick(branches, id * 3.3);
  const agency = pick(agencies, id * 3.7);
  const employer = pick(employerBrands, id * 4.2);
  const startDate = dateBetween(id * 5.1);
  const contractedHours = Math.round(pickNumber(30, 46, id * 6.2));
  const actualHoursRaw = contractedHours + pickNumber(-12, 8, id * 7.4);
  const actualHours = Math.max(16, Math.round(actualHoursRaw * 10) / 10);
  const hourlyWage = Math.round((job.baseWage + pickNumber(-1.7, 2.6, id * 8.1)) * 100) / 100;
  const tipsPerHour =
    Math.round(
      pickNumber(job.tipRange[0], job.tipRange[1], id * 9.8) * 100
    ) / 100;
  const weeksWorked = Math.max(
    4,
    Math.min(
      42,
      Math.round((new Date("2026-03-18").getTime() - startDate.getTime()) / (1000 * 60 * 60 * 24 * 7))
    )
  );
  const totalEarnings =
    Math.round((hourlyWage + tipsPerHour) * actualHours * weeksWorked * 100) /
    100;
  const programFee = Math.round(pickNumber(3000, 4300, id * 10.6));
  const overtimeHours = Math.max(
    0,
    Math.round((actualHours - contractedHours) * 10) / 10
  );
  const extraJobsCount = Math.max(1, Math.round(pickNumber(1, 3.4, id * 13.2)));

  return {
    id: `WAT-${String(id).padStart(4, "0")}`,
    name: `${pick(firstNames, id * 11.3)} ${pick(lastNames, id * 12.7)}`,
    state: stateItem.state,
    city,
    agency,
    branch,
    employer,
    jobType: job.type,
    hourlyWage,
    tipsPerHour,
    contractedHours,
    actualHours,
    startDate: startDate.toISOString().slice(0, 10),
    totalEarnings,
    programFee,
    recoveredFee: totalEarnings >= programFee,
    weeklyHours: actualHours,
    overtimeHours,
    extraJobsCount,
  };
});

export const navigationItems = [
  "Dashboard",
  "Student Directory",
  "Offer Management",
  "Employer Rankings",
  "Regional Analytics",
  "AI Insights",
  "Settings",
  "Plan & Access",
];
