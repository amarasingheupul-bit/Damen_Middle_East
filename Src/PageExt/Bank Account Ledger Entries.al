pageextension 50143 "BankLedgEntriesDescExt" extends "Bank Account Ledger Entries"
{
    layout
    {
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
                DescChangeMgt.RequestChange(Enum::"Posted Line Desc. Doc. Type"::"Bank Account Ledger Entry",
                  Rec."Document No.", Rec."Entry No.", InputDlg.GetDescription());
                Message('Description change request was sent for approval.');
            end;
        }
    }
    actions
    {
        addlast(processing)
        {
            action(ViewDescChanges)
            {
                ApplicationArea = All;
                Caption = 'Description Changes';
                Image = Log;
                ToolTip = 'View the description change requests for this entry.';

                trigger OnAction()
                var
                    Change: Record "Posted Line Desc. Change";
                begin
                    Change.SetRange("Document Type", Change."Document Type"::"Bank Account Ledger Entry");
                    Change.SetRange("Line No.", Rec."Entry No.");
                    Page.Run(Page::"Posted Line Desc. Changes", Change);
                end;
            }
        }
    }
}