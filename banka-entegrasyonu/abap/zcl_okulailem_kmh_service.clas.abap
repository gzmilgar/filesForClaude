"! <p class="shorttext synchronized" lang="tr">Okul Ailem KMH - Is mantigi servisi</p>
"! Banka entegrasyonunun 5 operasyonunun is mantigi katmani.
"! HTTP/JSON katmanindan bagimsizdir; unit test edilebilir.
"! TODO isaretli noktalara kurumun veri kaynagi (released CDS view /
"! ozel Z-tablolar) baglanacaktir.
CLASS zcl_okulailem_kmh_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! 1. Abone Sorgu - arti para basvurusu icin borc ozeti
    METHODS subscriber_query
      IMPORTING is_request         TYPE zif_okulailem_kmh_types=>ty_subscriber_query_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_subscriber_query_res.

    "! 2. Talimat KMH Bildirim Oncesi Sorgu - mevcut plan bilgileri
    METHODS instruction_prequery
      IMPORTING is_request         TYPE zif_okulailem_kmh_types=>ty_instr_prequery_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_instr_prequery_res.

    "! 3. Talimat KMH Bildirim - talimat kaydini olusturur
    METHODS instruction_notification
      IMPORTING is_request         TYPE zif_okulailem_kmh_types=>ty_instr_notify_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_response_header.

    "! 4. KMH Taksitli Borclari Sorgulama - plan/taksit detaylari
    METHODS installment_debt_query
      IMPORTING is_request         TYPE zif_okulailem_kmh_types=>ty_debt_query_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_debt_query_res.

    "! 5. Tahsilat Bildirim - odenen taksiti sisteme isler
    METHODS collection_notification
      IMPORTING is_request         TYPE zif_okulailem_kmh_types=>ty_collection_notify_req
      RETURNING VALUE(rs_response) TYPE zif_okulailem_kmh_types=>ty_response_header.

  PRIVATE SECTION.

    METHODS set_result
      IMPORTING iv_code          TYPE string
                iv_text          TYPE string
      RETURNING VALUE(rs_header) TYPE zif_okulailem_kmh_types=>ty_response_header.

ENDCLASS.


CLASS zcl_okulailem_kmh_service IMPLEMENTATION.

  METHOD set_result.
    rs_header-response_code        = iv_code.
    rs_header-response_description = iv_text.
  ENDMETHOD.

  METHOD subscriber_query.
    IF is_request-student_no IS INITIAL OR is_request-collection_type IS INITIAL.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'Zorunlu alanlar eksik: studentNo / collectionType' ) ).
      RETURN.
    ENDIF.

    " TODO: Ogrenci ana verisi ve borc ozetini kurum veri kaynagindan oku.
    " Ornek kalip (released CDS view uzerinden):
    "   SELECT SINGLE student_no, first_name, last_name
    "     FROM zi_student
    "     WHERE student_no = @is_request-student_no
    "     INTO CORRESPONDING FIELDS OF @rs_response.
    "   IF sy-subrc <> 0.
    "     rs_response = CORRESPONDING #( BASE ( rs_response )
    "       set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-student_not_found
    "                   iv_text = 'Ogrenci Bulunamadi' ) ).
    "     RETURN.
    "   ENDIF.
    " Ardindan toplam borc, taksit adedi ve ilk vade tarihi hesaplanir.

    rs_response-student_no = is_request-student_no.
    rs_response-term_info  = is_request-term_info.
    rs_response = CORRESPONDING #(
      BASE ( rs_response )
      set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-success
                  iv_text = 'Basarili' ) ).
  ENDMETHOD.

  METHOD instruction_prequery.
    IF is_request-student_no IS INITIAL OR is_request-collection_type IS INITIAL.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'Zorunlu alanlar eksik: studentNo / collectionType' ) ).
      RETURN.
    ENDIF.

    " TODO: Ogrencinin aktif odeme planini oku; plan_id tekil olmalidir.
    " Referans no icin UUID uretimi:
    "   rs_response-reference_no = cl_system_uuid=>create_uuid_c36_static( ).

    rs_response-student_no = is_request-student_no.
    rs_response = CORRESPONDING #(
      BASE ( rs_response )
      set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-success
                  iv_text = 'Basarili' ) ).
  ENDMETHOD.

  METHOD instruction_notification.
    IF is_request-student_no IS INITIAL
       OR is_request-plan_id IS INITIAL
       OR is_request-collection_type IS INITIAL.
      rs_response = set_result(
        iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
        iv_text = 'Zorunlu alanlar eksik: studentNo / planId / collectionType' ).
      RETURN.
    ENDIF.

    " TODO: Talimat kaydini olustur.
    " Kurallar (banka dokumani statu tablosu):
    "  - Ogrenci yoksa               -> 02 Ogrenci Bulunamadi
    "  - Plan yoksa                  -> 03 Odeme Plani Bulunamadi
    "  - Ogrencinin sozlesmesi varsa -> 04 Ogrencinin sozlesmesi mevcut
    " Kayit RAP BO uzerinden (MODIFY ENTITIES ...) veya dogrudan
    " Z-tabloya yazilarak olusturulur; islem idempotent olmalidir
    " (ayni plan icin mukerrer talimat 04 dondurur).

    rs_response = set_result(
      iv_code = zif_okulailem_kmh_types=>cs_response_code-success
      iv_text = 'Basarili' ).
  ENDMETHOD.

  METHOD installment_debt_query.
    IF is_request-student_no IS INITIAL OR is_request-collection_type IS INITIAL.
      rs_response = CORRESPONDING #(
        BASE ( rs_response )
        set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text = 'Zorunlu alanlar eksik: studentNo / collectionType' ) ).
      RETURN.
    ENDIF.

    " TODO: Plan ve taksit detaylarini oku.
    "  - is_request-plan_id doluysa sadece o plan dondurulur.
    "  - Her taksit icin reference_no zorunludur (tahsilat bildiriminde
    "    geri gelecektir).

    rs_response-student_no = is_request-student_no.
    rs_response = CORRESPONDING #(
      BASE ( rs_response )
      set_result( iv_code = zif_okulailem_kmh_types=>cs_response_code-success
                  iv_text = 'Basarili' ) ).
  ENDMETHOD.

  METHOD collection_notification.
    IF is_request-student_no IS INITIAL
       OR is_request-payment_amount IS INITIAL
       OR is_request-payment_currency IS INITIAL
       OR is_request-payment_date IS INITIAL
       OR is_request-installment_id IS INITIAL
       OR is_request-installment_reference_no IS INITIAL.
      rs_response = set_result(
        iv_code = zif_okulailem_kmh_types=>cs_response_code-invalid_request
        iv_text = 'Zorunlu alanlar eksik: bkz. API sozlesmesi /collection-notification' ).
      RETURN.
    ENDIF.

    " TODO: Tahsilati isle.
    "  - installment_reference_no ile taksit dogrulanir; bulunamazsa 03.
    "  - Ayni referans icin mukerrer bildirim idempotent ele alinmalidir
    "    (ikinci cagri hata degil, ayni sonucu dondurur).
    "  - Muhasebe entegrasyonu gerekiyorsa released API kullanilir
    "    (orn. Journal Entry - API_JOURNALENTRYITEMBASIC_SRV / BTP uzerinden).

    rs_response = set_result(
      iv_code = zif_okulailem_kmh_types=>cs_response_code-success
      iv_text = 'Basarili' ).
  ENDMETHOD.

ENDCLASS.
