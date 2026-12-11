# AdoptaPet — frontend

Angular 22 · Angular Material 3 · Material Symbols · Vitest · ESLint + Prettier.

Web client of the AdoptaPet microservices. It only talks to the API Gateway. `npm start` uses the gateway
published on Oracle Cloud (`https://148-116-104-143.sslip.io/api`, see `src/environments/environment.oracle.ts`);
`npm run start:local` uses a local backend (`http://localhost:8080/api`). Both accept CORS from `http://localhost:4200`. The UI follows the Figma file "AdoptaPet — Vistas por rol".

## Requirements

* Node **22.22.3+** (or 24.15+). The folder has an `.nvmrc`: run `nvm use`.
* Only for `npm run start:local`: the backend running locally (see `../adoptapet-backend/README.md`).

## Run

```sh
nvm use
npm install
npm start            # http://localhost:4200, against the Oracle Cloud API
```

| Script | What it does |
|---|---|
| `npm start` | Dev server with reload, against the Oracle Cloud API |
| `npm run start:local` | Same, against the local backend (`localhost:8080`) |
| `npm run build` | Production build in `dist/` (fails on budget errors) |
| `npm test` | Unit tests (Vitest) |
| `npm run lint` | angular-eslint (TypeScript + template accessibility rules) |
| `npm run format` / `format:check` | Prettier |

The API URL lives in `src/environments/environment*.ts` (`apiUrl` and `apiOrigin`, used to build pet image URLs).

## Structure

```
src/
├── app/
│   ├── core/                 # singletons, no UI
│   │   ├── api/              # one service per backend resource (every endpoint of the API is here)
│   │   ├── auth/             # AuthStore (session signals), Auth (login/register/logout/expiry), guards, JWT
│   │   ├── http/             # interceptors: auth (Bearer), loading (progress bar), error (ProblemDetail → ApiError)
│   │   ├── errors/           # ApiError, Spanish messages for backend errors, form server errors, ErrorHandler
│   │   ├── i18n/labels.ts    # Spanish labels and tones for every enum (gender agreement: "Sana" / "Sano")
│   │   ├── models/           # TypeScript interfaces identical to the backend DTOs
│   │   ├── routing/          # "<page> · AdoptaPet" title strategy
│   │   ├── storage/          # safe localStorage access
│   │   ├── ui/               # Notify (snackbar), Loading, Theme (light/dark)
│   │   └── utils/            # multipart FormData, protected file download
│   ├── shared/               # reusable UI: page-hero (home, catalog), page-header, pet-card, pet-photo, field-error, empty/error states,
│   │                         # skeletons, coming-soon; pipes (petAge, limaDate); validators
│   │                         # shared/profile: ProfileEditor + fields used by both "Mi perfil" pages
│   ├── layouts/
│   │   ├── site-layout/      # visitor + adopter: top bar of the Figma, mobile menu
│   │   └── staff-layout/     # WORKER + ADMIN: side menu (drawer on mobile), menu items by role
│   ├── features/             # pages, lazy loaded by area
│   │   ├── public/           # home, pet-catalog, pet-detail
│   │   ├── auth/             # login, register (2 steps)
│   │   ├── adopter/          # apply (wizard), my-applications, application-detail, notifications, profile
│   │   ├── staff/            # dashboard (Panel), pets (list + form), applications (list, review, schedule dialog), delivery-calendar, adopters, users
│   │   └── errors/           # 403 / 404
│   ├── app.config.ts         # router, HTTP + interceptors, locale es-PE, Material defaults, icons
│   └── app.routes.ts
├── environments/
└── styles/                   # global styles (see Theme)
```

## Routes

| Route | Who | Status |
|---|---|---|
| `/inicio` (`/` redirects here), `/pets`, `/pets/:id` | everyone | ✅ built |
| `/login`, `/register` | visitors only (`guestGuard`) | ✅ built |
| `/apply/:petId` (4 steps + "sent"), `/my-applications`, `/my-applications/:id`, `/notifications`, `/profile` | ADOPTER | ✅ built |
| `/staff/dashboard` (Panel), `/staff/pets`, `pets/new`, `pets/:id/edit`, `/staff/applications`, `applications/:id` (review), `applications/:id/approve`, `/reject`, `/reschedule`, `/cancel`, `/signed-act`, `pets/:id/deactivate`, `delivery-calendar`, `adopters`, `adopters/:id`, `users`, `profile` | ADMIN, WORKER | ✅ built |
| `/staff/workers`, `/staff/workers/new`, `/staff/workers/:id/edit` | ADMIN | ✅ built (workers: list, create, edit) |
| `/staff/users/:id/edit`, `/staff/users/:id/deactivate`, `/staff/applications/:id/contingency` | ADMIN | ✅ built (edit any account) |
| `/staff/reports` | ADMIN | ✅ built (general PDF report with filters) |
| `/forbidden`, `/session-expired`, `**` | everyone | ✅ built |

After login an adopter goes to `returnUrl` or the catalog, staff to `/staff/dashboard` (as in the Figma). The session
is stored in `localStorage` and closed automatically when the JWT expires (there is no refresh token).

## Theme

All design values come from the Figma and live in **`src/styles/_tokens.scss`** as CSS custom properties, each one with
its light and dark value (`light-dark()`). Angular Material reads the same tokens (`_theme.scss`), so changing a color
there changes the whole app.

| File | Content |
|---|---|
| `_tokens.scss` | colors, status colors, font sizes, radii, spacing, shadows, layout sizes |
| `_theme-colors.scss` | M3 palettes generated with `ng generate @angular/material:theme-color` from `#541DCE` |
| `_theme.scss` | Material theme + overrides (buttons, progress bar) |
| `_breakpoints.scss` | `bp.up(bp.$md)` mixin for component styles (no CSS output) |
| `_base.scss`, `_forms.scss`, `_utilities.scss` | reset, form fields of the design, shared blocks (`.ap-card`, `.ap-banner`, `.ap-tone`) |

Light mode is the default (the design). The sun/moon button switches to dark and remembers the choice.

The home illustration is `public/images/hero-pets.png` (454×272, cropped from a design screenshot). Replace it with
the asset exported from Figma at 2x (908×544) keeping the same name.

## Conventions

* Standalone components, signals, `inject()`, `input()`/`output()`, new control flow, typed reactive forms.
  Angular 22 is zoneless and `OnPush` by default, so components do not declare it.
* File names follow the Angular 20+ style guide (`pet-card.ts`, `auth-guards.ts`, `pet-age-pipe.ts`).
* Components never use `HttpClient`: they call `core/api` services and read with `rxResource`.
  Read a resource inside a `computed` with `valueOf(resource)` (`shared/utils/resource.ts`): `resource.value()`
  throws when the request failed.
* Code in English, UI text in Spanish (Peru). Dates with the `limaDate` pipe (`America/Lima`, UTC-5).
* A `<form (ngSubmit)>` always needs `[formGroup]`: without it Angular does not handle the submit and the browser
  reloads the page (it happened in the first version of the dialogs).
* Form fields use the design's own inputs (`.ap-field` / `.ap-input`, label above). Material is used for buttons,
  icons, menus, side nav, snackbar and progress bar.
* Errors: the interceptor handles 401 (logout), 403, connection and 5xx; each screen shows 400/404/409 next to the
  form. Validation errors from the backend are put on the matching field.
