pageextension 50133 "GL Entries Attachment FactBox" extends "General Ledger Entries"
{
    layout
    {
        modify(Control1905767507)   // system Notes part - check your page's actual control name
        {
            Visible = false;
        }
        addafter("Global Dimension 2 Code")
        {
            field(Employee; Rec.Employee)
            {
                ApplicationArea = All;
            }
        }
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
                DescChangeMgt.RequestChange(Enum::"Posted Line Desc. Doc. Type"::"G/L Entry",
                  Rec."Document No.", Rec."Entry No.", InputDlg.GetDescription());
                Message('Description change request was sent for approval.');
            end;
        }
    }
    actions
    {
        addlast(navigation)
        {
            action(IncomingDocAction)
            {
                ApplicationArea = Basic, Suite;
                Caption = 'Incoming Document';
                Image = Document;
                ToolTip = 'View the incoming document attached to this entry.';

                trigger OnAction()
                var
                    IncomingDocument: Record "Incoming Document";
                begin
                    IncomingDocument.SetRange("Related Record ID", Rec.RecordId());
                    if IncomingDocument.FindFirst() then
                        Page.Run(Page::"Incoming Document", IncomingDocument)
                    else
                        Message('No incoming document is attached to this entry.');
                end;
            }
        }
        addlast(processing)
        {
            // action(ViewDescChanges)
            // {
            //     ApplicationArea = All;
            //     Caption = 'Description Changes';
            //     Image = Log;
            //     ToolTip = 'View the description change requests for this entry.';

            //     trigger OnAction()
            //     var
            //         Change: Record "Posted Line Desc. Change";
            //     begin
            //         Change.SetRange("Document Type", Change."Document Type"::"G/L Entry");
            //         Change.SetRange("Line No.", Rec."Entry No.");
            //         Page.Run(Page::"Posted Line Desc. Changes", Change);
            //     end;
            // }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.IncomingDocAttachFactBox.Page.SetCurrentRecordID(Rec.RecordId());
    end;
}