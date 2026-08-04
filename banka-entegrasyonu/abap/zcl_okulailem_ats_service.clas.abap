"! <p class="shorttext synchronized" lang="tr">ATS (Pesin Tahsilat) - Is mantigi servisi</p>
"! Yillik/Donemlik Pesin tahsilat akisinin (ATS standardi) is mantigi.
"! HTTP/JSON katmanindan bagimsizdir; unit test edilebilir.
"! Banka onerisi geregi yurt/pesin akislari collection_type alani ile
"! ayristirilir - TODO noktalarinda borc kaynagi buna gore secilir.
CLASS zcl_okulailem_ats_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Borc Sorgu - abonenin odenebilir faturalarini listeler
    METHODS debt_query
      IMPORTING is_request         TYPE zif_okulailem_ats_types=>ty_debt_query_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_ats_types=>ty_debt_query_res.

    "! Tahsilat Bildirim - odenen faturayi sisteme isler
    METHODS payment_notification
      IMPORTING is_request         TYPE zif_okulailem_ats_types=>ty_payment_notify_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_response_header.

    "! Tahsilat Iptal - ayni gun icinde yapilan tahsilati iptal eder
    METHODS payment_cancellation
      IMPORTING is_request         TYPE zif_okulailem_ats_types=>ty_payment_cancel_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_response_header.

    "! Ana/Detay Mutabakat - gun sonu adet/tutar kontrolu
    METHODS reconciliation
      IMPORTING is_request         TYPE zif_okulailem_ats_types=>ty_recon_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_ats_types=>ty_recon_res.

  PRIVATE SECTION.

    METHODS set_result
      IMPORTING iv_code          TYPE string
                iv_text          TYPE string
      RETURNING VALUE(rs_header) TYPE zif_okulailem_kmh_types=>ty_response_header.

ENDCLASS.


CLASS zcl_okulailem_ats_service IMPLEMENTATION.

  METHOD set_result.
    rs_header-response_code        = iv_code.
    rs_header-response_description = iv_text.
  ENDMETHOD.

  METHOD debt_query.
    IF is_request-subscriber_no IS INITIAL.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'Zorunlu alan eksik: subscriberNo' ) ).
      RETURN.
    ENDIF.

    " TODO: Aboneyi dogrula; bulunamazsa 02 dondur.
    " TODO: collection_type'a gore borc kaynagini sec (pesin ogrenim
    "       ucreti / yurt) ve odenmemis faturalari listele:
    "  - due_date doluysa yalniz o gun vadesi olanlar
    "  - term doluysa donem filtresi uygula
    "  - Borc yoksa 03 (Aboneye ait borc bilgisi bulunamadi) dondur.
    " Her fatura icin invoice_no unique olmalidir (tahsilat bildiriminde
    " geri gelir).

    rs_response-subscriber_no = is_request-subscriber_no.
    rs_response = CORRESPONDING #(
      BASE ( rs_response )
      set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-success
                  iv_text = 'Basarili' ) ).
  ENDMETHOD.

  METHOD payment_notification.
    IF is_request-subscriber_no IS INITIAL OR is_request-invoice_no IS INITIAL.
      rs_response = set_result(
        iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
        iv_text = 'Zorunlu alanlar eksik: subscriberNo / invoiceNo' ).
      RETURN.
    ENDIF.

    " TODO: Tahsilati isle.
    "  - invoice_no ile fatura dogrulanir; bulunamazsa 03.
    "  - Fatura zaten odenmisse 07 (Zaten tahsil edilmis) dondur -
    "    ayni bildirimin tekrari idempotent ele alinmalidir.
    "  - Tahsilat kaydina banka referansi ve islem tarihi yazilir;
    "    bu kayitlar gun sonu mutabakatin veri kaynagidir.
    "  - Muhasebe entegrasyonu gerekiyorsa released API kullanilir.

    rs_response = set_result(
      iv_code = zif_okulailem_kmh_types=>cs_response_code-success
      iv_text = 'Basarili' ).
  ENDMETHOD.

  METHOD payment_cancellation.
    IF is_request-transaction_reference_no IS INITIAL.
      rs_response = set_result(
        iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
        iv_text = 'Zorunlu alan eksik: transactionReferenceNo' ).
      RETURN.
    ENDIF.

    " TODO: Iptali isle.
    "  - transaction_reference_no ile tahsilat kaydi bulunur; yoksa 03.
    "  - Kayit bugune ait degilse 06 (Farkli gune ait islem iptal
    "    edilemez) dondur - banka standart kurali.
    "  - Iptal kaydi FT islem tipiyle loglanir (mutabakat kaynagi).

    rs_response = set_result(
      iv_code = zif_okulailem_kmh_types=>cs_response_code-success
      iv_text = 'Basarili' ).
  ENDMETHOD.

  METHOD reconciliation.
    IF is_request-reconciliation_date IS INITIAL OR is_request-query_type IS INITIAL.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'Zorunlu alanlar eksik: reconciliationDate / queryType' ) ).
      RETURN.
    ENDIF.

    IF is_request-query_type <> zif_okulailem_ats_types=>cs_query_type-main
       AND is_request-query_type <> zif_okulailem_ats_types=>cs_query_type-detail.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'queryType A (ana) veya D (detay) olmalidir' ) ).
      RETURN.
    ENDIF.

    " TODO: Tahsilat/iptal kayitlarindan mutabakat verisini uret.
    "  - main_list: islem tipi (FO/FT) bazinda adet + toplam tutar.
    "  - query_type = D ise detail_list de doldurulur (doküman geregi
    "    D tipi hem ana hem detay verisini birlikte dondurur).
    "  - reconciliation_type FATURA veya bos kabul edilir; TALIMAT
    "    kapsam disidir (banka maili).

    rs_response-reconciliation_date = is_request-reconciliation_date.
    rs_response = CORRESPONDING #(
      BASE ( rs_response )
      set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-success
                  iv_text = 'Basarili' ) ).
  ENDMETHOD.

ENDCLASS.
