# Sıfırdan Zirveye 2.7 · Özellik araştırması

## İncelenen örnekler

| Kaynak | İncelenen davranış | Sıfırdan Zirveye kararı |
| --- | --- | --- |
| [OpenTTD teşvik sistemi](https://github.com/OpenTTD/OpenTTD/blob/master/src/subsidy.cpp) | Teşvikler bir kargo ve belirli kaynak–hedef çifti için tanımlanıyor. Verilen teşviğin süresi var. | Ortaklık ödülünün koşulu iki sektörü birleştiriyor. Başarılı ortaklığın ödemesi bir kez alınabiliyor. |
| [Endless Sky görev sistemi](https://github.com/endless-sky/endless-sky/blob/master/source/Mission.cpp) ve [görev ekranı](https://github.com/endless-sky/endless-sky/blob/master/source/MissionPanel.cpp) | Görevler kesin bir tarihe bağlanabiliyor. Son tarih aşıldığında görev başarısız sayılıyor. Görev ekranı süreli işleri ayrıca işaretleyebiliyor. | Mevcut mahalle anlaşması akışında vade, ödeme ve eksik koşullar açık. Gerekli tek aracı satarken uyarı veriliyor. |
| [OpenRCT2 finans ekranı](https://github.com/OpenRCT2/OpenRCT2/blob/develop/src/openrct2-ui/windows/Finances.cpp) | Kasa geçmişi ve haftalık kâr ayrı gösteriliyor. Özet penceresi gider kalemlerini sınıflandırıyor. | Son kapanışın gerçekleşen geliri ve gideri ile sıradaki kapanışın rutin gider tahmini ayrı kartlarda. |
| [Unknown Horizons ticaret ekranı](https://github.com/unknown-horizons/unknown-horizons/blob/master/horizons/gui/tabs/buyselltab.py) | Oyuncu stok kapasitesiyle sınırlanan alım ve satış eşikleri belirleyebiliyor. | Araç alırken kasa daralması görünür. Otomatik alım satım sonraki denemeye bırakıldı. |

Bu gözlemler kaynak kod incelemesine dayanır. Oyuncu memnuniyeti veya tutma oranına ilişkin ölçüm değildir.

## Eklenen ortaklıkların dengesi

| Ortaklık | Ne zaman görünür? | Vade | Hazırlık | Hakediş | Hazırlık düşüldüğünde |
| --- | --- | ---: | ---: | ---: | ---: |
| Mahalle Spor Günü | İlk araç satıldıktan sonra | 2 oyun günü | 500 ₺ | 2.400 ₺ | 1.900 ₺ |
| Çarşı Açılışı | Bir dükkân satın alındığında | 3 oyun günü | 800 ₺ | 3.400 ₺ | 2.600 ₺ |
| İlk Anahtar Teslimi | İlk bina tamamlandığında | 3 oyun günü | 1.500 ₺ | 6.200 ₺ | 4.700 ₺ |

Vade, imza günü dahil sayılır. Net sütununda araç, mülk, personel ve diğer yatırım maliyetleri yer almaz. Bu yatırımlar oyuncunun kalıcı varlıkları ve tekrar eden giderleridir. Koşullar vade kapanışında canlı işletme durumundan değerlendirilir. Hazırlık bedeli imzada tahsil edilir ve başarısızlıkta geri gelmez. Başarısız ortaklık yeniden denenebilir. Başarılı ortaklığın ikinci ödemesi yoktur.

Bir sonraki kapanış için kira, salon maaşları, elektrik, su, bakım, galeri maaşları ve şube giderleri mevcut değerlerle tahmin edilir. Gelirler, vergiler, borç ve beklenmedik masraflar tahmine katılmaz. Oyuncu araç satın almadan önce kalan nakdi bu tahminle karşılaştırabilir.

## Ertelenen fikirler

1. **Sonraki aday talebi.** Piyasa ekranında yaklaşan alıcıyı önceden göstererek yanlış kasa tipi alma riskini ölç. Özel müşteriyle dönen piyasa dengesini gözlemle.
2. **Şube yatırım karşılaştırması.** Şehirleri kira ve maaş kadar geçmiş net nakit ve ilk yatırımın geri dönüşüne göre karşılaştır. Önce yeterli gerçek oyun günü örneği topla.
3. **Otomatik ticaret.** Stok eşiği ve harcama sınırı kullanılabilir. İlk araç ticaretinde oyuncunun fiyat kararını otomasyona bırakmadan önce erişimi ileri bir galeri aşamasında dene.
