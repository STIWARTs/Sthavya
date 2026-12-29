# STHAVYA development guide

## Scope

Read [the original specification](docs/MvpEngineeringSpecification.md) and the planning documents in `docs/` before changing behavior. The approved implementation boundary is the milestone requested by the project owner. Do not implement later milestones without approval. Preserve the original specification.

## Project layout

- `mobile/` — Flutter Android app, feature views, view models, repositories and services.
- `admin/` — React and TypeScript admin app built with Vite.
- `supabase/migrations/` — ordered PostgreSQL schema and business operations.
- `supabase/functions/api/` — versioned REST entry point.
- `supabase/tests/` — database, API and concurrency tests.
- `docs/` — architecture, API, schema, decisions and implementation plan.

Create directories as their milestones require them. Keep generated platform files with their owning project.

## Design

Before creating or editing any mobile or admin screen, read [the UI/UX design guide](docs/UI_UX_DESIGN_GUIDE.md) and **ADR 08** in [docs/DECISIONS.md](docs/DECISIONS.md). Use explicit STHAVYA tokens (`SthavyaTheme` in Flutter, `@theme` Tailwind CSS v4 variables in admin)—never bare `ColorScheme.fromSeed(...)` alone. Reuse the shared UI components, uniform stroke icons (`lucide_icons_flutter` / `lucide-react`), `flutter_svg` graphics, `skeletonizer` loading placeholders, `Plus Jakarta Sans` + `Inter` typography (with `tabular-nums` for prices/times/distances), and reduced-motion-safe animations (`flutter_animate` on mobile, `motion` on web admin). Keep `DEMO` labels, realistic states, and WCAG AA accessibility intact. Review screen behavior against the documented user journeys.

## Conventions

Use Dart formatting and Flutter lints. Name Dart files in snake_case and types in PascalCase. Use constructor injection and ChangeNotifier for view state. Keep I/O in repositories and services.

Use TypeScript for the admin and Edge Function. Prefer small typed modules and explicit return shapes. Use snake_case for JSON and SQL names. Store money as integer paise and instants as timestamptz. Use the status values and routes in the documented contracts.

Make business changes through versioned migrations. Put booking and block mutations in transactions that follow the listing lock protocol. Treat search availability as advisory. Add tests for changes to pricing, state transitions and scheduling.

## Data and review

Use synthetic demo records and label them DEMO. Do not represent a listing as a real partner or a booking as paid. Do not collect real identity documents or continuous driver location for the demo. Display private access information only in the participating booking workflow. Obtain qualified security and privacy review before a real-data pilot.

## Testing

- Flutter changes require formatting, analysis and relevant unit or widget tests.
- Database changes require a fresh local migration replay and pgTAP tests.
- Schedule changes require concurrent independent-session tests for booking and block conflicts.
- API changes require Deno tests and contract examples. Admin changes require TypeScript checks and Vitest tests.
- Run the milestone's end-to-end smoke scenario when its dependencies are available. Record any checks that could not run.

## Git practices

Work in a focused branch once the repository is initialized. Open a pull request targeting `main` before merging; do not merge changes directly into `main`. Use a clear, human-readable PR title and a description with the purpose, changes, and validation results or limitations. Add a Mermaid flow diagram when it helps explain the change. Merge through the PR after required checks and review are complete.

Review the diff before committing. Keep unrelated changes intact. Use small commits with descriptive messages and include generated application lockfiles. Do not rewrite shared history or commit on behalf of the owner without instruction.

## Definition of Done

The requested milestone meets its acceptance criteria, tests pass or limitations are documented, and documentation matches the behavior. No unrelated feature work is included. Report changed files, commands, results and outstanding decisions for review.
