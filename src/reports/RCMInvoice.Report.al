namespace Pushkar.Pushkar;

using Microsoft.Finance.GST.Base;
using Microsoft.Finance.Reports;
using Microsoft.Finance.TaxBase;
using Microsoft.Finance.TaxEngine.TaxTypeHandler;
using Microsoft.Foundation.Company;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Vendor;

report 50119 "RCM Invoice"
{
    ApplicationArea = All;
    Caption = 'RCM Invoice';
    DefaultRenderingLayout = RCMRDLC;
    UsageCategory = ReportsAndAnalysis;
    PreviewMode = PrintLayout;

    dataset
    {
        dataitem(PurchInvHeader; "Purch. Inv. Header")
        {
            column(InvoiceNo; "No.")
            {
                Caption = 'Invoice No.';
            }

            column(InvoiceDate; "Posting Date")
            {
                Caption = 'Date';
            }

            column(SupplierName; VendorName)
            {
                Caption = 'Supplier Name';
            }

            column(SupplierAddress; VendorAddress)
            {
                Caption = 'Supplier Address';
            }

            column(SupplierAddress2; VendorAddress2)
            {
                Caption = 'Supplier Address 2';
            }

            column(SupplierCity; VendorCity)
            {
                Caption = 'Supplier City';
            }

            column(SupplierGSTNo; SupplierGSTNo)
            {
                Caption = 'Supplier GST No.';
            }

            column(RecipientName; CompanyInfo.Name)
            {
                Caption = 'Recipient Name';
            }

            column(RecipientAddress; CompanyInfo.Address)
            {
                Caption = 'Recipient Address';
            }

            column(RecipientAddress2; CompanyInfo."Address 2")
            {
                Caption = 'Recipient Address 2';
            }

            column(RecipientCity; CompanyInfo.City)
            {
                Caption = 'Recipient City';
            }

            column(RecipientPostCode; CompanyInfo."Post Code")
            {
                Caption = 'Recipient Post Code';
            }

            column(RecipientState; RecipientState)
            {
                Caption = 'Recipient State';
            }

            column(RecipientGSTNo; RecipientGSTNo)
            {
                Caption = 'Recipient GST No.';
            }

            column(SupplierState; SupplierState)
            {
                Caption = 'Supplier State';
            }

            column(ModeOfTransport; ModeOfTransport)
            {
                Caption = 'Mode of Transport';
            }

            column(VehicleNo; "Vehicle No.")
            {
                Caption = 'Vehicle No.';
            }

            column(Destination; VendorCity)
            {
                Caption = 'Destination';
            }

            column(CGSTTotal; InvoiceCGSTAmount)
            {
                Caption = 'CGST Total';
            }

            column(SGSTTotal; InvoiceSGSTAmount)
            {
                Caption = 'SGST Total';
            }

            column(IGSTTotal; InvoiceIGSTAmount)
            {
                Caption = 'IGST Total';
            }

            column(CGSTPercentTotal; InvoiceCGSTPercent)
            {
                Caption = 'CGST Rate';
            }

            column(SGSTPercentTotal; InvoiceSGSTPercent)
            {
                Caption = 'SGST Rate';
            }

            column(IGSTPercentTotal; InvoiceIGSTPercent)
            {
                Caption = 'IGST Rate';
            }

            column(TaxableTotal; InvoiceTaxableAmount)
            {
                Caption = 'Taxable Amount';
            }

            column(InvoiceTotal; InvoiceTotalAmount)
            {
                Caption = 'Invoice Total';
            }

            column(AmountInWords; AmountInWords)
            {
                Caption = 'Amount in Words';
            }

            dataitem(PurchInvLine; "Purch. Inv. Line")
            {
                DataItemLinkReference = PurchInvHeader;
                DataItemLink = "Document No." = field("No.");
                DataItemTableView = sorting("Document No.", "Line No.");

                column(SlNo; LineNo)
                {
                    Caption = 'Sl. No.';
                }

                column(Description; Description)
                {
                    Caption = 'Services or Product';
                }

                column(HSNSACCode; "HSN/SAC Code")
                {
                    Caption = 'HSN/SAC';
                }

                column(Quantity; Quantity)
                {
                    Caption = 'Qty.';
                }

                column(UnitOfMeasure; "Unit of Measure Code")
                {
                    Caption = 'Unit';
                }

                column(UnitRate; "Direct Unit Cost")
                {
                    Caption = 'Rate';
                }

                column(LineTaxableAmount; "Amount")
                {
                    Caption = 'Taxable Amount';
                }

                column(LineCGSTAmount; LineCGSTAmount)
                {
                    Caption = 'CGST Amount';
                }

                column(LineCGSTPercent; LineCGSTPercent)
                {
                    Caption = 'CGST Rate';
                }

                column(LineSGSTAmount; LineSGSTAmount)
                {
                    Caption = 'SGST Amount';
                }

                column(LineSGSTPercent; LineSGSTPercent)
                {
                    Caption = 'SGST Rate';
                }

                column(LineIGSTAmount; LineIGSTAmount)
                {
                    Caption = 'IGST Amount';
                }

                column(LineIGSTPercent; LineIGSTPercent)
                {
                    Caption = 'IGST Rate';
                }

                column(LineTotalAmount; LineTotalAmount)
                {
                    Caption = 'Total Amount';
                }

                trigger OnPreDataItem()
                begin
                    SetFilter(Type, '<>%1', Type::" ");
                end;

                trigger OnAfterGetRecord()
                begin
                    LineNo += 1;
                    CalculateLineGST(PurchInvLine);
                    LineTotalAmount :=
                        Amount + LineCGSTAmount + LineSGSTAmount + LineIGSTAmount;
                end;
            }

            trigger OnPreDataItem()
            begin
                if InvoiceNo = '' then
                    Error(InvoiceNoRequiredErr);

                SetRange("No.", InvoiceNo);
            end;

            trigger OnAfterGetRecord()
            begin
                Clear(VendorName);
                Clear(VendorAddress);
                Clear(VendorAddress2);
                Clear(VendorCity);
                Clear(SupplierGSTNo);
                if Vendor.Get("Buy-from Vendor No.") then begin
                    VendorName := Vendor.Name;
                    VendorAddress := Vendor.Address;
                    VendorAddress2 := Vendor."Address 2";
                    VendorCity := Vendor.City;
                    SupplierGSTNo := Vendor."GST Registration No.";
                end;
                if SupplierGSTNo = '' then begin
                    DetailedGSTLedgerEntry.Reset();
                    DetailedGSTLedgerEntry.SetRange("Document No.", "No.");
                    DetailedGSTLedgerEntry.SetRange(
                        "Entry Type", DetailedGSTLedgerEntry."Entry Type"::"Initial Entry");
                    if DetailedGSTLedgerEntry.FindFirst() then
                        SupplierGSTNo := CopyStr(
                            Format(PurchInvHeader."GST Vendor Type"), 1, MaxStrLen(SupplierGSTNo));
                end;

                Clear(SupplierState);
                if Vendor."State Code" <> '' then
                    if StateRec.Get(Vendor."State Code") then
                        SupplierState := StateRec.Description;

                Clear(RecipientState);
                Clear(RecipientGSTNo);
                RecipientGSTNo := CompanyInfo."GST Registration No.";
                if CompanyInfo."State Code" <> '' then
                    if StateRec.Get(CompanyInfo."State Code") then
                        RecipientState := StateRec.Description;

                Clear(LineNo);
                CalculateInvoiceTotals();
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Transport)
                {
                    Caption = 'Invoice Details';

                    field(InvoiceNo; InvoiceNo)
                    {
                        ApplicationArea = All;
                        Caption = 'Posted Purchase Invoice No.';
                        TableRelation = "Purch. Inv. Header"."No.";
                    }
                }
            }
        }
    }

    rendering
    {
        layout(RCMRDLC)
        {
            Type = RDLC;
            LayoutFile = 'src/reportLayouts/RCMInvoice.rdl';
        }
    }

    trigger OnPreReport()
    begin
        CompanyInfo.Get();
    end;

    procedure SetInvoiceNo(NewInvoiceNo: Code[20])
    begin
        InvoiceNo := NewInvoiceNo;
    end;

    var
        CompanyInfo: Record "Company Information";
        Vendor: Record Vendor;
        StateRec: Record State;
        DetailedGSTLedgerEntry: Record "Detailed GST Ledger Entry";
        PostedVoucher: Report "Posted Voucher";
        ModeOfTransport: Text[50];
        InvoiceNo: Code[20];
        VendorName: Text[100];
        VendorAddress: Text[100];
        VendorAddress2: Text[50];
        VendorCity: Text[30];
        SupplierGSTNo: Code[20];
        SupplierState: Text[50];
        RecipientState: Text[50];
        RecipientGSTNo: Code[20];
        LineNo: Integer;
        LineCGSTAmount: Decimal;
        LineCGSTPercent: Decimal;
        LineSGSTAmount: Decimal;
        LineSGSTPercent: Decimal;
        LineIGSTAmount: Decimal;
        LineIGSTPercent: Decimal;
        LineTotalAmount: Decimal;
        InvoiceTaxableAmount: Decimal;
        InvoiceCGSTAmount: Decimal;
        InvoiceSGSTAmount: Decimal;
        InvoiceIGSTAmount: Decimal;
        InvoiceCGSTPercent: Decimal;
        InvoiceSGSTPercent: Decimal;
        InvoiceIGSTPercent: Decimal;
        InvoiceTotalAmount: Decimal;
        AmountInWords: Text[160];
        AmountText: array[2] of Text[80];
        CGSTLbl: Label 'CGST';
        SGSTLbl: Label 'SGST';
        IGSTLbl: Label 'IGST';
        InvoiceNoRequiredErr: Label 'Select a posted purchase invoice before running this report.';

    local procedure CalculateInvoiceTotals()
    var
        InvoiceLine: Record "Purch. Inv. Line";
    begin
        Clear(InvoiceTaxableAmount);
        Clear(InvoiceCGSTAmount);
        Clear(InvoiceSGSTAmount);
        Clear(InvoiceIGSTAmount);
        Clear(InvoiceCGSTPercent);
        Clear(InvoiceSGSTPercent);
        Clear(InvoiceIGSTPercent);
        Clear(InvoiceTotalAmount);

        InvoiceLine.SetRange("Document No.", PurchInvHeader."No.");
        InvoiceLine.SetFilter(Type, '<>%1', InvoiceLine.Type::" ");
        if InvoiceLine.FindSet() then
            repeat
                CalculateLineGST(InvoiceLine);
                InvoiceTaxableAmount += InvoiceLine.Amount;
                InvoiceCGSTAmount += LineCGSTAmount;
                InvoiceSGSTAmount += LineSGSTAmount;
                InvoiceIGSTAmount += LineIGSTAmount;
                if (InvoiceCGSTPercent = 0) and (LineCGSTPercent <> 0) then
                    InvoiceCGSTPercent := LineCGSTPercent;
                if (InvoiceSGSTPercent = 0) and (LineSGSTPercent <> 0) then
                    InvoiceSGSTPercent := LineSGSTPercent;
                if (InvoiceIGSTPercent = 0) and (LineIGSTPercent <> 0) then
                    InvoiceIGSTPercent := LineIGSTPercent;
            until InvoiceLine.Next() = 0;

        InvoiceTotalAmount :=
            InvoiceTaxableAmount + InvoiceCGSTAmount + InvoiceSGSTAmount + InvoiceIGSTAmount;

        Clear(AmountText);
        PostedVoucher.InitTextVariable();
        if PurchInvHeader."Currency Code" = '' then
            PostedVoucher.FormatNoText(AmountText, InvoiceTotalAmount, '')
        else
            PostedVoucher.FormatNoText(AmountText, InvoiceTotalAmount, PurchInvHeader."Currency Code");
        AmountInWords := AmountText[1] + AmountText[2];
    end;

    local procedure CalculateLineGST(InvoiceLine: Record "Purch. Inv. Line")
    begin
        Clear(LineCGSTAmount);
        Clear(LineCGSTPercent);
        Clear(LineSGSTAmount);
        Clear(LineSGSTPercent);
        Clear(LineIGSTAmount);
        Clear(LineIGSTPercent);

        DetailedGSTLedgerEntry.Reset();
        DetailedGSTLedgerEntry.SetRange("Document No.", InvoiceLine."Document No.");
        DetailedGSTLedgerEntry.SetRange("Document Line No.", InvoiceLine."Line No.");
        DetailedGSTLedgerEntry.SetRange(
            "Entry Type", DetailedGSTLedgerEntry."Entry Type"::"Initial Entry");

        if DetailedGSTLedgerEntry.FindSet() then
            repeat
                case DetailedGSTLedgerEntry."GST Component Code" of
                    CGSTLbl:
                        begin
                            LineCGSTAmount += GetGSTAmountInDocumentCurrency(DetailedGSTLedgerEntry);
                            LineCGSTPercent := DetailedGSTLedgerEntry."GST %";
                        end;
                    SGSTLbl:
                        begin
                            LineSGSTAmount += GetGSTAmountInDocumentCurrency(DetailedGSTLedgerEntry);
                            LineSGSTPercent := DetailedGSTLedgerEntry."GST %";
                        end;
                    IGSTLbl:
                        begin
                            LineIGSTAmount += GetGSTAmountInDocumentCurrency(DetailedGSTLedgerEntry);
                            LineIGSTPercent := DetailedGSTLedgerEntry."GST %";
                        end;
                end;
            until DetailedGSTLedgerEntry.Next() = 0;
    end;

    local procedure GetGSTAmountInDocumentCurrency(GSTEntry: Record "Detailed GST Ledger Entry"): Decimal
    var
        GSTSetup: Record "GST Setup";
        TaxComponent: Record "Tax Component";
        RoundingPrecision: Decimal;
    begin
        if PurchInvHeader."Currency Code" = '' then
            exit(Abs(GSTEntry."GST Amount"));

        RoundingPrecision := 1;
        if GSTSetup.Get() then begin
            TaxComponent.SetRange("Tax Type", GSTSetup."GST Tax Type");
            TaxComponent.SetRange(Name, GSTEntry."GST Component Code");
            if TaxComponent.FindFirst() then
                if TaxComponent."Rounding Precision" <> 0 then
                    RoundingPrecision := TaxComponent."Rounding Precision";
        end;

        exit(Round(Abs(GSTEntry."GST Amount") * PurchInvHeader."Currency Factor", RoundingPrecision));
    end;
}
