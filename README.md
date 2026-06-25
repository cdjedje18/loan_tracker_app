# Loan Tracker

Loan Tracker is a Flutter mobile application for managing personal loans given to clients.

## Data Model

The app uses a relational model in SQLite with these entities:

- client
- loan
- payment

Entity relationships:

- One client has many loan records.
- One loan has many payment records.

Full ERD and schema notes:

- [docs/data-model-erd.md](docs/data-model-erd.md)

## Architecture

- Clean Architecture style separation (domain, data, presentation, core)
- Repository pattern
- Riverpod state management
- SQLite persistence

## Run the App

1. flutter pub get
2. flutter run

## Validate

1. flutter analyze
2. flutter test
