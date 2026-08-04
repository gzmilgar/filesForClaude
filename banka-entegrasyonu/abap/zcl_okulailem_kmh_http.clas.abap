"! <p class="shorttext synchronized" lang="tr">Banka Entegrasyonu - HTTP servis handler (ICF)</p>
"! Klasik ICF (SICF) servisine baglanan handler sinifi.
"! TEK servis altinda iki akisi barindirir:
"!   - KMH (Okul Ailem, taksitli) operasyonlari
"!   - ATS (Yillik/Donemlik Pesin) operasyonlari
"! SICF'te /sap/bc/ altinda bir servis node'u olusturulup
"! Handler List'e bu sinif eklenir; orn:
"!   /sap/bc/okulailem_kmh/subscriber-query
"! REST semantigi:
"!   - Sorgulama operasyonlari GET (parametreler query string'de)
"!   - Durum degistiren bildirimler POST (JSON govde)
"! JSON serilestirme XCO kutuphanesi ile yapilir;
"! camelCase <-> underscore donusumu otomatiktir.
CLASS zcl_okulailem_kmh_http DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_extension.

  PRIVATE SECTION.
    CONSTANTS: BEGIN OF cs_path,
                 " KMH (Okul Ailem) akisi
                 subscriber_query    TYPE string VALUE '/subscriber-query',
                 instruction_prequery TYPE string VALUE '/instruction-prequery',
                 instruction_notify  TYPE string VALUE '/instruction-notification',
                 debt_query          TYPE string VALUE '/installment-debt-query',
                 collection_notify   TYPE string VALUE '/collection-notification',
                 " ATS (Yillik/Donemlik Pesin) akisi
                 ats_debt_query      TYPE string VALUE '/debt-query',
                 ats_payment_notify  TYPE string VALUE '/payment-notification',
                 ats_payment_cancel  TYPE string VALUE '/payment-cancellation',
                 ats_reconciliation  TYPE string VALUE '/reconciliation',
               END OF cs_path.

    CONSTANTS: cv_content_type TYPE string VALUE 'application/json; charset=utf-8',
               cv_get          TYPE string VALUE 'GET',
               cv_post         TYPE string VALUE 'POST'.

    DATA mo_service     TYPE REF TO zcl_okulailem_kmh_service.
    DATA mo_ats_service TYPE REF TO zcl_okulailem_ats_service.

    "! JSON govdesini ABAP yapisina cozer (camelCase -> underscore)
    METHODS from_json
      IMPORTING iv_json TYPE string
      CHANGING  cs_data TYPE any.

    "! ABAP yapisini JSON'a serilestirir (underscore -> camelCase)
    METHODS to_json
      IMPORTING is_data        TYPE any
      RETURNING VALUE(rv_json) TYPE string.

    METHODS send_json
      IMPORTING io_response TYPE REF TO if_http_response
                iv_status   TYPE i
                is_data     TYPE any.

    METHODS send_error
      IMPORTING io_response TYPE REF TO if_http_response
                iv_status   TYPE i
                iv_code     TYPE string
                iv_text     TYPE string.

    "! Beklenen HTTP metodunu kontrol eder; uymazsa 405 doner
    METHODS check_method
      IMPORTING iv_actual        TYPE string
                iv_expected      TYPE string
                io_response      TYPE REF TO if_http_response
      RETURNING VALUE(rv_valid)  TYPE abap_bool.

ENDCLASS.


CLASS zcl_okulailem_kmh_http IMPLEMENTATION.

  METHOD if_http_extension~handle_request.

    mo_service     = NEW zcl_okulailem_kmh_service( ).
    mo_ats_service = NEW zcl_okulailem_ats_service( ).

    DATA(lo_request)  = server->request.
    DATA(lo_response) = server->response.

    TRY.
        DATA(lv_method) = lo_request->get_header_field( '~request_method' ).
        DATA(lv_path)   = to_lower( lo_request->get_header_field( '~path_info' ) ).

        CASE lv_path.

          "----------------------------------------------------------
          " Sorgulama operasyonlari - GET, parametreler query string'de
          "----------------------------------------------------------
          WHEN cs_path-subscriber_query.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_get
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA(ls_sub_req) = VALUE zif_okulailem_kmh_types=>ty_subscriber_query_req(
              student_no      = lo_request->get_form_field( 'studentNo' )
              term_info       = lo_request->get_form_field( 'termInfo' )
              collection_type = lo_request->get_form_field( 'collectionType' ) ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_service->subscriber_query( ls_sub_req ) ).

          WHEN cs_path-instruction_prequery.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_get
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA(ls_pre_req) = VALUE zif_okulailem_kmh_types=>ty_instr_prequery_req(
              student_no      = lo_request->get_form_field( 'studentNo' )
              collection_type = lo_request->get_form_field( 'collectionType' ) ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_service->instruction_prequery( ls_pre_req ) ).

          WHEN cs_path-debt_query.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_get
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA(ls_debt_req) = VALUE zif_okulailem_kmh_types=>ty_debt_query_req(
              student_no      = lo_request->get_form_field( 'studentNo' )
              plan_id         = lo_request->get_form_field( 'planId' )
              collection_type = lo_request->get_form_field( 'collectionType' ) ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_service->installment_debt_query( ls_debt_req ) ).

          "----------------------------------------------------------
          " Bildirim operasyonlari - POST, JSON govde
          "----------------------------------------------------------
          WHEN cs_path-instruction_notify.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_post
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA ls_ins_req TYPE zif_okulailem_kmh_types=>ty_instr_notify_req.
            from_json( EXPORTING iv_json = lo_request->get_cdata( )
                       CHANGING  cs_data = ls_ins_req ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_service->instruction_notification( ls_ins_req ) ).

          WHEN cs_path-collection_notify.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_post
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA ls_col_req TYPE zif_okulailem_kmh_types=>ty_collection_notify_req.
            from_json( EXPORTING iv_json = lo_request->get_cdata( )
                       CHANGING  cs_data = ls_col_req ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_service->collection_notification( ls_col_req ) ).

          "----------------------------------------------------------
          " ATS (Yillik/Donemlik Pesin) - sorgular GET, bildirimler POST
          "----------------------------------------------------------
          WHEN cs_path-ats_debt_query.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_get
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA(ls_ats_debt_req) = VALUE zif_okulailem_ats_types=>ty_debt_query_req(
              subscriber_no    = lo_request->get_form_field( 'subscriberNo' )
              collection_type  = lo_request->get_form_field( 'collectionType' )
              term             = lo_request->get_form_field( 'term' )
              due_date         = lo_request->get_form_field( 'dueDate' )
              bank_code        = lo_request->get_form_field( 'bankCode' )
              institution_code = lo_request->get_form_field( 'institutionCode' )
              channel_code     = lo_request->get_form_field( 'channelCode' ) ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_ats_service->debt_query( ls_ats_debt_req ) ).

          WHEN cs_path-ats_payment_notify.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_post
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA ls_pay_req TYPE zif_okulailem_ats_types=>ty_payment_notify_req.
            from_json( EXPORTING iv_json = lo_request->get_cdata( )
                       CHANGING  cs_data = ls_pay_req ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_ats_service->payment_notification( ls_pay_req ) ).

          WHEN cs_path-ats_payment_cancel.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_post
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA ls_cancel_req TYPE zif_okulailem_ats_types=>ty_payment_cancel_req.
            from_json( EXPORTING iv_json = lo_request->get_cdata( )
                       CHANGING  cs_data = ls_cancel_req ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_ats_service->payment_cancellation( ls_cancel_req ) ).

          WHEN cs_path-ats_reconciliation.
            IF check_method( iv_actual   = lv_method
                             iv_expected = cv_get
                             io_response = lo_response ) = abap_false.
              RETURN.
            ENDIF.
            DATA(ls_recon_req) = VALUE zif_okulailem_ats_types=>ty_recon_req(
              reconciliation_date = lo_request->get_form_field( 'reconciliationDate' )
              query_type          = lo_request->get_form_field( 'queryType' )
              reconciliation_type = lo_request->get_form_field( 'reconciliationType' )
              bank_code           = lo_request->get_form_field( 'bankCode' )
              institution_code    = lo_request->get_form_field( 'institutionCode' )
              user_code           = lo_request->get_form_field( 'userCode' ) ).
            send_json( io_response = lo_response
                       iv_status   = 200
                       is_data     = mo_ats_service->reconciliation( ls_recon_req ) ).

          WHEN OTHERS.
            send_error( io_response = lo_response
                        iv_status   = 404
                        iv_code     = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                        iv_text     = |Bilinmeyen operasyon: { lv_path }| ).
        ENDCASE.

      CATCH cx_sxml_error cx_xco_runtime_exception INTO DATA(lx_parse).
        " Gecersiz JSON govdesi
        send_error( io_response = lo_response
                    iv_status   = 400
                    iv_code     = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                    iv_text     = |Gecersiz istek govdesi: { lx_parse->get_text( ) }| ).

      CATCH cx_root INTO DATA(lx_error).
        " Beklenmeyen teknik hata - detay loglanir, bankaya generic mesaj doner
        " TODO: Application Log (BAL) ile hata detayini logla;
        "       TC kimlik no gibi kisisel verileri maskeleyerek.
        send_error( io_response = lo_response
                    iv_status   = 500
                    iv_code     = zif_okulailem_kmh_types=>cs_response_code-technical_error
                    iv_text     = 'Teknik hata olustu' ).
    ENDTRY.

  ENDMETHOD.

  METHOD check_method.
    IF iv_actual = iv_expected.
      rv_valid = abap_true.
      RETURN.
    ENDIF.
    rv_valid = abap_false.
    send_error( io_response = io_response
                iv_status   = 405
                iv_code     = zif_okulailem_kmh_types=>cs_response_code-invalid_request
                iv_text     = |Bu operasyon icin { iv_expected } metodu kullanilmalidir| ).
  ENDMETHOD.

  METHOD from_json.
    xco_cp_json=>data->from_string( iv_json )->apply( VALUE #(
      ( xco_cp_json=>transformation->camel_case_to_underscore )
    ) )->write_to( REF #( cs_data ) ).
  ENDMETHOD.

  METHOD to_json.
    rv_json = xco_cp_json=>data->from_abap( is_data )->apply( VALUE #(
      ( xco_cp_json=>transformation->underscore_to_camel_case )
    ) )->to_string( ).
  ENDMETHOD.

  METHOD send_json.
    io_response->set_status( code   = iv_status
                             reason = COND #( WHEN iv_status = 200 THEN 'OK' ELSE 'Error' ) ).
    io_response->set_content_type( cv_content_type ).
    " Kisisel veri iceren yanitlar ara katmanlarda cache'lenmemeli
    io_response->set_header_field( name  = 'Cache-Control'
                                   value = 'no-store' ).
    io_response->set_cdata( to_json( is_data ) ).
  ENDMETHOD.

  METHOD send_error.
    DATA(ls_header) = VALUE zif_okulailem_kmh_types=>ty_response_header(
      response_code        = iv_code
      response_description = iv_text ).
    send_json( io_response = io_response
               iv_status   = iv_status
               is_data     = ls_header ).
  ENDMETHOD.

ENDCLASS.
