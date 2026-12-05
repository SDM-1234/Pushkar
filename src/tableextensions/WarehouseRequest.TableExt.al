namespace Pushkar.Pushkar;

using Microsoft.Warehouse.Request;

tableextension 50126 WarehouseRequest extends "Warehouse Request"
{
    fields
    {
        field(50100; "Destination Name"; Text[100])
        {
            Caption = 'Destination Name';
            DataClassification = CustomerContent;
        }
    }
}
