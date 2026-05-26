# UtangMo!

UtangMo! is a simple Flutter CRUD app for sari-sari store utang tracking. It lets store owners create, view, update, record partial payments, review payment history, filter paid/unpaid balances, add notes, see due-date warnings, and delete customer utang records.

## Project Structure

- `lib/models/debt.dart` - data model, balance helpers, notes, payment totals, and copy method.
- `lib/models/payment_record.dart` - one payment entry with amount, date, and note.
- `lib/services/debt_storage_service.dart` - SQLite database setup, table creation, and CRUD logic.
- `lib/screens/debt_list_screen.dart` - main list, filters, partial payment dialog, payment history dialog, delete dialog, SnackBars, and navigation.
- `lib/screens/debt_form_screen.dart` - add/edit form with validation, due date picker, and optional notes.
- `lib/widgets/` - reusable UI pieces for cards, list rows, and empty states.
- `lib/utils/` - small currency and date formatting helpers.

## Course Concepts Used

- Chapter 6: `Scaffold`, `AppBar`, `SafeArea`, forms, validation, buttons, icons, and decorated containers.
- Chapter 7: `AnimatedSwitcher` and smooth visual updates.
- Chapter 8: `Navigator.push`, `Navigator.pop`, and passing data between screens.
- Chapter 9: `ListView.separated`, `Card`, and `Dismissible`.
- Chapter 10: composed layouts with `Row`, `Column`, `Wrap`, `Expanded`, `Padding`, and constraints.
- Chapter 11: taps, swipe actions, dialogs, and SnackBar feedback.
- Chapter 13: local persistence, model classes, sorted local data, date picking, and form-based editing.

## Run

```bash
flutter pub get
flutter run
```

## Check

```bash
flutter analyze
flutter test
```
