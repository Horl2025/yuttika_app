# យុត្តិកា (Yuttika)

ល្បែងសិក្សាច្បាប់កម្ពុជា (Android និង iOS) និងប្រព័ន្ធតាមដានវិសោធនកម្មប្រចាំថ្ងៃ។

## ដំណើរការកម្មវិធី

ត្រូវការ Flutter 3.50 ឡើងទៅ។

```sh
flutter pub get
flutter run
flutter test
flutter build apk --release
flutter build appbundle --release
```

កម្មវិធីទាញទិន្នន័យពី `data/laws_feed.json` ក្នុង Repository `Horl2025/yuttika_app` ដែល**ត្រូវតែជា Public**។
បើប្រើអាសយដ្ឋានផ្សេង៖ `flutter build apk --dart-define=FEED_URL=https://...`

## ទិន្នន័យច្បាប់

`data/laws_feed.json` ជាប្រភពតែមួយ៖ វាត្រូវបានវេចខ្ចប់ក្នុងកម្មវិធីសម្រាប់ប្រើ Offline និងត្រូវបានទាញយកពេលមានអ៊ីនធឺណិត។
ពេលកែ ឬបន្ថែមសំណួរ ត្រូវដំឡើង `feed_version` និង `updated_at` ផង។

ប្រព័ន្ធឃ្លាំមើលមិនបង្ហាញច្បាប់ថ្មីដល់អ្នកប្រើដោយខ្លួនឯងទេ។ វាដាក់តំណក្នុង `pending_detected_links`
ហើយអ្នកត្រូវពិនិត្យ រួចសរសេរចូល `approved_amendments` ឬ `approved_questions`។

## ក្រមទាំងបួន

ផ្ទាំង «ក្រម» អានអត្ថបទពេញពី `data/codes/*.json` ដែលវេចខ្ចប់ក្នុងកម្មវិធី (មិនទាញពីអ៊ីនធឺណិតទេ)។
ឯកសារទាំងនេះបង្កើតដោយ `tool/build_codes.py` ពី PDF ផ្លូវការតាម `source_url` ក្នុងឯកសារនីមួយៗ។ កុំកែវាដោយដៃ។
វិសោធនកម្មដាក់ក្នុង `tool/codes_<id>_additions.json` (`after` បន្ថែមមាត្រា, `replace` ជំនួសមាត្រា) រួចដំណើរការឧបករណ៍ឡើងវិញ។

## ច្បាប់ផ្សេងៗ

ផ្ទាំង «ច្បាប់» នៅរបារខាងក្រោម បង្ហាញច្បាប់ក្រៅពីក្រមទាំងបួន។

- `data/laws/<id>.json`៖ អត្ថបទពេញ (រដ្ឋធម្មនុញ្ញ និងច្បាប់ដែល PDF ផ្លូវការមានអត្ថបទពិត) បង្កើតដោយ `tool/build_laws.py`។
  កុំកែវាដោយដៃ៖ ដាក់វិសោធនកម្មក្នុង `tool/laws_<id>_changes.json` រួចដំណើរការឧបករណ៍ឡើងវិញ។
- `data/laws/index.json`៖ បញ្ជីច្បាប់ដទៃ (`t` ចំណងជើង, `y` ឆ្នាំ, `f` វិស័យ, `u` តំណ PDF ផ្លូវការ, `newer` ឆ្នាំច្បាប់ថ្មីជាង)។
  បញ្ជីនេះកែដោយដៃបាន។ ឯកសារទាំងនោះភាគច្រើនជារូបស្កេន ហើយការអានដោយម៉ាស៊ីនខុសអក្សរប្រហែល 2.5–5% ដូច្នេះមិនដាក់ជាអត្ថបទទេ។

## ប្រព័ន្ធឃ្លាំមើល

GitHub Actions ដំណើរការ `backend/watcher.py` រាល់ថ្ងៃម៉ោង 7 ព្រឹក (ម៉ោងកម្ពុជា)។
បន្ថែម `TELEGRAM_BOT_TOKEN` និង `TELEGRAM_CHAT_ID` ក្នុង Settings > Secrets and variables > Actions ដើម្បីទទួលដំណឹង។

- លើកដំបូង វាកត់ត្រាឯកសារដែលមានស្រាប់ ដោយមិនរាយការណ៍ថាជារបស់ថ្មី។
- បើគេហទំព័រណារារាំង វាប្រាប់តាម Telegram។ បើពិនិត្យមិនបានទាំងអស់ workflow បង្ហាញថាបរាជ័យ។
- GitHub បិទ schedule លើ Repository សាធារណៈដែលគ្មានសកម្មភាព 60 ថ្ងៃ។

សាកល្បង៖ `pip install -r backend/requirements.txt && cd backend && python test_watcher.py`

## Supabase (ស្រេចចិត្ត)

`backend/supabase_schema.sql` បង្កើតតារាង និងសិទ្ធិអាន។ កម្មវិធី និង watcher មិនទាន់ប្រើ Supabase ទេ។

## មុនបង្ហោះលើ Google Play

- បង្កើត upload key ហើយកំណត់ `signingConfig` ក្នុង `android/app/build.gradle.kts` (បច្ចុប្បន្នប្រើ debug key ដែល Play មិនទទួល)។
- ពិនិត្យ `applicationId` (`com.yuttika.yuttika_app`)៖ ក្រោយបង្ហោះហើយ ប្ដូរមិនបានទេ។
- បំពេញ Government Apps Declaration ថាមិនជាប់ពាក់ព័ន្ធនឹងរដ្ឋាភិបាល ហើយដាក់តំណ `.gov.kh` ក្នុងការពិពណ៌នា។
- ភ្ជាប់ Privacy Policy URL សាធារណៈ បំពេញ Data Safety និង Health Apps Declaration។
- គណនីផ្ទាល់ខ្លួនដែលបង្កើតក្រោយ 13 វិច្ឆិកា 2023 ត្រូវមានអ្នកសាកល្បងយ៉ាងតិច 12 នាក់ រយៈពេល 14 ថ្ងៃជាប់គ្នា។

## កំណែ web

`https://yuttika.vercel.app` (Vercel project `yuttika`) បង្ហាញទំព័រ `site/` និងកម្មវិធីនៅ `/play/`។
Workflow `Build web version` បង្កើតវាទៅក្នុង branch `web` រាល់ពេលកូដក្នុង `main` ប្ដូរ។

## រូបក្របសៀវភៅ

`assets/covers/<ឈ្មោះ>.jpg` ជារូបក្រប ឬទំព័រចំណងជើងនៃច្បាប់ដែលបានបោះពុម្ព យកពី <https://library.ncdd.gov.kh/detail/><លេខ>៖

- `penal` 417, `criminal_procedure` 15678, `civil_procedure` 15679, `constitution` 16801, `trafficking` 595,
  `biosafety` 4279, `hiv` 7873 (ទំព័រចំណងជើង), `nbc` 7888 (សៀវភៅធនាគារជាតិ ដែលមានច្បាប់ធនាគារ និងឧបករណ៍អាចជួញដូរបាន)។
- `civil`៖ ទំព័រចំណងជើងក្នុង PDF របស់តុលាការកំពូល (`source_url` ក្នុង `data/codes/civil.json`)។
- ឈ្មោះជាលេខ៖ លេខ NCDD នៃច្បាប់នោះ ហើយ `c` ក្នុង `data/laws/index.json` ចង្អុលទៅវា។

ក្រឹត្យ និងច្បាប់ដែលស្កេនពីឯកសារចុះហត្ថលេខា គ្មានក្របសៀវភៅទេ ដូច្នេះប្រើរូបតំណាងតាមវិស័យ។
