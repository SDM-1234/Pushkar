report 50111 "Sales Order Planning"
{
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Integer; Integer)
        {
            DataItemTableView = sorting(Number);
            trigger OnPreDataItem()
            begin
                ItemBySalesOutsQty.SetFilter(Shipment_Date, '<=%1', AsofDate);
                if this.ItemNoFilter <> '' then
                    ItemBySalesOutsQty.SetFilter(Item_No, '%1', ItemNoFilter);
                if this.LocationFilter <> '' then
                    ItemBySalesOutsQty.SetFilter(Location_Code, '%1', LocationFilter);
                ItemBySalesOutsQty.Open();
            end;

            trigger OnAfterGetRecord()
            var
                Item: Record Item;
            begin
                if not ItemBySalesOutsQty.Read() then
                    CurrReport.Break();
                item.get(ItemBySalesOutsQty.Item_No);

                case Item."Replenishment System" of
                    Item."Replenishment System"::Assembly:
                        FillProcessingTable(ItemBySalesOutsQty.Item_No, ItemBySalesOutsQty.Location_Code, ItemBySalesOutsQty.Unit_of_Measure_Code, ItemBySalesOutsQty.Outstanding_Quantity, 0);
                end;
            end;

            trigger OnPostDataItem()
            begin
                ProcessProcessing(0);
                RecreateSalesOrderPlanningLines();
            end;
        }
    }

    requestpage
    {
        AboutTitle = 'Teaching tip title';
        AboutText = 'Teaching tip content';
        layout
        {
            area(Content)
            {
                group(General)
                {
                    field(AsofDate_; AsofDate)
                    {
                        Caption = 'As of Date';
                        ToolTip = 'Select the date for which you want to view the sales order planning.';
                        ApplicationArea = All;
                    }
                    field(ItemNoFilter_; ItemNoFilter)
                    {
                        Caption = 'Item No. Filter';
                        ToolTip = 'Select the item for which you want to view the sales order planning.';
                        ApplicationArea = All;
                        TableRelation = Item;
                    }
                    field(LocationFilter_; LocationFilter)
                    {
                        Caption = 'Location Filter';
                        ToolTip = 'Select the location for which you want to view the sales order planning.';
                        ApplicationArea = All;
                        TableRelation = Location;
                    }
                }
            }
        }
    }

    var
        tempProcessingLog: Record "SO Planning Processing";
        ItemBySalesOutsQty: Query "Item By Sales Outs Qty";
        AsofDate: Date;
        ItemNoFilter, LocationFilter : Code[20];

    local procedure ExplodeAssBom(ItemNo: Code[20]; locationCode: Code[10]; Qty: Decimal; Level: Integer)
    var
        BomComponent: Record "BOM Component";
        DemandQty: Decimal;
    begin
        BomComponent.SetAutoCalcFields("Assembly BOM");
        BomComponent.SetRange("Parent Item No.", ItemNo);
        BomComponent.SetRange(Type, BomComponent.Type::Item);
        if BomComponent.FindSet(false) then
            repeat
                DemandQty := 0;
                FillProcessingTable(BomComponent."No.", locationCode, BomComponent."Unit of Measure Code", Qty * BomComponent."Quantity per", Level);
                if BomComponent."Assembly BOM" then
                    ExplodeAssBom(BomComponent."No.", locationCode, DemandQty, Level + 1);
            until BomComponent.Next() = 0;
    end;

    local procedure FillProcessingTable(ItemNo: Code[20]; locationCode: Code[10]; uom: Code[10]; Qty: Decimal; Level: Integer)
    var
    begin
        tempProcessingLog.Reset();
        if tempProcessingLog.Get(ItemNo, locationCode, uom, Level) then Begin
            tempProcessingLog."Demand Quantity" += Qty;
            tempProcessingLog.Modify();
        End else begin
            tempProcessingLog.Init();
            tempProcessingLog."Item No" := ItemNo;
            tempProcessingLog."Location Code" := locationCode;
            tempProcessingLog."Unit of Measure Code" := uom;
            tempProcessingLog."Demand Quantity" := Qty;
            tempProcessingLog."Replenishment System" := tempProcessingLog."Replenishment System"::Assembly;
            tempProcessingLog."Assembly Order Level" := Level;
            tempProcessingLog.Insert();
        end;
    end;

    local Procedure ProcessProcessing(Level: Integer)
    Var
        Item: Record Item;
        PlanningtempProcessingLog: Record "Planning Processing Log";
        DemandQty, Qty : Decimal;
    begin
        tempProcessingLog.Reset();
        tempProcessingLog.SetRange("Assembly Order Level", Level);
        if tempProcessingLog.findset() then Begin
            repeat
                Item.SetAutoCalcFields("Assembly BOM", Inventory, "Reserved Qty. on Inventory", "Qty. on Assembly Order", "Qty. on Purch. Order"
                                        , "Res. Qty. on Assembly Order", "Reserved Qty. on Purch. Orders", "Qty. on Asm. Component", "Res. Qty. on  Asm. Comp."
                                        , "Qty. on Sales Order");
                Item.SetRange("No.", tempProcessingLog."Item No");
                if tempProcessingLog."Location Code" <> '' then
                    Item.SetRange("Location Filter", tempProcessingLog."Location Code");
                Item.FindFirst();

                if item."Assembly BOM" then begin
                    if Level > 0 then
                        Qty := Item."Qty. on Asm. Component" - item."Qty. on Assembly Order"
                    else
                        Qty := tempProcessingLog."Demand Quantity" - item."Qty. on Assembly Order";
                    DemandQty := Qty - Item.Inventory + item."Reserved Qty. on Inventory" + item."Safety Stock Quantity";
                    clear(PlanningtempProcessingLog);
                    PlanningtempProcessingLog.InitializePlanningProcessingLog(tempProcessingLog."Location Code", tempProcessingLog."Item No", item.Description, Qty, Level, 0D, WorkDate(), Item.Inventory, item."Qty. on Assembly Order",
                                item."Qty. on Purch. Order", '', WorkDate(), '', WorkDate(), DemandQty, '', Item.Inventory, 0, item."Safety Stock Quantity");
                    CreateAssOrder(tempProcessingLog."Item No", tempProcessingLog."Location Code", tempProcessingLog."Unit of Measure Code", DemandQty, PlanningtempProcessingLog."Entry No.", Level);
                end;
            until tempProcessingLog.Next() = 0;
            ProcessProcessing(Level + 1);
        End;
    end;

    local procedure CreateAssOrder(ItemNo: Code[20]; locationCode: Code[10]; uom: Code[10]; Qty: Decimal; LogEntryNo: Integer; Level: Integer)
    var
        AssHeader: Record "Assembly Header";
        PlanningtempProcessingLog: Record "Planning Processing Log";
        AssemblyLineMgt: Codeunit "Assembly Line Management";
    begin
        if not (qty > 0) then
            exit;
        AssHeader.Init();
        AssHeader.Validate("Document Type", AssHeader."Document Type"::Order);
        AssHeader.Insert(true);
        AssHeader.Validate("Item No.", ItemNo);
        AssHeader.Validate("Location Code", locationCode);
        AssHeader.Validate("Unit of Measure Code", uom);
        AssHeader.Validate("Quantity (Base)", Qty);
        AssHeader."Sales Order Planning" := true;
        AssHeader.Modify(true);
        AssemblyLineMgt.UpdateAssemblyLines(AssHeader, AssHeader, 0, true, 0, 0);
        PlanningtempProcessingLog.Get(LogEntryNo);
        PlanningtempProcessingLog."New Assembly Order No. Created" := AssHeader."No.";
        PlanningtempProcessingLog.Modify();
        ProcessAssLines(AssHeader."No.", Level + 1);
    end;

    procedure processAssLines(AssOrderNo: Code[20]; Level: Integer)
    var
        AsmLine: Record "Assembly Line";
        Item: Record Item;
    begin
        AsmLine.SetRange("Document No.", AssOrderNo);
        AsmLine.SetRange(Type, AsmLine.Type::Item);
        if AsmLine.FindSet() then
            repeat
                Item.Get(AsmLine."No.");
                if Item."Replenishment System" = Item."Replenishment System"::Assembly then
                    fillProcessingTable(AsmLine."No.", AsmLine."Location Code", AsmLine."Unit of Measure Code", AsmLine."Remaining Quantity (Base)", Level);
            until AsmLine.Next() = 0;
    end;

    local procedure RecreateSalesOrderPlanningLines()
    var
        RequisitionLine: Record "Requisition Line";
        TempRequisitionLine: Record "Requisition Line" temporary;
        SalesLine: Record "Sales Line";
        AssemblyLine: Record "Assembly Line";
        SalesSetup: Record "Sales & Receivables Setup";
        ReqLine: Record "Requisition Line";
        RemainingSupply: Dictionary of [Text, Decimal];
        AvailableQty: Decimal;
        QtyToPurchase: Decimal;
        SupplyKey: Text;
        LineNo: Integer;
        DemandLineNo: Integer;
    begin
        SalesSetup.Get();
        ReqLine.SetRange("Worksheet Template Name", SalesSetup."Req. Worksheet Template Name");
        ReqLine.SetRange("Journal Batch Name", SalesSetup."Req. Journal Batch Name");
        ReqLine.SetRange("Sales Order Planning", true);
        ReqLine.DeleteAll(true);

        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Order);
        SalesLine.SetRange(Type, SalesLine.Type::Item);
        SalesLine.SetFilter("Outstanding Qty. (Base)", '>0');
        SalesLine.SetFilter("Shipment Date", '<=%1', asofdate);
        if SalesLine.FindSet() then
            repeat
                AllocateDemand(
                    SalesLine."No.", SalesLine."Location Code", SalesLine."Variant Code",
                    SalesLine."Unit of Measure Code", SalesLine."Outstanding Qty. (Base)",
                    SalesLine."Shipment Date", SalesLine."Dimension Set ID",
                    '', 0,
                    TempRequisitionLine, DemandLineNo);
            until SalesLine.Next() = 0;

        AssemblyLine.SetRange("Document Type", AssemblyLine."Document Type"::Order);
        AssemblyLine.SetRange(Type, AssemblyLine.Type::Item);
        AssemblyLine.SetFilter("Remaining Quantity (Base)", '>0');
        if AssemblyLine.FindSet() then
            repeat
                AllocateDemand(
                    AssemblyLine."No.", AssemblyLine."Location Code", AssemblyLine."Variant Code",
                    AssemblyLine."Unit of Measure Code", AssemblyLine."Remaining Quantity (Base)",
                    AssemblyLine."Due Date", AssemblyLine."Dimension Set ID",
                    AssemblyLine."Document No.", AssemblyLine."Line No.",
                    TempRequisitionLine, DemandLineNo);
            until AssemblyLine.Next() = 0;

        RequisitionLine.SetRange("Sales Order Planning", true);
        RequisitionLine.SetRange("Worksheet Template Name", SalesSetup."Req. Worksheet Template Name");
        RequisitionLine.SetRange("Journal Batch Name", SalesSetup."Req. Journal Batch Name");
        RequisitionLine.DeleteAll(true);

        TempRequisitionLine.Reset();
        if TempRequisitionLine.FindSet() then
            repeat
                SupplyKey := StrSubstNo(
                    '%1|%2|%3', TempRequisitionLine."No.",
                    TempRequisitionLine."Location Code", TempRequisitionLine."Variant Code");
                if not RemainingSupply.Get(SupplyKey, AvailableQty) then begin
                    AvailableQty := GetAvailableSupply(
                        TempRequisitionLine."No.", TempRequisitionLine."Location Code",
                        TempRequisitionLine."Variant Code");
                    RemainingSupply.Add(SupplyKey, AvailableQty);
                end;

                QtyToPurchase := TempRequisitionLine."Quantity (Base)" - AvailableQty;
                if QtyToPurchase > 0 then begin
                    CreatePlanningRequisitionLine(
                        SalesSetup."Req. Worksheet Template Name", SalesSetup."Req. Journal Batch Name",
                        TempRequisitionLine."No.", TempRequisitionLine."Location Code",
                        TempRequisitionLine."Variant Code", TempRequisitionLine."Unit of Measure Code",
                        QtyToPurchase, TempRequisitionLine."Due Date", TempRequisitionLine."Dimension Set ID",
                        TempRequisitionLine."Ref. Order No.", TempRequisitionLine."Ref. Line No.", LineNo);
                    AvailableQty := 0;
                end else
                    AvailableQty -= TempRequisitionLine."Quantity (Base)";

                RemainingSupply.Set(SupplyKey, AvailableQty);
            until TempRequisitionLine.Next() = 0;
    end;

    local procedure AllocateDemand(
        ItemNo: Code[20];
        LocationCode: Code[10];
        VariantCode: Code[10];
        UnitOfMeasureCode: Code[10];
        DemandQty: Decimal;
        DueDate: Date;
        DimensionSetID: Integer;
        AssemblyOrderNo: Code[20];
        AssemblyLineNo: Integer;
        var TempRequisitionLine: Record "Requisition Line" temporary;
        var DemandLineNo: Integer)
    var
        Item: Record Item;
    begin
        if (ItemNo = '') or (DemandQty <= 0) then
            exit;

        if not Item.Get(ItemNo) then
            Error('Item %1 referenced by demand was not found.', ItemNo);
        if Item."Replenishment System" <> Item."Replenishment System"::Purchase then
            exit;

        TempRequisitionLine.Reset();
        TempRequisitionLine.SetRange(Type, TempRequisitionLine.Type::Item);
        TempRequisitionLine.SetRange("No.", ItemNo);
        TempRequisitionLine.SetRange("Location Code", LocationCode);
        TempRequisitionLine.SetRange("Variant Code", VariantCode);
        TempRequisitionLine.SetRange("Unit of Measure Code", UnitOfMeasureCode);
        if TempRequisitionLine.FindFirst() then begin
            TempRequisitionLine."Quantity (Base)" += DemandQty;
            TempRequisitionLine.Modify();
            exit;
        end;

        DemandLineNo += 10000;
        TempRequisitionLine.Init();
        TempRequisitionLine."Line No." := DemandLineNo;
        TempRequisitionLine.Validate(Type, TempRequisitionLine.Type::Item);
        TempRequisitionLine.Validate("No.", ItemNo);
        TempRequisitionLine.Validate("Location Code", LocationCode);
        TempRequisitionLine.Validate("Variant Code", VariantCode);
        TempRequisitionLine.Validate("Unit of Measure Code", UnitOfMeasureCode);
        TempRequisitionLine."Quantity (Base)" := DemandQty;
        TempRequisitionLine."Due Date" := DueDate;
        TempRequisitionLine."Dimension Set ID" := DimensionSetID;
        if AssemblyOrderNo <> '' then begin
            TempRequisitionLine."Ref. Order Type" := TempRequisitionLine."Ref. Order Type"::Assembly;
            TempRequisitionLine."Ref. Order No." := AssemblyOrderNo;
            TempRequisitionLine."Ref. Line No." := AssemblyLineNo;
        end;
        TempRequisitionLine.Insert();
    end;

    local procedure GetAvailableSupply(ItemNo: Code[20]; LocationCode: Code[10]; VariantCode: Code[10]): Decimal
    var
        Item: Record Item;
    begin
        if not Item.Get(ItemNo) then
            Error('Item %1 referenced by demand was not found.', ItemNo);

        Item.SetRange("No.", ItemNo);
        Item.SetRange("Location Filter", LocationCode);
        Item.SetRange("Variant Filter", VariantCode);
        Item.CalcFields(Inventory, "Qty. on Purch. Order");

        exit(Item.Inventory + Item."Qty. on Purch. Order" - Item."Safety Stock Quantity");
    end;

    local procedure CreatePlanningRequisitionLine(
        WorksheetTemplateName: Code[10];
        JournalBatchName: Code[10];
        ItemNo: Code[20];
        LocationCode: Code[10];
        VariantCode: Code[10];
        UnitOfMeasureCode: Code[10];
        QuantityBase: Decimal;
        DueDate: Date;
        DimensionSetID: Integer;
        RefOrderNo: Code[20];
        RefLineNo: Integer;
        var LineNo: Integer)
    var
        RequisitionLine: Record "Requisition Line";
    begin
        LineNo += 10000;
        RequisitionLine.Init();
        RequisitionLine."Worksheet Template Name" := WorksheetTemplateName;
        RequisitionLine."Journal Batch Name" := JournalBatchName;
        RequisitionLine."Line No." := LineNo;
        RequisitionLine.Validate(Type, RequisitionLine.Type::Item);
        RequisitionLine.Validate("No.", ItemNo);
        RequisitionLine.Validate("Location Code", LocationCode);
        RequisitionLine.Validate("Variant Code", VariantCode);
        RequisitionLine.Validate("Unit of Measure Code", UnitOfMeasureCode);
        RequisitionLine.Validate("Quantity (Base)", QuantityBase);
        if DueDate <> 0D then
            RequisitionLine.Validate("Due Date", DueDate);
        RequisitionLine.Validate("Dimension Set ID", DimensionSetID);

        if RefOrderNo <> '' then begin
            RequisitionLine.Validate("Ref. Order Type", RequisitionLine."Ref. Order Type"::Assembly);
            RequisitionLine.Validate("Ref. Order No.", RefOrderNo);
            RequisitionLine.Validate("Ref. Line No.", RefLineNo);
        end;

        RequisitionLine."Sales Order Planning" := true;
        RequisitionLine.Insert(true);
    end;
}