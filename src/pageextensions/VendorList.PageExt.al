namespace Pushkar.Pushkar;

using Microsoft.Purchases.Vendor;

pageextension 50149 VendorList extends "Vendor List"
{
    layout
    {
        addafter("Post Code")
        {

            field("E-Mail"; Rec."E-Mail")
            {
                ApplicationArea = All;
            }
        }
    }
}
