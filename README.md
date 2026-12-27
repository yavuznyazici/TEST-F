# TEST F

Bağımsız Android uygulaması. Flutter sürümü 3.32.8, JDK 17. Eski uygulamaların verilerini okumaz. Sorular ve ilerleme cihazda tutulur. Günlük bildirim için izin gerekir. Tam saat izni verilmezse Android bildirimi geciktirebilir.

## GitHub üzerinden ilk kurulum

1. GitHub'da yeni bir TEST-F deposu oluşturun. Varsayılan dal main olsun.
2. TEST_F_GitHub.zip dosyasını adını değiştirmeden ana dizine yükleyin. Kaynak dosyalarını doğrudan ana dizine açıp yüklemek de mümkündür. İki yöntem birlikte kullanılırsa ana dizindeki pubspec.yaml önceliklidir.
3. Kalıcı kurulum için aşağıdaki imzalama adımını tamamlayın. Anahtar yoksa yalnızca ayrı bir deneme uygulaması çıkar.
4. Add file → Create new file alanına .github/workflows/build.yml yazın. Verilen build.yml dosyasını metin düzenleyicide açın ve içeriğini yapıştırın. Commit changes ile main dalına kaydedin. Arşivi Git ile açarak gönderenler için bu dosya zaten arşivdedir.
5. Actions → TEST F Android → başarılı çalıştırma → Artifacts → TEST-F-Android yolundan indirin. İndirdiğiniz arşivden APK dosyasını çıkarın.

## Kalıcı imza

Windows PowerShell 5.1 için araç tools/signing.ps1 dosyasındadır. Kaynak ZIP'i bilgisayarınızda açıp klasörde Windows PowerShell çalıştırın. Betiği inceleyip aşağıdaki komutu kullanın.

    .\tools\signing.ps1

Güçlü bir parola seçin ve güvenle saklayın. Betik Belgeler altında TEST-F-Private/testf.pfx oluşturur ve GitHub için gereken gizli değeri panoya kopyalar. Aynı dosya bulunduğunda mevcut anahtarı kullanır. Yedeği ve parolayı ayrı güvenli yerlerde saklayın. PFX dosyasını, parolayı ve pano içeriğini depoya ya da sohbete koymayın. Paylaşılan bilgisayarda çalıştırmayın.

GitHub deposunda Settings → Secrets and variables → Actions → New repository secret seçin. Name alanına TEST_F_SIGNING, Secret alanına panodaki değeri yapıştırın ve Add secret seçin. Panoyu ve açıksa pano geçmişini temizleyin. İmza eklendikten sonra Actions → TEST F Android → Run workflow ile yeni derleme başlatın. Yalnızca güvendiğiniz kişilere depoya yazma yetkisi verin.

- TEST-F.apk kalıcı sürümdür. Kimliği com.yavuznailyazici.testf. Güncellemeler için aynı anahtarı ve artan sürüm kodunu koruyun. Sürüm kodu GitHub çalıştırma sayısıdır. İş akışını silip yeniden oluşturmayın.
- TEST-F-Demo.apk önizlemedir. Kimliği com.yavuznailyazici.testf.preview. Geçici imza sonraki derlemede değişebilir. Demo ilerlemesi kalıcı sürüme taşınmaz. Kalıcı kullanım için ilk günden TEST-F.apk kurun.

## Teknik bilgi

Derleme tools/ci.sh ile proje kökünde Android dosyalarını oluşturur. Bu işlemden sonra tools/prepare.py uygulama simgesini, yerel bildirimleri ve Android kimliğini ekler. Kalıcı paket için STABLE=true kullanılır. tools/sign.sh APK dosyasını imzalar, paket kimliğini denetler ve imzayı doğrular. İş akışı kaynak depoya yazmaz.

Soru bankasında 200 dil bilgisi, 50 kelime ve anlatım, 50 diyalog, 10 metin için 50 okuma sorusu bulunur. Çalışmaya başladıktan sonra soru kimliklerini değiştirmeyin. Altıncı yanlış 5+ grubuna girer. Açık tura sonradan gelen sorular bir sonraki turda gösterilir.

Yerel kontroller için python tools/check.py ve python tools/template_test.py çalıştırın. Gerçek cihazda bildirim izinlerini, yeniden başlatmayı, çevrimdışı açılışı ve aynı anahtarla güncellemeyi sınayın.
