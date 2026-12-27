# gauOrdu

[Euskara](README.md) · [English](README-en.md) · [Castellano](README-es.md)

iPhonerako gau-mahaiko erlojua, SwiftUI-rekin egina. Ordua eta data gorri apal batean erakusten ditu hondo beltzean, tokiko tenperaturarekin eta konfiguratzeko bi ordutegirekin batera:

- 02:30–04:00
- 05:30–07:00

Konfiguratutako ordutegietatik kanpo, aplikazioak pantaila guztiz beltza erakusten du. Aplikazioa lehen planoan irekita dagoen bitartean, pantaila automatikoki blokeatzea eragozten du; iOSek ez du uzten aplikazio batek pantaila itzali eta berriro pizten iPhoneak Always-On Display funtziorik ez badu. Erlojua aktibo dagoenean, sistemaren distira gutxienekora jaits dezake, eta aplikaziotik irtetean aurreko maila berrezarri; erlojuaren gorriaren intentsitatea bereizita doitu daiteke.

## Xcode-n irekitzea

1. Sortu proiektua: `xcodegen generate`
2. Ireki `AOD.xcodeproj`.
3. Hautatu zure iPhonea eta sinadura-talde bat **Signing & Capabilities** atalean.
4. Exekutatu aplikazioa. **Ezarpenak > Eguraldia eta kokapena** atalean, aukeratu zure kokapena erabiltzea (baimena **Baimendu kokapena** sakatzean eskatuko da) edo bilatu hiri bat eskuz. Kokapena erabiltzeko baimena lehenago ukatu baduzu, erabili **Ireki iOS-en ezarpenak**.

Proiektuak iOS 17 edo berriagoa behar du. Interfazea gaztelaniaz, euskaraz eta ingelesez dago; aukeratu hizkuntza bat aplikazioaren ezarpenetan, edo erabili sistemaren hizkuntza. Tenperatura Open-Meteotik lortzen da, gutxi gorabeherako koordenatuekin (bi dezimaletara biribilduta); Interneteko konexioa eta kokapen-baimena edo eskuz hautatutako hiri bat behar dira. Simulatzaileak macOS-en konfiguratutako sarea eta proxya erabiltzen ditu.

gauOrdu aplikazioaren kodea [MIT lizentziapean](./LICENSE) dago. Open-Meteoren eguraldi-datuak [CC BY 4.0](https://open-meteo.com/en/licence) lizentziaren mende daude; aplikazioaren ezarpenetan datuen aitortza eta esteka agertzen dira.

## Kargagailua konektatzean irekitzea

**Lasterbideak > Automatizazio pertsonala** atalean, sortu **Kargagailua > Konektatzen da** automatizazioa, eta gehitu **Ireki aplikazioa > gauOrdu** ekintza. iOSek berrespena eskatzen badu, hautatu **Exekutatu berehala**. Automatizazioak ezin du iPhonea desblokeatu, ezta iOSek autentifikazioa eskatzen badu aplikazioa ireki ere.

Aplikazioa irekita dagoela, sakatu pantaila beltza ordutegiak aldatzeko. Ezarpenetan, erloju digitala, analogikoa edo biak aukera ditzakezu; pantaila horizontalean finkatu edo biraketa automatikoa gaitu; eta **Probatu** erabili diseinua ordutegitik kanpo ikusteko. Ezarpenen botoia ere agertzen da erloju aktibo dagoen tarteetan.

## Probak

`xcodebuild test -project AOD.xcodeproj -scheme AOD -destination 'platform=iOS Simulator,name=iPhone 17e'`

Simulatzaile hori instalatuta ez badago, aukeratu Xcode-n eskuragarri dagoen bat edo exekutatu `xcodebuild -showdestinations`.
