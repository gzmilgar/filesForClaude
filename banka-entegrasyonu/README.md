# Banka Entegrasyonu REST Servisleri (Akbank)

Akbank entegrasyonu için kurum tarafında yayınlanan REST servisleri.
**Tek SICF servisi** altında iki akış barındırır:

- **KMH (Okul Ailem, taksitli)** — KMH dokümanındaki 5 metot
- **ATS (Yıllık/Dönemlik Peşin)** — Online ATS standart dokümanındaki
  Borç Sorgu, Tahsilat Bildirim, Tahsilat İptal ve Mutabakat metotları
  (banka maili gereği Talimat metotları kapsam dışı)

İki akış ortak altyapıyı paylaşır: aynı handler, aynı JSON dönüşümü, ortak
yanıt başlığı (`responseCode`/`responseDescription`) ve ortak sonuç kodu
seti. Akışlar `collectionType` alanıyla ayrışır (bankanın yurt/peşin
ayrıştırma önerisiyle uyumlu).

## İçerik

| Dosya | Açıklama |
|---|---|
| `openapi/okul-ailem-kmh-v1.yaml` | API sözleşmesi (OpenAPI 3.0) — KMH + ATS, banka ile paylaşılacak tek doğruluk kaynağı |
| `abap/zif_okulailem_kmh_types.intf.abap` | KMH veri tipleri + **ortak** yanıt başlığı ve sonuç kodu sabitleri |
| `abap/zif_okulailem_ats_types.intf.abap` | ATS (peşin) veri tipleri |
| `abap/zcl_okulailem_kmh_http.clas.abap` | Ortak HTTP handler (`IF_HTTP_EXTENSION`) — iki akışın routing'i, JSON, hata yönetimi |
| `abap/zcl_okulailem_kmh_service.clas.abap` | KMH iş mantığı — 5 operasyon, doğrulamalar, TODO noktaları |
| `abap/zcl_okulailem_ats_service.clas.abap` | ATS iş mantığı — 4 operasyon, doğrulamalar, TODO noktaları |
| `abap/zcl_okulailem_kmh_srv_test.clas.abap` | KMH ABAP Unit testleri |
| `abap/zcl_okulailem_ats_srv_test.clas.abap` | ATS ABAP Unit testleri |

## Operasyonlar

REST semantiği: **sorgulama operasyonları GET** (parametreler query
string'de), **durum değiştiren bildirimler POST** (JSON gövde).
SICF base path: `/sap/bc/okulailem_kmh`

**KMH (Okul Ailem, taksitli):**

| # | Banka dokümanındaki adı | Endpoint |
|---|---|---|
| 1 | Abone Sorgu | `GET /subscriber-query?studentNo=..&collectionType=..` |
| 2 | Talimat KMH Bildirim Öncesi Sorgu | `GET /instruction-prequery?studentNo=..&collectionType=..` |
| 3 | Talimat KMH Bildirim | `POST /instruction-notification` |
| 4 | KMH Taksitli Borçları Sorgulama | `GET /installment-debt-query?studentNo=..&planId=..&collectionType=..` |
| 5 | Tahsilat Bildirim | `POST /collection-notification` |

**ATS (Yıllık/Dönemlik Peşin):**

| # | ATS dokümanındaki adı | Endpoint |
|---|---|---|
| 1 | Borç Sorgu | `GET /debt-query?subscriberNo=..&collectionType=..` |
| 2 | Tahsilat Bildirim | `POST /payment-notification` |
| 3 | Tahsilat İptal | `POST /payment-cancellation` |
| 4 | Ana/Detay Mutabakat | `GET /reconciliation?reconciliationDate=..&queryType=A|D` |

ATS Talimat İptal metodu banka maili gereği implemente edilmedi.
Mutabakatta `queryType=D` doküman gereği hem ana hem detay listeyi döndürür.

Not: GET parametreleri URL'de taşındığı için proxy/sunucu access
log'larında görünür — `studentNo` gibi alanlar için log maskeleme
yapılandırılmalı, yanıtlar `Cache-Control: no-store` ile döner (handler
bunu otomatik ekler).

## Alan adı eşlemesi

Banka dokümanındaki örnek JSON'da alan adları tutarsızdı (Türkçe/İngilizce
karışık, boşluklu key'ler). API sözleşmesinde tek dilde **İngilizce camelCase**
standardına geçildi; banka ile mutabakat gerekir.

| Dokümandaki alan | API alanı |
|---|---|
| Öğrenci Numarası / Öğrenci No | `studentNo` |
| Dönem Bilgisi | `termInfo` |
| Tahsilat Tipi / Ödeme Tipi | `collectionType` |
| Toplam Tutar | `totalAmount` |
| Taksit Sayısı | `installmentCount` |
| Vade Başlangıç Tarihi | `maturityStartDate` |
| Ad / Soyad / Ad Soyad | `firstName` / `lastName` / `fullName` |
| TC No | `nationalId` |
| Plan Id / Plan Adı / Plan Sezon | `planId` / `planName` / `planSeason` |
| Referans No | `referenceNo` |
| Ödeme Plan Listesi | `paymentPlans[]` |
| taksitler | `installments[]` |
| taksit id / taksit tutarı / vade tarihi | `installmentId` / `installmentAmount` / `dueDate` |
| Ödeme Tutarı / Döviz Cinsi / Tarihi | `paymentAmount` / `paymentCurrency` / `paymentDate` |
| Taksit Referans Değeri | `installmentReferenceNo` |
| Response Kod / Durum Kodu | `responseCode` |
| Response Açıklama / Durum Açıklaması | `responseDescription` |

Tarihler ISO 8601 (`YYYY-MM-DD`), para birimi ISO 4217 (`TRY`).

## Durum kodları (KMH + ATS ortak set)

KMH dokümanının statü tablosu esas alındı; ATS dokümanındaki banka standart
hata açıklamaları için 05-07 eklendi (ATS'de kodları kurum belirleyip
bankaya ayrı dokümanla iletir). KMH örnek JSON'undaki `"00"`/`"000000"`
biçimleri tabloyla çelişiyor — **kod seti bankayla netleştirilmelidir.**

| Kod | Açıklama | Kaynak |
|---|---|---|
| 01 | Başarılı | KMH + ATS |
| 02 | Abone/Öğrenci bulunamadı | KMH + ATS |
| 03 | Borç / Ödeme planı bulunamadı | KMH + ATS |
| 04 | Sözleşme mevcut / bankanızdan talimatlı | KMH + ATS |
| 05 | Başka banka tarafından talimatlı | ATS |
| 06 | Farklı güne ait işlem iptal edilemez | ATS (Tahsilat İptal) |
| 07 | Zaten tahsil edilmiş | ATS (mükerrer tahsilat) |
| 98 | Geçersiz istek (kurum tarafı eklendi) | Ortak |
| 99 | Teknik hata (kurum tarafı eklendi) | Ortak |

İş hataları (02–04) HTTP `200` + `responseCode` ile döner; yalnızca
protokol/teknik hatalar HTTP `400/405/404/500` üretir.

## Mimari — clean core uyumu

```
Akbank ──mTLS/OAuth2──▶ SAP API Management ──▶ S/4HANA
                        (Integration Suite)     HTTP Service (ADT artifact)
                        · kimlik doğrulama      └─ ZCL_OKULAILEM_KMH_HTTP  (JSON/routing)
                        · IP kısıtlama              └─ ZCL_OKULAILEM_KMH_SERVICE (iş mantığı)
                        · trafik/loglama                └─ released CDS view / Z-tablolar
```

- **Tier 1 (developer extensibility):** Tüm kod ABAP Cloud dilinde, yalnızca
  released API'ler kullanılarak yazılmıştır (`IF_HTTP_SERVICE_EXTENSION`,
  `XCO_CP_JSON`, `CL_SYSTEM_UUID`). Core'a modifikasyon yoktur.
- **JSON dönüşümü:** XCO ile camelCase ↔ underscore otomatik map edilir;
  DTO'lar `zif_okulailem_kmh_types` altında merkezidir.
- **Katman ayrımı:** HTTP katmanı ile iş mantığı ayrıdır; iş mantığı unit
  test edilebilir (`zcl_okulailem_kmh_srv_test`).

## Kurulum adımları (on-premise / SICF)

Handler sınıfı klasik ICF arayüzünü (`IF_HTTP_EXTENSION`) implemente eder.

1. Paket oluştur (örn. `ZOKULAILEM_KMH`), dört ABAP nesnesini içeri al.
2. **SICF** (tx `SICF`) üzerinde `/sap/bc/` altında servis node'u oluştur
   (örn. `okulailem_kmh`), **Handler List**'e `ZCL_OKULAILEM_KMH_HTTP`
   sınıfını ekle ve servisi aktive et. Endpoint'ler node altına path
   olarak düşer: `/sap/bc/okulailem_kmh/subscriber-query` vb.
3. Yetkilendirme: SICF servisleri **`S_SERVICE`** yetki nesnesi ile
   kontrol edilir — bankanın servis kullanıcısının rolüne bu servisi
   ekleyin. (ADT "HTTP Service" artifact'i kullanılsaydı `S_START`
   gerekirdi; cloud-ready ortamlarda handler karşılığı
   `IF_HTTP_SERVICE_EXTENSION`'dır.)
4. Banka için ayrı servis/communication user tanımla; kimlik doğrulama
   sertifika (mTLS) veya OAuth2 ile yapılmalı, basic auth'tan kaçının.
5. API Management'ta proxy oluştur: banka yalnızca API Management'a erişir,
   S/4 host'u dışarı açılmaz. IP allowlist + rate limit burada uygulanır.
6. `TODO` işaretli noktalara veri kaynağını bağla (öğrenci/plan/taksit
   verisinin bulunduğu CDS view veya Z-tablolar).

## Açık konular (bankayla netleştirilecek)

- [ ] Alan adları: camelCase İngilizce set için mutabakat
- [ ] Durum kodu seti: `01..07` seti bankaya ayrı dokümanla iletilecek
  (ATS gereksinimi); KMH'deki `000000` biçimiyle çelişki çözülecek
- [ ] Tutar formatı: `150000` TL mi, kuruş mu? Ondalık ayracı?
- [ ] Kimlik doğrulama yöntemi: mTLS mi, OAuth2 client credentials mı?
- [ ] Mükerrer bildirim davranışı (idempotency): KMH'de aynı
  `installmentReferenceNo`, ATS'de aynı `invoiceNo` ikinci kez gelirse
  07 mi dönülecek, ilk sonuç mu tekrarlanacak?
- [ ] KVKK: `nationalId`/`debtorTckn` alanlarının dönülmesi zorunlu mu;
  maskeleme/sözleşme gereksinimleri
- [ ] ATS Tahsilat İptal peşin akışta kullanılacak mı (banka mailinde
  Borç Sorgu – Tahsilat Bildirim – Mutabakat sayıldı, İptal sayılmadı)
- [ ] ATS dokümanında `BORCLU_TCKN` ve `BORCLU_VKN` alanlarının ikisinin de
  açıklaması "Vergi Numarası" — kopyala-yapıştır hatası, teyit edilecek
- [ ] Yurt ödemeleri entegrasyonuyla birleşme: mevcut yurt servisi bu
  yapıya taşınacak mı, `collectionType=YURT` ile mi ayrışacak?

## Güvenlik notları

- TC kimlik no (`nationalId`) yanıtta dönüyor — loglarda **maskelenmeli**,
  yalnızca TLS üzerinden taşınmalı.
- Handler beklenmeyen hatalarda bankaya yalnızca generic mesaj döner; hata
  detayı Application Log'a yazılmalıdır (TODO işaretli).
- Communication user yalnızca bu servise yetkili olmalı (en az yetki ilkesi).
