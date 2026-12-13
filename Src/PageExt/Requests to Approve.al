pageextension 50138 "Requests to Approve Ext" extends "Requests to Approve"
{
    layout
    {
        addafter(Details)
        {
            field(IncomingPONo; IncomingPONo)
            {
                ApplicationArea = All;
                Caption = 'Incoming PO';
                ToolTip = 'Specifies the incoming PO number of the document that the approval request relates to.';
                Editable = false;
            }
        }
    }

    var
        IncomingPONo: Text[30];

    trigger OnAfterGetRecord()
    begin
        IncomingPONo := GetIncomingPONo(Rec."Record ID to Approve");
    end;

    local procedure GetIncomingPONo(RecID: RecordId): Text[30]
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        i: Integer;
    begin
        if not RecRef.Get(RecID) then
            exit('');

        for i := 1 to RecRef.FieldCount() do begin
            FldRef := RecRef.FieldIndex(i);
            if FldRef.Name() = 'Incoming PO' then
                exit(CopyStr(Format(FldRef.Value()), 1, 30));
        end;
        exit('');
    end;
}