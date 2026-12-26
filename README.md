# Baby Shop Hub

A shopping app for baby products, built with Flutter and Firebase. Final course project.

| Home | Products | Category | Explore |
|---|---|---|---|
| <img src="docs/images/home.jpg" alt="Home screen" width="200"> | <img src="docs/images/products.jpg" alt="Featured products" width="200"> | <img src="docs/images/category.jpg" alt="Products of one category" width="200"> | <img src="docs/images/explore.jpg" alt="Explore screen with collections" width="200"> |

## Features

- Browse, search and filter products by category and brand
- Product details with customer reviews
- Cart, wishlist and checkout
- Orders and order details
- Sign up, sign in and password reset, with profile and address screens
- Admin screens for the shop

## Tech stack

- Flutter and Dart
- Firebase Authentication and Cloud Firestore
- Provider for state
- fl_chart for charts, Lottie for animation

## Folders

| Folder | What is in it |
|---|---|
| `lib/screens` | Every screen, with `admin`, `orders`, `support` and `user` in folders of their own |
| `lib/models` | Product, order, user, brand, category and review |
| `lib/providers` | State of sign-in, cart and wishlist |
| `lib/services` | Sign-in and reviews on Firebase |

## Getting started

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and run `flutter pub get`.
2. Connect a Firebase project of your own with `flutterfire configure`.
3. Run `flutter run`.
