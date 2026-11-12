page 50112 "Change Line Description"
{
    PageType = StandardDialog;
    Caption = 'Change Description';
    Permissions =
        tabledata "Purch. Inv. Line" = RMID;

    layout
    {
        area(Content)
        {
            field(NewDescription; NewDescription)
            {
                ApplicationArea = All;
                Caption = 'Description';
            }
        }
    }

    var
        NewDescription: Text[100];

    procedure SetDescription(Desc: Text[100])
    begin
        NewDescription := Desc;
    end;

    procedure GetDescription(): Text[100]
    begin
        exit(NewDescription);
    end;
}