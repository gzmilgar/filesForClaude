# Okul Ailem KMH (Artı Para) — Banka Entegrasyonu REST Servisleri

Akbank "Okul Ailem KMH Artı Para" entegrasyonu için kurum tarafında yayınlanan
REST servislerinin **clean core uyumlu** tasarımı ve ABAP Cloud (Tier 1)
iskelet implementasyonu. Banka dokümanındaki 5 metodun birebir karşılığıdır.

## İçerik

| Dosya | Açıklama |
|---|---|
| `openapi/okul-ailem-kmh-v1.yaml` | API sözleşmesi (OpenAPI 3.0) — banka ile paylaşılacak tek doğruluk kaynağı |
| `abap/zif_okulailem_kmh_types.intf.abap` | İstek/yanıt veri tipleri ve durum kodu sabitleri |
| `abap/zcl_okulailem_kmh_http.clas.abap` | HTTP handler (`IF_HTTP_SERVICE_EXTENSION`) — routing, JSON dönüşümü, hata yönetimi |
| `abap/zcl_okulailem_kmh_service.clas.abap` | İş mantığı katmanı — 5 operasyon, doğrulama kuralları, TODO noktaları |
| `abap/zcl_okulailem_kmh_srv_test.clas.abap` | ABAP Unit testleri (doğrulama kuralları) |

## Operasyonlar

REST semantiği: **sorgulama operasyonları GET** (parametreler query
string'de), **durum değiştiren bildirimler POST** (JSON gövde).
SICF base path: `/sap/bc/okulailem_kmh`

| # | Banka dokümanındaki adı | Endpoint |
|---|---|---|
| 1 | Abone Sorgu | `GET /subscriber-query?studentNo=..&collectionType=..` |
| 2 | Talimat KMH Bildirim Öncesi Sorgu | `GET /instruction-prequery?studentNo=..&collectionType=..` |
| 3 | Talimat KMH Bildirim | `POST /instruction-notification` |
| 4 | KMH Taksitli Borçları Sorgulama | `GET /installment-debt-query?studentNo=..&planId=..&collectionType=..` |
| 5 | Tahsilat Bildirim | `POST /collection-notification` |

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

## Durum kodları

Banka dokümanının sonundaki statü tablosu esas alındı. Dokümandaki örnek
JSON'da geçen `"00"` ve `"000000"` biçimleri tabloyla çelişiyor —
**kod seti bankayla netleştirilmelidir.**

| Kod | Açıklama | Statü |
|---|---|---|
| 01 | Başarılı | Başarılı |
| 02 | Öğrenci Bulunamadı | Hata |
| 03 | Ödeme Planı Bulunamadı | Hata |
| 04 | Öğrencinin sözleşmesi mevcut | Hata |
| 98 | Geçersiz istek (kurum tarafı eklendi) | Hata |
| 99 | Teknik hata (kurum tarafı eklendi) | Hata |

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
- [ ] Durum kodu seti: `01..04` mü, `000000` mı?
- [ ] Tutar formatı: `150000` TL mi, kuruş mu? Ondalık ayracı?
- [ ] Kimlik doğrulama yöntemi: mTLS mi, OAuth2 client credentials mı?
- [ ] Mükerrer bildirim davranışı (idempotency): aynı `installmentReferenceNo`
  ile ikinci tahsilat bildirimi nasıl ele alınacak?
- [ ] KVKK: `nationalId` alanının dönülmesi zorunlu mu; maskeleme/sözleşme
  gereksinimleri

## Güvenlik notları

- TC kimlik no (`nationalId`) yanıtta dönüyor — loglarda **maskelenmeli**,
  yalnızca TLS üzerinden taşınmalı.
- Handler beklenmeyen hatalarda bankaya yalnızca generic mesaj döner; hata
  detayı Application Log'a yazılmalıdır (TODO işaretli).
- Communication user yalnızca bu servise yetkili olmalı (en az yetki ilkesi).
