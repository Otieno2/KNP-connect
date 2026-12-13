# KNP-connect

A student-focused social networking web application built around campus communities. The project brings together a feed, profiles, discovery, messaging and student-group features in one React application.

> **Project status:** Personal/learning project. Features that depend on Supabase require a configured backend. This repository should not be interpreted as an officially operated Kisii National Polytechnic service.

## What it includes

The current frontend includes routes and components for:

- **Authentication and protected pages** using Supabase Auth.
- **Home/feed** with posts and author information.
- **Post interactions** including likes/reactions and comments.
- **Profiles** for the signed-in user and other users.
- **Discover** and campus group interfaces.
- **Messaging and chat** screens.
- **Stories and short-form video** interface routes.
- **Notifications** and an admin-only page.
- Responsive navigation components for smaller screens.

The post hooks query Supabase tables for posts, profiles, likes and comments. Availability and behaviour of each feature depend on the database schema, access policies, storage configuration and deployed backend.

## Technology

- React 18 + TypeScript
- Vite
- Supabase (authentication and database client)
- TanStack Query
- React Router
- Tailwind CSS and shadcn/ui components
- Capacitor dependencies are included for potential mobile packaging

## Screenshots

The repository currently contains campus artwork, not verified captures of the running application. I have deliberately not labelled artwork as an application screenshot. Add genuine screenshots of the running app here after configuring the backend:

| Screen | Suggested file |
| --- | --- |
| Feed / home | `docs/screenshots/feed.png` |
| Discover / groups | `docs/screenshots/discover.png` |
| Profile | `docs/screenshots/profile.png` |
| Messages | `docs/screenshots/messages.png` |

## Run locally

### Requirements

- Node.js 18 or newer
- npm
- A Supabase project for authentication and data-backed features

### 1. Clone and install

```bash
git clone https://github.com/Otieno2/KNP-connect.git
cd KNP-connect
npm install
```

### 2. Configure environment variables

Create a `.env.local` file in the project root:

```env
VITE_SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Use the URL and publishable/anon key from your own Supabase project. Do not commit private service-role keys or other secrets.

### 3. Start the development server

```bash
npm run dev
```

Vite prints the local URL in the terminal (usually `http://localhost:5173`).

### 4. Check the production build

```bash
npm run lint
npm run typecheck
npm test
npm run build
```

## Backend configuration

The application expects Supabase tables and policies for the entities used in the source, including profiles, user roles, posts, likes, comments, conversations, messages and notifications. The generated database types are in `src/integrations/supabase/types.ts`.

A fresh Supabase project will not automatically contain the required schema or row-level security policies. The SQL migrations are version-controlled in `supabase/migrations`. After creating a Supabase project and configuring the CLI, apply them with:

```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

The migration `20261213000000_harden_rls_policies.sql` tightens row- and column-level permissions for profiles, conversations, memberships, messages, notifications, reports, posts and comments. It also moves conversation timestamp updates into a database trigger. A frontend deployment does not apply database migrations automatically. Never disable row-level security as a shortcut.

## Repository layout

```text
src/
  components/       Shared UI and navigation components
  contexts/         Authentication context
  hooks/            Data hooks for posts, stories, messages, etc.
  integrations/     Supabase client and generated database types
  pages/            Application routes and screens
  test/             Vitest setup and example test
```

## Current limitations

- A configured Supabase backend is required for real user accounts and persisted social data.
- This README describes source-code functionality; it does not claim that every route has been production-tested.
- No live public service or institutional affiliation is implied.
- Capture and add real UI screenshots after setting up a test backend.

## Author

**Otieno Felix Opiyo** — [GitHub](https://github.com/Otieno2)
