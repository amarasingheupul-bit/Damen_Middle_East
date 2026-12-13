pageextension 50139 "PostedPurchInvSubformExt" extends "Posted Purch. Invoice Subform"
{
    layout
    {
        // modify(Description)
        // {
        //     AssistEdit = true;

        //     trigger OnAssistEdit()
        //     var
        //         InputDlg: Page "Change Line Description";
        //         PostedInvLineMgt: Codeunit "Posted Inv Line Mgt";
        //     begin
        //         InputDlg.SetDescription(Rec.Description);
        //         if InputDlg.RunModal() <> Action::OK then
        //             exit;

        //         PostedInvLineMgt.UpdateDescription(Rec."Document No.", Rec."Line No.", InputDlg.GetDescription());
        //         CurrPage.Update(false);
        //     end;
        // }
        modify(Description)
        {
            AssistEdit = true;

            trigger OnAssistEdit()
            var
                InputDlg: Page "Change Line Description";
                DescChangeMgt: Codeunit "Desc Change Mgt";
            begin
                InputDlg.SetDescription(Rec.Description);
                if InputDlg.RunModal() <> Action::OK then
                    exit;
                DescChangeMgt.RequestChange(Enum::"Posted Line Desc. Doc. Type"::"Purchase Invoice",
                  Rec."Document No.", Rec."Line No.", InputDlg.GetDescription());
                Message('Description change request was sent for approval.');
            end;
        }
    }
    actions
    {
        addlast("&Line")
        {
            action(ViewDescChanges)
            {
                ApplicationArea = All;
                Caption = 'Description Changes';
                Image = Log;
                ToolTip = 'View the description change requests for this document.';

                trigger OnAction()
                var
                    Change: Record "Posted Line Desc. Change";
                begin
                    Change.SetRange("Document Type", Change."Document Type"::"Purchase Invoice");
                    Change.SetRange("Document No.", Rec."Document No.");
                    Page.Run(Page::"Posted Line Desc. Changes", Change);
                end;
            }
        }
    }
}