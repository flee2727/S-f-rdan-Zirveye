# Sıfırdan Zirveye 2.3 • Araç ticareti

## Oyuncunun ilk kararı

İlk gün spor salonunu işletirken bir de araç alabilirsin. Piyasa ekranında kasana uyan ilanları seç. Duru Fotoğraf her kasa tipini kabul eder ve temizlenmiş araç ister. Temizlik 300 ₺ tutar. Teslimden önce eline geçecek tutarı ve net sonucu görürsün. Günün alıcısına teslim etmek yerine kendi fiyatınla ilana çıkıp teklif de bekleyebilirsin.

Örnek hesapta 7.000 ₺ alış, 350 ₺ ekspertiz ve 300 ₺ temizlik toplam 7.650 ₺ eder. 8.000 ₺ teklifin neti 350 ₺ olur. Salon giderleri ve görev ödülleri şirket kasasını ayrıca etkiler. Gerçek oyun fiyatları araca ve piyasaya göre değişir.

## İncelenen oyunlar

İnceleme açık kaynak kod ve bir topluluk bildirimiyle sınırlı. Steam ve mobil mağaza sayfalarına erişilemedi. Aşağıdaki çıkarımlar oyuncu kitlesine ilişkin istatistik değildir.

| Kaynak | Gözlem | Tasarım kararı |
| --- | --- | --- |
| OpenTTD [araç listesi](https://github.com/OpenTTD/OpenTTD/blob/master/src/vehicle_gui.cpp) ve [taşıma teşvikleri](https://github.com/OpenTTD/OpenTTD/blob/master/src/subsidy.cpp) | Araç kârıyla sıralama ve belirli hatları ödüllendiren işler var. | Tek araçla başlayan oyuncuya günlük bir müşteri hedefi ver. Normal ilan seçeneğini açık tut. |
| Endless Sky [ticaret ekranı](https://github.com/endless-sky/endless-sky/blob/master/source/TradingPanel.cpp) ve [değer kaybı](https://github.com/endless-sky/endless-sky/blob/master/source/Depreciation.cpp) | Alış maliyetine göre fiyat farkı gösteriliyor. Varlıkların değeri zamanla değişiyor. | Piyasa fiyatı ve ödenen toplam maliyet ayrı kalsın. Gerçek teklifte net sonucu göster. |
| Endless Sky [topluluk bildirimi 12951](https://github.com/endless-sky/endless-sky/issues/12951) | Bir oyuncu, onay pencereleri kapalıyken satış sonucunun kolayca kaybolduğunu anlatıyor. | Satışı bir pencereyle kesmeden son beş işlemi deftere yaz. |
| Unknown Horizons [ticaret sekmesi](https://github.com/unknown-horizons/unknown-horizons/blob/master/horizons/gui/tabs/buyselltab.py) | Alım satım için stok eşikleri belirlenebiliyor ve sonuç metinle açıklanıyor. | İlk basamakta bütçe filtresi ve alımdan sonra kalan nakit gösterimi kullan. |
| OpenRCT2 [finans ekranı](https://github.com/OpenRCT2/OpenRCT2/blob/develop/src/openrct2-ui/windows/Finances.cpp) | Haftalık kâr grafiği ve gider kalemleri ayrılıyor. | Kasayı ve gerçekleşen araç kârını ayır. Şube karşılaştırmasını sonraki sürüme bırak. |
| CorsixTH [işe alım](https://github.com/CorsixTH/CorsixTH/blob/master/CorsixTH/Lua/dialogs/hire_staff.lua) | Ücret, yetenek ve işe alım bütçesi aynı kararda görülebiliyor. | İleride danışman ücretinin yanına beklenen teklif etkisini koy. |

## Denge ve sonraki denemeler

- Dört günlük döngüde temizlik, kasa tipi ve arıza koşulları değişir. Ek ödeme %2, %5, %7 veya %3 olur. Günde bir teslimat yapılabilir. Günün talebine uygun ilan çıkması garanti edilmez.
- Gerçek kullanıcı denemesinde ilk aracını yardım almadan satabilenlerin oranını ve ilk satışa kadar geçen oyun gününü ölç. Günlük teslimat sürekli seçiliyorsa ilan ve pazarlık seçeneklerinin getirisini karşılaştır. Oyuna veri toplama eklenmedi.
- Sonraki öncelikler inşaatta kalan bütçe ile tahmini bitiş maliyeti, emlakta boşta geçen günler ve şubelerin yedi günlük net kazanç karşılaştırması. Bunlar öneridir.
