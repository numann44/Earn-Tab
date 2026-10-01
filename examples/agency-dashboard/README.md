# EarnTab agency dashboard prototype

A React interface exploring Work and Travel agency workflows: regional summaries, employer comparisons, student views, offer management, and plan selection.

This example uses fictional records from `src/data/mockData.js`. Accounts, sessions, offers, and plan changes are stored in the browser. It does not authenticate against a server, charge payments, or read the mobile app's Firestore database. The “AI insights” view is a prototype interface, not a deployed ML service.

## Run

With Node.js 22:

```sh
npm ci
npm run dev
```

Open the local URL printed by Vite. Select the Agency account type and use the fictional demo login `admin@earntab.com` / `Admin123!`. Do not enter a real password. Clearing this example's local storage resets its browser-only state.

```sh
npm run build
npm run preview
```

## Structure

```text
src/
  App.jsx                 View composition and local application state
  components/auth/        Prototype account screens
  components/dashboard/   Dashboard shell and navigation
  components/sections/    Agency and analytics views
  components/student/     Student portal
  components/ui/          Reusable interface components
  data/mockData.js        Fictional demonstration records
  lib/                    Browser-storage helpers and formatting
```

The prototype retains its original English/Turkish interface copy. Repository documentation is in English. A production implementation would need server authentication, authorization, validated data access, and an entitlement backend before exposing private data or paid features.

The `d3-color` override selects the patched 3.1.x line for the map/chart dependency tree. The dashboard bundle and map view were checked with this override.
