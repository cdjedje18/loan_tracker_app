# Loan Tracker Data Model (ERD)

This ERD reflects the current SQLite schema implemented in the app.

```mermaid
erDiagram
    client ||--o{ loan : has
    loan ||--o{ payment : has

    client {
        INTEGER id PK
        TEXT full_name
        TEXT phone_number
        TEXT address
        TEXT notes
        TEXT created_at
    }

    loan {
        INTEGER id PK
        INTEGER client_id FK
        REAL principal_amount
        REAL interest_rate
        REAL total_amount
        REAL remaining_balance
        TEXT start_date
        TEXT due_date
        TEXT status
        TEXT notes
        TEXT created_at
    }

    payment {
        INTEGER id PK
        INTEGER loan_id FK
        REAL amount
        TEXT payment_date
        TEXT notes
        TEXT created_at
    }
```

## Relationship Rules

- One client can have many loan records.
- One loan belongs to exactly one client.
- One loan can have many payment records.
- One payment belongs to exactly one loan.

## Foreign Keys

- loan.client_id references client.id with ON DELETE CASCADE.
- payment.loan_id references loan.id with ON DELETE CASCADE.

## Status Rule Source

Loan status is computed by business logic and stored in loan.status:

- ACTIVE: remaining_balance > 0 and current date is on or before due_date.
- COMPLETED: remaining_balance <= 0.
- OVERDUE: remaining_balance > 0 and current date is after due_date.
