# Pitch In

Pickup football organizer. The person who books the turf uses the Flutter app; players join from a Flutter **web** link shared in WhatsApp, with no install and no login. It covers what happens after booking: who's in, backups, who has paid, and balanced teams.

- Product plan: [docs/PLAN.md](docs/PLAN.md)
- Design guide: [docs/DESIGN.md](docs/DESIGN.md)
- Google sign-in setup: [docs/SETUP.md](docs/SETUP.md)

## Run

```sh
cp env.example.json env.json   # Supabase URL + anon key, Google web client ID
flutter pub get
flutter run --dart-define-from-file=env.json
```

## Database

Migrations live in `supabase/migrations/`.

```sh
supabase link --project-ref <your-project-ref>
supabase db push
```

## Tests

```sh
flutter test
(cd packages/team_balancer && dart test)
```
