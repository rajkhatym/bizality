# Bizality Ofisi kwenye iPhone

App imeandaliwa kwa iPhone (iOS 13 au zaidi):

- **Jina kwenye skrini ya nyumbani:** Bizality Ofisi
- **Ikoni:** herufi "B" nyeupe juu ya rangi nyeusi
- **Ruhusa:** kamera na Picha (kwa risiti za mzigo). Maelezo ya ruhusa yameandikwa kwa Kiswahili.
- **Mkao:** wima tu kwenye iPhone. iPad inazunguka pande zote.
- **Muonekano wa iOS:**
  - Kurudi nyuma kwa kutelezesha kidole kutoka ukingo wa kushoto.
  - Action sheet ya Apple kwa kuchagua picha.
  - Mtetemo mdogo (haptics) unapotuma ujumbe, ku-post order, au order inapobadilika hali.

## 1. Build ya kila push (GitHub Actions)

Workflow `.github/workflows/build-ios.yml` inajenga app kwenye Mac ya GitHub kila unapo-push kwenye `main` au `claude/ofisi-app`. Inafanya hatua hizi:

1. `flutter analyze` na `flutter test`
2. `flutter build ios --release --no-codesign`
3. Inahifadhi `Bizality-Ofisi-unsigned.ipa` kama artifact. Unaipata kwenye **Actions → Build iOS → Artifacts**.

Ili build iunganishwe na Supabase halisi, ongeza secrets mbili kwenye **Settings → Secrets and variables → Actions**:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

Zisipokuwepo, build inakuwa toleo la demo.

## 2. Kuiweka kwenye iPhone

`.ipa` hii **haijasainiwa**, kwa hiyo iPhone haitaikubali moja kwa moja. Kuna njia mbili.

### a) Haraka, bila malipo: kwa majaribio yako mwenyewe

1. Pakua `.ipa` kutoka Actions.
2. Isaini na uiweke kwenye iPhone kwa **Sideloadly** au **AltStore** (Windows au Mac), ukitumia Apple ID yako ya kawaida.
3. Kumbuka kwamba Apple ID ya bure inaruhusu app kufanya kazi kwa **siku 7**. Baada ya hapo unaisaini upya.

### b) Kwa wafanyakazi wote: TestFlight au App Store

1. Jisajili kwenye **Apple Developer Program**. Gharama ni $99 kwa mwaka.
2. Kwenye Mac yenye Xcode, endesha:
   ```bash
   flutter build ipa --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
   ```
   Kisha pakia `build/ios/ipa/*.ipa` kwa app ya **Transporter**, au fungua `build/ios/archive/Runner.xcarchive` kwenye Xcode na uchague **Distribute App**.
3. Kwenye App Store Connect, waongeze wafanyakazi kwenye **TestFlight**. Watapata app kupitia app ya TestFlight, na itajisasisha yenyewe.

Bundle ID ya sasa ni `com.fitnessempire.bizalityV2`. Ukitaka nyingine, kwa mfano `com.bizality.ofisi`, ibadilishe kwenye Xcode (**Runner → Signing & Capabilities**) **kabla** ya kupakia mara ya kwanza, kwa sababu haibadiliki baadaye kwenye App Store.

Ukishakuwa na akaunti ya Apple Developer, workflow inaweza kupanuliwa ipakie kwenye TestFlight yenyewe kila push. Hatua hiyo inahitaji secrets za cheti (certificate) na App Store Connect API key.
