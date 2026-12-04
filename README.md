# Exolve Flutter Voice Demo

## Зачем

Это приложение показывает возможности [Exolve Flutter Voice SDK](https://pub.dev/packages/exolve_voice_sdk) для интегрирования функциональности телефонных звонков в вашем приложении. В приложении можно принимать и инициировать телефонные звонки с помощью платформы [Exolve](https://exolve.ru). Для использования этой функциональности необходимо зарегистрироваться на платформе и получить логин и пароль для доступа к API.

## Предварительно настроенное окружение

Для сборки с версиями зависимостей из `pubspec.lock` используйте Flutter 3.47.0 или новее с Dart от 3.13 до 4.0. Из корня проекта выполните:

```sh
flutter pub get
```

## Сборка приложения под iOS

1. Включите Swift Package Manager командой `flutter config --enable-swift-package-manager`.
2. Для запуска на симуляторе iOS 15.0 или новее выполните `flutter run` и выберите симулятор.
3. Для запуска на устройстве откройте `ios/Runner.xcworkspace` в Xcode. Во вкладке **Signing & Capabilities** выберите свою команду для подписи приложения и настройте **Push Notifications**.

## Сборка и запуск приложения под Android

Для сборки нужны JDK 17 и Android SDK 36.

1. Добавьте в `~/.gradle/gradle.properties` данные для доступа к GitHub Packages:

```text
gpr.user=YOUR_GITHUB_USERNAME
gpr.key=YOUR_GITHUB_TOKEN
```

2. Укажите в `android/keystore.properties` параметры своего Android-ключа `storeFile`, `storePassword`, `keyAlias` и `keyPassword`. Для тестовой сборки можно использовать ключ отладочной подписи.
3. Запустите сборку под Firebase:

```text
flutter run --flavor google
```
Для сборки под HMS выполните:

```text
flutter run --flavor huawei
```
для сборки под HMS.
