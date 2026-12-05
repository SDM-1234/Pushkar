namespace Pushkar.Pushkar;

using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Receivables;
using System.Utilities;

report 50118 "Update Cust. No. by Doc. No."
{
    ApplicationArea = All;
    Caption = 'Update Customer No. by Document No.';
    UsageCategory = Administration;
    ProcessingOnly = true;
    Permissions =
        TableData "Cust. Ledger Entry" = RM,
        TableData "Detailed Cust. Ledg. Entry" = RM,
        TableData "G/L Entry" = RM;

    dataset
    {
        dataitem(Integer; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                UpdateCustomerNumbers();
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Options)
                {
                    Caption = 'Update Customer Number';

                    field(DocumentNoFilter; DocumentNoFilter)
                    {
                        ApplicationArea = All;
                        Caption = 'Document No. Filter';
                        ToolTip = 'Specify one or more document numbers using standard filter syntax.';
                    }

                    field(NewCustomerNo; NewCustomerNo)
                    {
                        ApplicationArea = All;
                        Caption = 'New Customer No.';
                        TableRelation = Customer."No.";
                        ToolTip = 'Specify the customer number to assign to matching customer and G/L entries.';
                    }
                }
            }
        }
    }

    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        DetailedCustLedgerEntry: Record "Detailed Cust. Ledg. Entry";
        GLEntry: Record "G/L Entry";
        Customer: Record Customer;
        DocumentNoFilter: Text[250];
        NewCustomerNo: Code[20];
        CustLedgerEntryCount: Integer;
        DetailedCustLedgerEntryCount: Integer;
        GLEntryCount: Integer;
        ConfirmUpdateQst: Label 'This will update %1 customer ledger entries, %2 detailed customer ledger entries, and %3 customer-source G/L entries to customer %4. Continue?';
        NoEntriesFoundMsg: Label 'No entries matching the document number filter were found.';
        UpdateCompleteMsg: Label 'Updated %1 customer ledger entries, %2 detailed customer ledger entries, and %3 customer-source G/L entries.';
        DocumentNoRequiredErr: Label 'Enter a document number filter before running this report.';
        CustomerNoRequiredErr: Label 'Enter the new customer number before running this report.';

    local procedure UpdateCustomerNumbers()
    begin
        if DelChr(DocumentNoFilter, '=', ' ') = '' then
            Error(DocumentNoRequiredErr);

        if NewCustomerNo = '' then
            Error(CustomerNoRequiredErr);

        Customer.Get(NewCustomerNo);
        CountEntriesToUpdate();

        if (CustLedgerEntryCount = 0) and
           (DetailedCustLedgerEntryCount = 0) and
           (GLEntryCount = 0)
        then begin
            Message(NoEntriesFoundMsg);
            exit;
        end;

        if not Confirm(
            StrSubstNo(
                ConfirmUpdateQst,
                CustLedgerEntryCount,
                DetailedCustLedgerEntryCount,
                GLEntryCount,
                NewCustomerNo),
            false)
        then
            exit;

        UpdateCustLedgerEntries();
        UpdateDetailedCustLedgerEntries();
        UpdateGLEntries();

        Message(
            UpdateCompleteMsg,
            CustLedgerEntryCount,
            DetailedCustLedgerEntryCount,
            GLEntryCount);
    end;

    local procedure CountEntriesToUpdate()
    begin
        CustLedgerEntry.Reset();
        CustLedgerEntry.SetFilter("Document No.", DocumentNoFilter);
        CustLedgerEntry.SetFilter("Customer No.", '<>%1', NewCustomerNo);
        CustLedgerEntryCount := CustLedgerEntry.Count();

        DetailedCustLedgerEntry.Reset();
        DetailedCustLedgerEntry.SetFilter("Document No.", DocumentNoFilter);
        DetailedCustLedgerEntry.SetFilter("Customer No.", '<>%1', NewCustomerNo);
        DetailedCustLedgerEntryCount := DetailedCustLedgerEntry.Count();

        GLEntry.Reset();
        GLEntry.SetFilter("Document No.", DocumentNoFilter);
        GLEntry.SetRange("Source Type", GLEntry."Source Type"::Customer);
        GLEntry.SetFilter("Source No.", '<>%1', NewCustomerNo);
        GLEntryCount := GLEntry.Count();
    end;

    local procedure UpdateCustLedgerEntries()
    begin
        CustLedgerEntry.Reset();
        CustLedgerEntry.SetFilter("Document No.", DocumentNoFilter);
        CustLedgerEntry.SetFilter("Customer No.", '<>%1', NewCustomerNo);
        if CustLedgerEntry.FindSet(true) then
            repeat
                CustLedgerEntry."Customer No." := NewCustomerNo;
                CustLedgerEntry.Modify(false);
            until CustLedgerEntry.Next() = 0;
    end;

    local procedure UpdateDetailedCustLedgerEntries()
    begin
        DetailedCustLedgerEntry.Reset();
        DetailedCustLedgerEntry.SetFilter("Document No.", DocumentNoFilter);
        DetailedCustLedgerEntry.SetFilter("Customer No.", '<>%1', NewCustomerNo);
        if DetailedCustLedgerEntry.FindSet(true) then
            repeat
                DetailedCustLedgerEntry."Customer No." := NewCustomerNo;
                DetailedCustLedgerEntry.Modify(false);
            until DetailedCustLedgerEntry.Next() = 0;
    end;

    local procedure UpdateGLEntries()
    begin
        GLEntry.Reset();
        GLEntry.SetFilter("Document No.", DocumentNoFilter);
        GLEntry.SetRange("Source Type", GLEntry."Source Type"::Customer);
        GLEntry.SetFilter("Source No.", '<>%1', NewCustomerNo);
        if GLEntry.FindSet(true) then
            repeat
                GLEntry."Source No." := NewCustomerNo;
                GLEntry.Modify(false);
            until GLEntry.Next() = 0;
    end;
}
