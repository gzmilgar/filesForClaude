"! <p class="shorttext synchronized" lang="tr">Okul Ailem KMH - Veri tipleri ve sabitler</p>
"! Banka entegrasyonu REST servislerinin istek/yanit yapilari.
"! JSON alan adlari camelCase'dir; XCO donusumu ile underscore
"! alan adlarina map edilir (orn. studentNo -> student_no).
INTERFACE zif_okulailem_kmh_types
  PUBLIC.

  TYPES ty_amount TYPE p LENGTH 12 DECIMALS 2.

  "--------------------------------------------------------------
  " Ortak sonuc alanlari
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_response_header,
           response_code        TYPE string,
           response_description TYPE string,
         END OF ty_response_header.

  " Durum kodlari - KMH ve ATS (pesin) akislari icin ORTAK set.
  " 01-04 KMH dokumanindaki statu tablosu; 05-07 ATS dokumanindaki
  " banka standart hata aciklamalarinin karsiligi (kodlari kurum
  " belirleyip bankaya ayri dokumanla iletir); 98/99 kurum tarafi.
  " Tum set banka ile mutabik kalinmalidir.
  CONSTANTS: BEGIN OF cs_response_code,
               success            TYPE string VALUE '01', " Islem basarili
               student_not_found  TYPE string VALUE '02', " Abone/ogrenci bulunamadi
               plan_not_found     TYPE string VALUE '03', " Borc/odeme plani bulunamadi
               contract_exists    TYPE string VALUE '04', " Sozlesme mevcut / bankanizdan talimatli
               other_bank_instr   TYPE string VALUE '05', " Baska banka tarafindan talimatli
               cancel_wrong_day   TYPE string VALUE '06', " Farkli gune ait islem iptal edilemez
               already_collected  TYPE string VALUE '07', " Zaten tahsil edilmis
               invalid_request    TYPE string VALUE '98',
               technical_error    TYPE string VALUE '99',
             END OF cs_response_code.

  "--------------------------------------------------------------
  " 1. Abone Sorgu (/subscriber-query)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_subscriber_query_req,
           student_no      TYPE string, " Zorunlu
           term_info       TYPE string, " Opsiyonel donem filtresi
           collection_type TYPE string, " Zorunlu (orn. EGITIM)
         END OF ty_subscriber_query_req.

  TYPES: BEGIN OF ty_subscriber_query_res,
           student_no          TYPE string,
           total_amount        TYPE ty_amount,
           installment_count   TYPE i,
           maturity_start_date TYPE string, " ISO 8601 (YYYY-MM-DD)
           first_name          TYPE string,
           last_name           TYPE string,
           term_info           TYPE string.
           INCLUDE TYPE ty_response_header.
  TYPES: END OF ty_subscriber_query_res.

  "--------------------------------------------------------------
  " 2. Talimat KMH Bildirim Oncesi Sorgu (/instruction-prequery)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_instr_prequery_req,
           student_no      TYPE string,
           collection_type TYPE string,
         END OF ty_instr_prequery_req.

  TYPES: BEGIN OF ty_instr_prequery_res,
           national_id  TYPE string, " TC kimlik no - loglarda maskelenmeli
           student_no   TYPE string,
           full_name    TYPE string,
           plan_id      TYPE string, " Tekil (unique) plan ID
           plan_name    TYPE string,
           plan_season  TYPE string,
           reference_no TYPE string.
           INCLUDE TYPE ty_response_header.
  TYPES: END OF ty_instr_prequery_res.

  "--------------------------------------------------------------
  " 3. Talimat KMH Bildirim (/instruction-notification)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_instr_notify_req,
           student_no      TYPE string,
           plan_id         TYPE string,
           collection_type TYPE string,
         END OF ty_instr_notify_req.

  " Yanit: sadece ortak sonuc alanlari (ty_response_header)

  "--------------------------------------------------------------
  " 4. KMH Taksitli Borclari Sorgulama (/installment-debt-query)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_debt_query_req,
           student_no      TYPE string,
           plan_id         TYPE string, " Opsiyonel - verilirse tek plan doner
           collection_type TYPE string,
         END OF ty_debt_query_req.

  TYPES: BEGIN OF ty_installment,
           installment_id     TYPE string,
           installment_amount TYPE ty_amount,
           due_date           TYPE string, " ISO 8601
           reference_no       TYPE string,
         END OF ty_installment,
         tt_installment TYPE STANDARD TABLE OF ty_installment WITH EMPTY KEY.

  TYPES: BEGIN OF ty_payment_plan,
           plan_id         TYPE string,
           plan_name       TYPE string,
           plan_season     TYPE string,
           total_amount    TYPE ty_amount,
           collection_type TYPE string,
           currency        TYPE string, " ISO 4217 (orn. TRY)
           installments    TYPE tt_installment,
         END OF ty_payment_plan,
         tt_payment_plan TYPE STANDARD TABLE OF ty_payment_plan WITH EMPTY KEY.

  TYPES: BEGIN OF ty_debt_query_res,
           student_no    TYPE string,
           full_name     TYPE string,
           payment_plans TYPE tt_payment_plan.
           INCLUDE TYPE ty_response_header.
  TYPES: END OF ty_debt_query_res.

  "--------------------------------------------------------------
  " 5. Tahsilat Bildirim (/collection-notification)
  "--------------------------------------------------------------
  TYPES: BEGIN OF ty_collection_notify_req,
           student_no               TYPE string,
           payment_amount           TYPE ty_amount,
           payment_currency         TYPE string,
           payment_date             TYPE string, " ISO 8601
           installment_id           TYPE string,
           installment_reference_no TYPE string,
         END OF ty_collection_notify_req.

  " Yanit: sadece ortak sonuc alanlari (ty_response_header)

ENDINTERFACE.
