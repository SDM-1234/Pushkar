namespace Pushkar.Pushkar;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;
using Microsoft.Manufacturing.Family;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Warehouse.Request;

pageextension 50109 SourceDocuments extends "Source Documents"
{

    Layout
    {
        addafter("Destination No.")
        {
            field("Destination Name"; Rec."Destination Name")
            {
                ApplicationArea = All;
                ToolTip = 'Name of the destination. The name is assigned to the destination in the "Destination" field on the "Source Document" page.';
                Editable = false;
                Caption = 'Destination Name';
                ShowCaption = true;
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Vendor: Record Vendor;
        Customer: Record Customer;
        Item: Record Item;
        Location: Record Location;
        Family: Record Family;
        SalesOrder: Record "Sales Header";
    begin
        if Rec."Destination Name" = '' then Begin
            case Rec."Destination Type" of
                Rec."Destination Type"::Customer:
                    if Customer.Get(Rec."Destination No.") then
                        Rec."Destination Name" := Customer.Name
                    else
                        Rec."Destination Name" := '';
                Rec."Destination Type"::Vendor:
                    if Vendor.Get(Rec."Destination No.") then
                        Rec."Destination Name" := Vendor.Name
                    else
                        Rec."Destination Name" := '';
                Rec."Destination Type"::Location:
                    if Location.Get(Rec."Destination No.") then
                        Rec."Destination Name" := Location.Name
                    else
                        Rec."Destination Name" := '';
                Rec."Destination Type"::Item:
                    if Item.Get(Rec."Destination No.") then
                        Rec."Destination Name" := Item.Description
                    else
                        Rec."Destination Name" := '';
                Rec."Destination Type"::Family:
                    if Family.Get(Rec."Destination No.") then
                        Rec."Destination Name" := Family.Description
                    else
                        Rec."Destination Name" := '';
                Rec."Destination Type"::"Sales Order":
                    if SalesOrder.Get(SalesOrder."Document Type"::Order, Rec."Destination No.") then
                        Rec."Destination Name" := SalesOrder."Sell-to Customer Name"
                    else
                        Rec."Destination Name" := '';
                else
                    Rec."Destination Name" := '';
            end;
            Rec.Modify();
        end;
    end;
}
