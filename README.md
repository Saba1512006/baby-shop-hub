# Baby Shop Hub

A shopping app for baby products, built with Flutter and Firebase. Final course project.

<img src="docs/images/home.jpg" alt="Home screen of Baby Shop Hub" width="260">

## Features

- Browse, search and filter products by category and brand
- Product details with customer reviews
- Cart, wishlist and checkout
- Orders and order details
- Sign up, sign in and password reset, with profile and address screens
- Admin screens for the shop

## Tech stack

Flutter, Dart and Firebase (Auth, Firestore)

## Folders

| Folder | What is in it |
|---|---|
| `lib/screens` | Every screen, with `admin`, `orders`, `support` and `user` in folders of their own |
| `lib/models` | Product, order, user, brand, category and review |
| `lib/providers` | State of sign-in, cart and wishlist |
| `lib/services` | Sign-in and reviews on Firebase |

## Run it

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and run `flutter pub get`.
2. Connect a Firebase project of your own with `flutterfire configure`.
3. Run `flutter run`.

## More

The project with pictures: [sabasolves.com/projects/baby-shop-hub](https://sabasolves.com/projects/baby-shop-hub/)  
Other work and contact: [sabasolves.com](https://sabasolves.com)
