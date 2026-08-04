"! <p class="shorttext synchronized" lang="tr">ATS (Pesin Tahsilat) - Veri tipleri</p>
"! Akbank Online ATS standart metotlarinin (Yillik/Donemlik Pesin)
"! istek/yanit yapilari. Talimat metotlari kapsam disidir (banka maili).
"! Yanit basligi ve sonuc kodlari KMH ile ORTAKTIR:
"! bkz. ZIF_OKULAILEM_KMH_TYPES=>TY_RESPONSE_HEADER / CS_RESPONSE_CODE.
"! JSON alan adlari camelCase'dir; XCO donusumu ile underscore
"! alan adlarina map edilir.
INTERFACE zif_okulailem_ats_types
  PUBLIC.

  TYPES ty_amount TYPE zif_okulailem_kmh_types=>ty_amount.

  "--------------------------------------------------------------
  " Borc Sorgu (GET /debt-query)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_debt_query_req,
           subscriber_no    TYPE string, " Zorunlu - abone no (ogrenci no/TCKN/VKN)
           collection_type  TYPE string, " Akis ayrimi (orn. EGITIM_PESIN, YURT)
           term             TYPE string, " Opsiyonel donem filtresi
           due_date         TYPE string, " Verilirse o gun vadesi olan faturalar
           bank_code        TYPE string,
           institution_code TYPE string,
           channel_code     TYPE string, " Sube, mobil, internet vb.
         END OF ty_debt_query_req.

  TYPES: BEGIN OF ty_invoice,
           invoice_no     TYPE string,    " Kurumdaki fatura no (unique)
           invoice_amount TYPE ty_amount, " Toplam fatura tutari
           invoice_term   TYPE string,    " Faturanin kesildigi donem
           due_date       TYPE string,    " Son odeme tarihi (ISO 8601)
           currency       TYPE string,    " Sabit TRY olabilir
           debtor_name    TYPE string,
           debtor_tckn    TYPE string,    " KVKK - loglarda maskelenmeli
           debtor_vkn     TYPE string,
           description    TYPE string,
         END OF ty_invoice,
         tt_invoice TYPE STANDARD TABLE OF ty_invoice WITH EMPTY KEY.

  TYPES: BEGIN OF ty_debt_query_res,
           subscriber_no TYPE string,
           invoices      TYPE tt_invoice.
           INCLUDE TYPE zif_okulailem_kmh_types=>ty_response_header.
  TYPES: END OF ty_debt_query_res.

  "--------------------------------------------------------------
  " Tahsilat Bildirim (POST /payment-notification)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_payment_notify_req,
           subscriber_no          TYPE string,    " Zorunlu
           invoice_no             TYPE string,    " Zorunlu (unique)
           collection_type        TYPE string,
           transaction_date       TYPE string,    " Verilmezse gunun tarihi
           payment_method         TYPE string,
           payment_description    TYPE string,
           bank_code              TYPE string,
           institution_code       TYPE string,
           channel_code           TYPE string,    " Sube, internet, mobil, ATM
           installment_seq_no     TYPE string,    " Pesin akista bos
           invoice_term           TYPE string,
           due_date               TYPE string,
           currency               TYPE string,
           amount                 TYPE ty_amount,
           debtor_name            TYPE string,
           debtor_tckn_vkn        TYPE string,
           description            TYPE string,
           invoicing_date         TYPE string,
         END OF ty_payment_notify_req.

  " Yanit: yalniz ortak sonuc alanlari (ty_response_header)

  "--------------------------------------------------------------
  " Tahsilat Iptal (POST /payment-cancellation)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_payment_cancel_req,
           transaction_reference_no TYPE string, " Zorunlu
           bank_code                TYPE string,
           institution_code         TYPE string,
         END OF ty_payment_cancel_req.

  " Yanit: yalniz ortak sonuc alanlari (ty_response_header)
  " Kural: yalniz ayni gune ait islem iptal edilebilir -> aksi halde 06

  "--------------------------------------------------------------
  " Ana/Detay Mutabakat (GET /reconciliation)
  "--------------------------------------------------------------
  CONSTANTS: BEGIN OF cs_query_type,
               main   TYPE string VALUE 'A', " Ana mutabakat (adet + toplam tutar)
               detail TYPE string VALUE 'D', " Detay (ana + kalem bazli liste)
             END OF cs_query_type.

  CONSTANTS: BEGIN OF cs_transaction_type,
               invoice_payment TYPE string VALUE 'FO', " Fatura odeme
               invoice_cancel  TYPE string VALUE 'FT', " Fatura iptal
             END OF cs_transaction_type.

  TYPES: BEGIN OF ty_recon_req,
           reconciliation_date TYPE string, " Zorunlu (ISO 8601)
           query_type          TYPE string, " Zorunlu: A / D
           reconciliation_type TYPE string, " Bos = tumu; FATURA (TALIMAT kapsam disi)
           bank_code           TYPE string,
           institution_code    TYPE string,
           user_code           TYPE string,
         END OF ty_recon_req.

  TYPES: BEGIN OF ty_recon_main_item,
           transaction_type TYPE string,    " FO / FT
           count            TYPE i,
           total_amount     TYPE ty_amount,
         END OF ty_recon_main_item,
         tt_recon_main_item TYPE STANDARD TABLE OF ty_recon_main_item WITH EMPTY KEY.

  TYPES: BEGIN OF ty_recon_detail_item,
           transaction_type TYPE string,    " FO / FT
           subscriber_no    TYPE string,
           invoice_no       TYPE string,
           transaction_date TYPE string,
           debt_amount      TYPE ty_amount,
           bank_key         TYPE string,    " Tahsilat banka key
         END OF ty_recon_detail_item,
         tt_recon_detail_item TYPE STANDARD TABLE OF ty_recon_detail_item WITH EMPTY KEY.

  TYPES: BEGIN OF ty_recon_res,
           reconciliation_date TYPE string,
           main_list           TYPE tt_recon_main_item,
           detail_list         TYPE tt_recon_detail_item. " Yalniz D tipinde dolu
           INCLUDE TYPE zif_okulailem_kmh_types=>ty_response_header.
  TYPES: END OF ty_recon_res.

ENDINTERFACE.
