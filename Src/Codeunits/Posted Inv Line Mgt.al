codeunit 50122 "Posted Inv Line Mgt"
{
    Permissions =
        tabledata "Purch. Inv. Line" = rm,
        tabledata "Sales Invoice Line" = rm;

    procedure UpdateDescription(DocumentNo: Code[20]; LineNo: Integer; NewDescription: Text[100])
    var
        PurchInvLine: Record "Purch. Inv. Line";
    begin
        PurchInvLine.Get(DocumentNo, LineNo);
        PurchInvLine.Description := NewDescription;
        PurchInvLine.Modify(false);
    end;

    procedure UpdateSalesDescription(DocumentNo: Code[20]; LineNo: Integer; NewDescription: Text[100])
    var
        SalesInvLine: Record "Sales Invoice Line";
    begin
        SalesInvLine.Get(DocumentNo, LineNo);
        SalesInvLine.Description := NewDescription;
        SalesInvLine.Modify(false);
    end;
}