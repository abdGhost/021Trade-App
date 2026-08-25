# 021 Trade

021 Trade is a dark-theme Flutter mock trading app built for the trading app. It uses a black/yellow visual style theme, Riverpod state management, and a clean feature-based folder structure.

## Features

- Splash screen with saved-login routing
- Login and register screens with local demo authentication
- Watchlist screen with multiple watchlists, add/remove stocks, reorder, rename, delete, and logout
- Live market screen with search, category filters, sorting, and stock detail navigation
- Stock detail screen with demo chart data, market stats, tabs, and Buy/Sell actions
- Order screen with Buy/Sell, stock selector, Market/Limit/SL/SL-M order type selection, product selection, quantity controls, validation, and order placement
- Holdings screen with portfolio summary, filters, sorting, and P&L display
- Local persistence for watchlists, holdings, orders, wallet balance, registered user, and login state
- Custom app name and launcher icons for Android, iOS, Web, and Windows

## Tech Stack

- Flutter
- Dart
- Riverpod
- GoRouter
- Shared Preferences
- Google Fonts
- Font Awesome Flutter

## Project Structure

```text
lib/
  main.dart
  src/
    app.dart
    core/
      router/
      storage/
      theme/
      constants/
    features/
      auth/
      holdings/
      market/
      order/
      portfolio/
      shell/
      splash/
      stock_detail/
      watchlist/
    shared/
      formatters/
```

## Persistence

The app stores demo data locally using `shared_preferences`.

Saved data includes:

- Registered demo account
- Login/logout state
- Watchlists and selected watchlist
- Portfolio holdings
- Order history
- Wallet balance


## Run

Install dependencies:

```bash
flutter pub get
```

Run the app:

```bash
flutter run
```

Run checks:

```bash
flutter analyze
flutter test
```

## App Name

The display name is set to:

```text
021 Trade
```

