"! <p class="shorttext synchronized" lang="tr">ATS (Pesin Tahsilat) - Servis unit testleri</p>
"! Is mantigi katmaninin dogrulama kurallarini test eder.
CLASS zcl_okulailem_ats_srv_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO zcl_okulailem_ats_service.

    METHODS setup.

    METHODS debt_query_missing_subscriber FOR TESTING.
    METHODS debt_query_ok                 FOR TESTING.
    METHODS payment_missing_invoice       FOR TESTING.
    METHODS cancel_missing_reference      FOR TESTING.
    METHODS recon_invalid_query_type      FOR TESTING.
    METHODS recon_ok                      FOR TESTING.

ENDCLASS.


CLASS zcl_okulailem_ats_srv_test IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW #( ).
  ENDMETHOD.

  METHOD debt_query_missing_subscriber.
    DATA(ls_response) = mo_cut->debt_query( VALUE #( collection_type = 'EGITIM_PESIN' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'subscriberNo eksikken 98 donmeli' ).
  ENDMETHOD.

  METHOD debt_query_ok.
    DATA(ls_response) = mo_cut->debt_query( VALUE #(
      subscriber_no   = '2090'
      collection_type = 'EGITIM_PESIN' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-success ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_response-subscriber_no
      exp = '2090' ).
  ENDMETHOD.

  METHOD payment_missing_invoice.
    DATA(ls_response) = mo_cut->payment_notification( VALUE #(
      subscriber_no = '2090' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'invoiceNo eksikken 98 donmeli' ).
  ENDMETHOD.

  METHOD cancel_missing_reference.
    DATA(ls_response) = mo_cut->payment_cancellation( VALUE #( ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'transactionReferenceNo eksikken 98 donmeli' ).
  ENDMETHOD.

  METHOD recon_invalid_query_type.
    DATA(ls_response) = mo_cut->reconciliation( VALUE #(
      reconciliation_date = '2026-08-04'
      query_type          = 'X' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'Gecersiz queryType icin 98 donmeli' ).
  ENDMETHOD.

  METHOD recon_ok.
    DATA(ls_response) = mo_cut->reconciliation( VALUE #(
      reconciliation_date = '2026-08-04'
      query_type          = zif_okulailem_ats_types=>cs_query_type-detail ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-success ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_response-reconciliation_date
      exp = '2026-08-04' ).
  ENDMETHOD.

ENDCLASS.
