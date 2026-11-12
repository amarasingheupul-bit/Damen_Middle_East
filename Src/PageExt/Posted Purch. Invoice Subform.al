pageextension 50139 "PostedPurchInvSubformExt" extends "Posted Purch. Invoice Subform"
{
    layout
    {
        modify(Description)
        {
            AssistEdit = true;

            trigger OnAssistEdit()
            var
                InputDlg: Page "Change Line Description";
                PostedInvLineMgt: Codeunit "Posted Inv Line Mgt";
            begin
                InputDlg.SetDescription(Rec.Description);
                if InputDlg.RunModal() <> Action::OK then
                    exit;

                PostedInvLineMgt.UpdateDescription(Rec."Document No.", Rec."Line No.", InputDlg.GetDescription());
                CurrPage.Update(false);
            end;
        }
    }
}