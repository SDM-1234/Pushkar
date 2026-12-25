namespace Pushkar.Pushkar;

using Microsoft.Purchases.History;

pageextension 50100 "PostedPurchaseInvoice" extends "Posted Purchase Invoice"
{
    actions
    {
        addafter(Print)
        {
            action(PrintRCMInvoice)
            {
                ApplicationArea = All;
                Caption = 'RCM Invoice';
                ToolTip = 'Print the RCM invoice for the selected posted purchase invoice.';
                Image = Print;

                trigger OnAction()
                var
                    RCMInvoiceReport: Report "RCM Invoice";
                begin
                    RCMInvoiceReport.SetInvoiceNo(Rec."No.");
                    RCMInvoiceReport.RunModal();
                end;
            }
        }

        addlast(Category_Category4)
        {
            actionref(PrintRCMInvoice_Promoted; PrintRCMInvoice)
            {
            }
        }
    }
}
