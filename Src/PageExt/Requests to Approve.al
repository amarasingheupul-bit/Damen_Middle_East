pageextension 50138 "Requests to Approve Ext" extends "Requests to Approve"
{
    layout
    {
        addafter(Details)
        {
            field(ExternalPONo; ExternalPONo)
            {
                ApplicationArea = All;
                Caption = 'External PO No.';
                ToolTip = 'Specifies the external PO number of the document that the approval request relates to.';
                Editable = false;
            }
        }
    }

    var
        ExternalPONo: Text[35];

    trigger OnAfterGetRecord()
    begin
        ExternalPONo := GetExternalPONo(Rec."Record ID to Approve");
    end;

    local procedure GetExternalPONo(RecID: RecordId): Text[35]
    var
        PurchHeader: Record "Purchase Header";
        SalesHeader: Record "Sales Header";
        RecRef: RecordRef;
    begin
        if not RecRef.Get(RecID) then
            exit('');

        case RecRef.Number of
            Database::"Purchase Header":
                begin
                    RecRef.SetTable(PurchHeader);
                    exit(PurchHeader."Vendor Order No.");
                end;
            Database::"Sales Header":
                begin
                    RecRef.SetTable(SalesHeader);
                    exit(SalesHeader."External Document No.");
                end;
        end;
        exit('');
    end;
}