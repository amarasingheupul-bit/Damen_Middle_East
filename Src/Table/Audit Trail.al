table 50111 "Audit Trail"
{
    DataClassification = CustomerContent;
    Caption = 'Audit';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AutoIncrement = true;
        }

        field(2; "Document Type"; Enum "Purchase Document Type") { }
        field(3; "Document No."; Code[20]) { }
        field(4; "Invoice No"; Code[20]) { }

        field(5; "Vendor No."; Code[20]) { }
        field(6; "Vendor Name"; Text[100]) { }

        field(7; "Purchase Officer"; Code[20]) { } // Purchaser Code
        field(8; "Sender ID"; Code[50]) { }        // User who sent approval
        field(9; "Sent To User"; Code[50]) { }      // Approver

        field(10; "Approver Level 1"; Code[50]) { }
        field(11; "Approver Level 2"; Code[50]) { }
        field(12; "Sales Secretary"; Text[100]) { }
        field(13; "Area Director"; Text[100]) { }

        field(14; "Amount"; Decimal) { }
        field(15; "Currency Code"; Code[10]) { }

        field(16; "Sent DateTime"; DateTime) { }
        field(17; "Email Approval Status"; Enum "4HC PAutoApprovalStatus") { }
        field(18; "Status Updated At"; DateTime) { }
        field(19; "Invoice Status"; Enum "Purchase Document Status") { }
        field(20; "Approver 1 Sent DateTime"; DateTime) { Caption = 'Approver 1 Sent DateTime'; }
        field(21; "Approver 2 Sent DateTime"; DateTime) { Caption = 'Approver 2 Sent DateTime'; }
        field(22; "Approver1 to Approver2 Duration"; Duration) { Caption = 'Approver 1 to 2 Duration'; }

        // ---- NEW: Sales Order details ----
        field(23; "SO Customer Code"; Code[20]) { Caption = 'So Customer Code'; }
        field(24; "SO Customer Name"; Text[100]) { Caption = 'Customer Name'; }
        field(25; "Sales Order No."; Code[20]) { Caption = 'Sale Order'; }
        field(26; "Incoming PO"; Code[35]) { Caption = 'Incoming PO'; }
        field(27; "SO External Document No."; Code[35]) { Caption = 'External Doc'; }
        field(28; "SO Order Date"; Date) { Caption = 'Order Date'; }
        field(29; "SO Value"; Decimal) { Caption = 'Value (Total)'; }
        field(30; "Sale Type"; Text[50]) { Caption = 'Sale Type'; }
        field(31; "SO Salesperson"; Code[20]) { Caption = 'Salesperson'; }
        field(32; "Job No."; Code[20]) { Caption = 'Job No'; }
        field(33; "Linked PO No."; Code[35]) { Caption = 'PO No'; }
        field(34; "Linked PO Value"; Decimal) { Caption = 'PO Value'; }

        // ---- NEW: Posted documents ----
        field(35; "Posted Sales Inv. No."; Code[20]) { Caption = 'Pos Sale Inv No'; }
        field(36; "Posted Sales Inv. Status"; Text[20]) { Caption = 'Status'; }
        field(37; "Posted Purch. Inv. No."; Code[20]) { Caption = 'Pos Pur Inv No'; }
        field(38; "Posted Purch. Inv. Status"; Text[20]) { Caption = 'Pos Pur Inv Status'; }

        // ---- NEW: where the row came from ----
        field(39; "Record Source"; Option)
        {
            Caption = 'Source';
            OptionMembers = Purchase,"Sales Order","Posted Sales Invoice";
            OptionCaption = 'Purchase,Sales Order,Posted Sales Invoice';
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Document; "Document No.") { }
        key(SalesOrder; "Sales Order No.") { }
    }
}
