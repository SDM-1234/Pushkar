namespace Pushkar.Pushkar;

using Microsoft.Foundation.Navigate;
using Microsoft.Sales.Receivables;

reportextension 50107 DocumentEntries extends "Document Entries"
{
    dataset
    {
        add("Detailed Cust. Ledg. Entry")
        {
            column(AppliedInvoiceNo_DtldCustLedgEntry; AppliedInvoiceNo)
            {
                Caption = 'Invoice No.';
            }
        }

        modify("Detailed Cust. Ledg. Entry")
        {
            trigger OnAfterAfterGetRecord()
            begin
                AppliedInvoiceNo := '';

                ApplicationDetailedCustLedgEntry.Reset();
                ApplicationDetailedCustLedgEntry.SetRange(
                    "Cust. Ledger Entry No.", "Detailed Cust. Ledg. Entry"."Cust. Ledger Entry No.");
                ApplicationDetailedCustLedgEntry.SetRange(
                    "Entry Type", ApplicationDetailedCustLedgEntry."Entry Type"::"Initial Entry");
                ApplicationDetailedCustLedgEntry.SetRange(
"Document Type", ApplicationDetailedCustLedgEntry."Document Type"::Invoice);

                if ApplicationDetailedCustLedgEntry.FindFirst() then
                    AppliedInvoiceNo := ApplicationDetailedCustLedgEntry."Document No."
                else
                    AppliedInvoiceNo := 'NA';
            end;
        }
    }


    rendering
    {
        layout(DocumentEntriesPTPL)
        {
            Type = RDLC;
            LayoutFile = 'src/reportlayouts/DocumentEntries.rdl';
        }
    }
    var
        ApplicationDetailedCustLedgEntry: Record "Detailed Cust. Ledg. Entry";
        InvoiceInitialDetailedCustLedgEntry: Record "Detailed Cust. Ledg. Entry";
        AppliedInvoiceNo: Text[2048];



}
