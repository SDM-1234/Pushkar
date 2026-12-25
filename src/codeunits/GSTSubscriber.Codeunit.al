namespace Pushkar.Pushkar;

using Microsoft.Finance.GST.Sales;
using Microsoft.Sales.History;
using Pushkar.Pushkar;

codeunit 50115 "GST Subscriber"
{
    trigger OnRun()
    begin

    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"e-Invoice Json Handler", OnBeforeExportAsJson, '', false, false)]
    local procedure "e-Invoice Json Handler_OnBeforeExportAsJson"(var JsonArrayData: JsonArray; var JObject: JsonObject; FileName: Text[20]; var IsHandled: Boolean)
    var
        SingleInstanceCU: Codeunit SingleInstanceCU;
    begin
        if SingleInstanceCU.GetBulkEInvoices() then begin
            SingleInstanceCU.AddEinvoiceJsonArray(JObject);
            IsHandled := true;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"e-Invoice Json Handler", OnBeforeFindSalesInvoiceLineSetFilter, '', false, false)]
    local procedure "e-Invoice Json Handler_OnBeforeFindSalesInvoiceLineSetFilter"(DocumentNo: Text[20]; var SalesInvoiceLine: Record "Sales Invoice Line")
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SingleInstanceCU: Codeunit SingleInstanceCU;
    begin
        SingleInstanceCU.SetIsJobWorkEInvoice(false);
        if SalesInvoiceHeader.Get(DocumentNo) then
            SingleInstanceCU.SetIsJobWorkEInvoice(SalesInvoiceHeader."Transaction Type" = 'JOB WORK');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"e-Invoice Json Handler", OnBeforeFindSalesCrMemoLineSetFilter, '', false, false)]
    local procedure "e-Invoice Json Handler_OnBeforeFindSalesCrMemoLineSetFilter"(DocumentNo: Text[20]; var SalesCrMemoLine: Record "Sales Cr.Memo Line")
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        SingleInstanceCU: Codeunit SingleInstanceCU;
    begin
        SingleInstanceCU.SetIsJobWorkEInvoice(false);
        if SalesCrMemoHeader.Get(DocumentNo) then
            SingleInstanceCU.SetIsJobWorkEInvoice(SalesCrMemoHeader."Transaction Type" = 'JOB WORK');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"e-Invoice Json Handler", OnBeforeWriteItem, '', false, false)]
    local procedure "e-Invoice Json Handler_OnBeforeWriteItem"(var IsServc: Text[1]; var UnitOfMeasure: Text[3])
    var
        SingleInstanceCU: Codeunit SingleInstanceCU;
    begin
        if SingleInstanceCU.GetIsJobWorkEInvoice() then
            IsServc := 'Y';
    end;
}