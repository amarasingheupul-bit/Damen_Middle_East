table 50112 "Posted Line Desc. Change"
{
    Caption = 'Posted Line Desc. Change';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; Caption = 'Entry No.'; }
        field(2; "Document Type"; Enum "Posted Line Desc. Doc. Type") { Caption = 'Document Type'; }
        field(3; "Document No."; Code[20]) { Caption = 'Document No.'; }
        field(4; "Line No."; Integer) { Caption = 'Line No.'; }
        field(5; "Old Description"; Text[100]) { Caption = 'Old Description'; }
        field(6; "New Description"; Text[100]) { Caption = 'New Description'; }
        field(7; Status; Enum "Posted Line Desc. Status") { Caption = 'Status'; }
        field(8; "Requested By"; Code[50]) { Caption = 'Requested By'; }
        field(9; "Requested At"; DateTime) { Caption = 'Requested At'; }
        field(10; "Applied By"; Code[50]) { Caption = 'Applied (Approved) At'; }
        field(11; "Applied At"; DateTime) { Caption = 'Applied At'; }
        field(12; "G/L Entries Updated"; Integer) { Caption = 'G/L Entries Updated'; }
        field(13; "Vendor Ledger Entries Updated"; Integer) { Caption = 'Vendor Ledger Entries Updated'; }
        field(14; "Cust. Ledger Entries Updated"; Integer) { Caption = 'Cust. Ledger Entries Updated'; }
        field(15; "Bank Ledger Entries Updated"; Integer) { Caption = 'Bank Ledger Entries Updated'; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Line; "Document Type", "Document No.", "Line No.") { }
    }
}