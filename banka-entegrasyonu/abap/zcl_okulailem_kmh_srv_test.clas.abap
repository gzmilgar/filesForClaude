"! <p class="shorttext synchronized" lang="tr">Okul Ailem KMH - Servis unit testleri</p>
"! Is mantigi katmaninin dogrulama kurallarini test eder.
"! Veri erisimi baglandiginda test double (CDS test double framework /
"! interface mock) ile genisletilmelidir.
CLASS zcl_okulailem_kmh_srv_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO zcl_okulailem_kmh_service.

    METHODS setup.

    METHODS subscriber_query_missing_field FOR TESTING.
    METHODS subscriber_query_ok            FOR TESTING.
    METHODS instr_notify_missing_plan      FOR TESTING.
    METHODS collection_missing_reference   FOR TESTING.

ENDCLASS.


CLASS zcl_okulailem_kmh_srv_test IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW #( ).
  ENDMETHOD.

  METHOD subscriber_query_missing_field.
    DATA(ls_response) = mo_cut->subscriber_query( VALUE #( student_no = '2090' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'collectionType eksikken 98 donmeli' ).
  ENDMETHOD.

  METHOD subscriber_query_ok.
    DATA(ls_response) = mo_cut->subscriber_query( VALUE #(
      student_no      = '2090'
      collection_type = 'EGITIM' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-success ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_response-student_no
      exp = '2090' ).
  ENDMETHOD.

  METHOD instr_notify_missing_plan.
    DATA(ls_response) = mo_cut->instruction_notification( VALUE #(
      student_no      = '2090'
      collection_type = 'EGITIM' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'planId eksikken 98 donmeli' ).
  ENDMETHOD.

  METHOD collection_missing_reference.
    DATA(ls_response) = mo_cut->collection_notification( VALUE #(
      student_no       = '2090'
      payment_amount   = '50000.00'
      payment_currency = 'TRY'
      payment_date     = '2026-01-15'
      installment_id   = '1' ) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_response-response_code
      exp = zif_okulailem_kmh_types=>cs_response_code-invalid_request
      msg = 'installmentReferenceNo eksikken 98 donmeli' ).
  ENDMETHOD.

ENDCLASS.
