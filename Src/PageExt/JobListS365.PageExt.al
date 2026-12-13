pageextension 50112 JobListS365 extends "Job List"
{
    layout
    {
        addlast(Control1)
        {
            field("PO Created"; Rec."PO Created")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the value of the PO Created field.';
            }
        }

    }

    actions
    {
        addlast(processing)
        {
            action(RunFixSalesManager)
            {
                Caption = 'Fix Sales Manager Names';
                ApplicationArea = All;
                Image = Action;

                trigger OnAction()
                begin
                    Codeunit.Run(Codeunit::"Fix Sales Manager Name");
                end;
            }
        }

    }
    trigger OnAfterGetRecord()
    begin
        Rec.SetRange("Use as TemplateS365", false);
    end;

}
