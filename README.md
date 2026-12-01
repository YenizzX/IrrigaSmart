# IrrigaSmart — Protótipo Flutter

Protótipo multiplataforma em Flutter/Dart para Android e Windows.

## Requisitos
- Flutter SDK instalado e configurado
- Android Studio (para compilar Android)
- Visual Studio com workload "Desktop development with C++" (para compilar Windows)

## Executar
Na pasta do projeto:

```bash
flutter pub get
flutter run
```

## Android
Conecte um dispositivo Android com depuração USB ativada ou inicie um emulador:
```bash
flutter run -d android
```
Para gerar APK:
```bash
flutter build apk --release
```
O APK ficará em `build/app/outputs/flutter-apk/app-release.apk`.

## Windows
Ative o suporte a desktop no Flutter e compile em um Windows:
```bash
flutter config --enable-windows-desktop
flutter run -d windows
```
Para gerar executável:
```bash
flutter build windows --release
```

## O que está implementado
- Dashboard responsivo com navegação inferior no celular e NavigationRail no desktop
- Recomendações demonstrativas LIGAR, MANTER e DESLIGAR
- Explicação da recomendação com leituras fictícias
- Registro de decisão, justificativa e desfazer
- Histórico de decisões em memória durante a sessão
- Cadastro, edição e ativação/desativação de pivôs
- Simulação visual do modo offline

## Limitações do protótipo
- Não possui backend, autenticação real ou sincronização entre dispositivos.
- Os dados são fictícios e não devem ser usados para controlar irrigação real.
- Persistência local ainda não foi ligada a banco de dados.

Próxima etapa: persistência local (SQLite/Isar), autenticação e integração Supabase conforme os requisitos do projeto.
