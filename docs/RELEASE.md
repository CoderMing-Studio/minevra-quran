# Yayın ve Termux ile GitHub'a Yükleme Kılavuzu

Bu kılavuz, bilgisayarsız ortamda (Android üzerinde **Termux**) `CoderMing-Studio/minevra-quran` uygulamasının ilk imzalı release APK'sını ve `CoderMing-Studio/minevra-quran-data` içerik paketlerini GitHub Actions üzerinden yayınlamak için gereken tüm adımları sırasıyla anlatır.

> **Sabit Kimlikler (Değiştirilmez):**
> - Uygulama reposu: `CoderMing-Studio/minevra-quran` (yerel klasör: `~/minevraquran`)
> - Veri reposu: `CoderMing-Studio/minevra-quran-data` (yerel klasör: `~/minevra-quran-data`)
> - Android `applicationId`: `com.coderming.minevraquran`

---

## 1. Termux Hazırlığı

Termux'u açıp paket listesini güncelleyin ve gerekli araçları (`git`, `openjdk-17` — `keytool` için, `gh` — GitHub CLI) kurun:

```bash
pkg update && pkg upgrade -y
pkg install -y git openjdk-17 gh
```

Kurulumu doğrulayın:

```bash
git --version
keytool -help | head -n 3
gh --version
```

---

## 2. GitHub Girişi (`gh auth login`)

GitHub hesabınızla etkileşimli olarak oturum açın (tarayıcı veya Kişisel Erişim Token'ı / PAT ile):

```bash
gh auth login
```

Önerilen seçimler:
1. `GitHub.com`
2. `HTTPS`
3. `Authenticate Git with your GitHub credentials?` → `Yes`
4. `Login with a web browser` (veya `Paste an authentication token` — `repo` ve `workflow` yetkileri olmalı)

Giriş durumunu doğrulayın:

```bash
gh auth status
```

---

## 3. Release Keystore Oluşturma (YALNIZCA BİR KEZ!)

> **KRİTİK UYARI:** Bu dosyayı (`upload-keystore.jks`) ve belirlediğiniz şifreleri **en az iki güvenli çevrimdışı yere** (örn. parola yöneticisi + şifreli harici yedek) kaydedin. Keystore'u kaybederseniz mevcut kurulumların üzerine güncelleme APK'sı gönderemezsiniz; kullanıcıların uygulamayı silip yeniden kurması gerekir ve cihazdaki verileri kaybolur.

Keystore'u proje klasörünün **dışında** (örn. `~/keystore/`) oluşturun ki yanlışlıkla Git deposuna girmesin:

```bash
mkdir -p ~/keystore
cd ~/keystore
keytool -genkeypair -v   -keystore upload-keystore.jks   -alias upload   -keyalg RSA   -keysize 2048   -validity 10000
```

Komut sizden sırasıyla:
- Keystore parolası (`KEYSTORE_PASSWORD`),
- Anahtar parolası (`KEY_PASSWORD` — aynı parolayı kullanmak için Enter'a basabilirsiniz),
- İsim / kuruluş bilgileri (örn. `CN=CoderMing Studio, O=CoderMing, C=TR`) isteyecektir.

---

## 4. GitHub Secrets Ekleme

`.github/workflows/release.yml` iş akışı imzalama için 4 adet GitHub Secret kullanır: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.

Uygulama reposuna gidin ve secret'ları ekleyin:

```bash
cd ~/minevraquran

# 1) Keystore dosyasını tek satır Base64 olarak ekle
base64 -w0 ~/keystore/upload-keystore.jks | gh secret set KEYSTORE_BASE64

# 2) Keystore parolasını ekle (komut şifreyi etkileşimli/gizli sorar)
gh secret set KEYSTORE_PASSWORD

# 3) Anahtar alias değerini ekle (3. adımda -alias upload kullandıysanız: upload)
printf '%s' 'upload' | gh secret set KEY_ALIAS

# 4) Anahtar parolasını ekle (komut şifreyi etkileşimli/gizli sorar)
gh secret set KEY_PASSWORD
```

Secret'ların tanımlandığını doğrulayın (değerler gizli kalır, yalnızca adlar listelenir):

```bash
gh secret list
```

---

## 5. Repoları Oluşturma / Doğrulama ve `.gitignore` Kontrolü

### 5.1 `.gitignore` Güvenlik Doğrulaması
Keystore veya `key.properties` dosyalarının repoya asla eklenmediğinden emin olun:

```bash
cd ~/minevraquran
grep -E "jks|keystore|key\.properties" .gitignore
git status --ignored | grep -E "jks|keystore|key\.properties" || echo "Temiz: imza dosyası yok."
```

`.gitignore` içinde `*.jks`, `*.keystore`, `*.p12`, `key.properties` ve `android/key.properties` satırları zaten tanımlıdır.

### 5.2 Sıfırdan Yeni Repo Oluşturuyorsanız
Repolar GitHub'da henüz yoksa `gh repo create` ile oluşturup doğrudan yükleyebilirsiniz (mevcut repolarınız zaten bağlıysa bu adımı atlayın):

```bash
# Uygulama reposu
cd ~/minevraquran
gh repo create CoderMing-Studio/minevra-quran --private --source=. --push

# Veri reposu
cd ~/minevra-quran-data
gh repo create CoderMing-Studio/minevra-quran-data --public --source=. --push
```

> **Not:** Uygulama içi katalog (`AppInfo.defaultCatalogUrl`) `minevra-quran-data` reposundaki `catalog.json` ve GitHub Releases varlıklarını okuduğu için veri reposunun **public** (herkese açık) olması gerekir; aksi halde indirme istekleri kimlik doğrulama olmadan erişemez.

---

## 6. İlk İmzalı Sürümü Yayınlama (`v1.0.0`)

1. Tüm değişikliklerin commit edildiğinden ve `main` dalındaki CI iş akışının (`flutter analyze` + `flutter test`) yeşil olduğundan emin olun.
2. `pubspec.yaml` (`version:`) ve `lib/core/app_info.dart` (`AppInfo.appVersion`) içindeki sürüm numarasının yayınlayacağınız etiketle uyumlu olduğunu kontrol edin.
3. Sürüm etiketini oluşturup GitHub'a itin:

```bash
cd ~/minevraquran
git checkout main
git pull --ff-only
git tag v1.0.0
git push origin v1.0.0
```

Bu etiket `.github/workflows/release.yml` iş akışını otomatik tetikler:
- 4 imzalama secret'ını doğrular.
- `versionName` değerini `1.0.0`, `versionCode` değerini `GITHUB_RUN_NUMBER + 1000` olarak hesaplar.
- `flutter analyze` ve `flutter test` çalıştırır.
- İmzalı `minevraquran-v1.0.0.apk` ve `minevraquran-v1.0.0.apk.sha256` dosyalarını oluşturup GitHub Releases sayfasında yayınlar.
- İş bitiminde (`if: always()`) geçici `release-keystore.jks` ve `key.properties` dosyalarını runner'dan siler.

İş akışının ilerleyişini Termux'tan canlı izleyebilirsiniz:

```bash
gh run watch
```

---

## 7. Sonraki Uygulama Güncellemeleri (`v1.0.1`, `v1.1.0`, ...)

Yeni özellik veya hata düzeltmesi yaptıktan sonra:

```bash
cd ~/minevraquran
git add -A
git commit -m "fix: describe your change"
git push origin main

git tag v1.0.1
git push origin v1.0.1
```

- `applicationId` (`com.coderming.minevraquran`) ve release keystore sabit kaldığı, `versionCode` ise her CI koşusunda kesin olarak arttığı için yeni APK cihazdaki eski sürümün **doğrudan üstüne kurulur**.
- `user.db` yalnızca artımlı migration'larla güncellenir; öncesinde otomatik `user.db.bak-<eskiSürüm>` yedeği alınır ve kullanıcı verileri (notlar, etiketler, yer imleri, ilerleme, ezber, ayarlar) ile `packs/` altındaki indirilen içerik paketleri korunur.

---

## 8. Veri ve İçerik Paketi Güncelleme (`minevra-quran-data`)

Yeni meal, tefsir, kelime analizi, hadis veya kaynak paketi eklediğinizde veya mevcut bir paketin sürümünü (`*.meta.json` içindeki `version`) artırdığınızda:

```bash
cd ~/minevra-quran-data
git add -A
git commit -m "feat(data): add or update verified content pack"
git push origin main

git tag data-v1.0.0
git push origin data-v1.0.0
```

`data-v*` etiketi `.github/workflows/release-data.yml` iş akışını tetikler:
- `tools/validate.py` ile kaynak dosyaları ve normalizasyon vektörlerini doğrular.
- `tools/build_packs.py` ile FTS5 indeksli `.sqlite.gz` paketlerini ve SHA-256 değerlerini üretir.
- Paketleri ve `SHA256SUMS.txt` dosyasını GitHub Releases'a yükler.
- `main` dalındaki `catalog.json` dosyasını otomatik günceller.
- Uygulamada **Kütüphane → Kataloğu yenile** yapıldığında yeni paketler ve sürümler görünür.

---

## 9. Yayın Öncesi Kontrol Listesi

Her sürüm etiketini itmeden önce aşağıdaki maddeleri tek tek doğrulayın:

- [ ] **CI Yeşil:** `main` dalındaki son `flutter analyze` ve `flutter test` koşusu hatasız geçti.
- [ ] **Gizlilik ve İzinler:** `AndroidManifest.xml` yalnızca `INTERNET` iznini içeriyor; izleyici/analitik SDK yok (`docs/PRIVACY.md`).
- [ ] **Lisans ve Kaynak Bilgileri:** Tüm yayınlanan paketlerde `license` ve `source` meta alanları dolu; uygulamada **Ayarlar → Hakkında · Kaynaklar ve Lisanslar** ekranında doğru görünüyor.
- [ ] **Sürüm ve `versionCode`:** `AppInfo.appVersion` ve `pubspec.yaml` güncel; etiket `vX.Y.Z` biçiminde ve `versionCode` (`run_number + 1000`) önceki sürümden büyük.
- [ ] **Keystore ve Secret'lar:** Keystore güvenli çevrimdışı ortamda yedekli, Git deposunda yok, 4 GitHub Secret eksiksiz tanımlı.
- [ ] **Üstüne Kurma (Upgrade) Testi:** Önceki imzalı APK'nın kurulu olduğu cihazda örnek not, etiket, yer imi ve ezber kaydı oluşturuldu; yeni APK silmeden üstüne kuruldu ve tüm verilerin + kurulu paketlerin yerinde olduğu doğrulandı.
- [ ] **Yedekle / Geri Yükle Kontrolü:** Ayarlar'dan alınan JSON yedeği temiz kurulumda geri yüklendiğinde tüm kullanıcı verilerinin geri geldiği doğrulandı.
