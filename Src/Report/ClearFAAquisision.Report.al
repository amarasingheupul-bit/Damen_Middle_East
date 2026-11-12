report 50109 "FA Acquired Processing"
{
    Caption = 'FA Acquired Processing';
    UsageCategory = ReportsAndAnalysis;
    ApplicationArea = All;
    ProcessingOnly = true;

    dataset
    {
        dataitem("Fixed Asset"; "Fixed Asset")
        {
            RequestFilterFields = "No.";

            trigger OnPreDataItem()
            begin
                // Fixed Asset No. must be entered
                if GetFilter("No.") = '' then
                    Error('Please enter a Fixed Asset No.');

                // Only process when Acquired = true
                SetRange(Acquired, true);
            end;

            trigger OnAfterGetRecord()
            begin
                // Your processing logic here
                ProcessedCount += 1;
                // Example: Modify, create entries, call codeunit, etc.
            end;
        }
    }

    trigger OnPostReport()
    begin
        if ProcessedCount = 0 then
            Message('No acquired Fixed Asset found for the selected No.')
        else
            Message('%1 Fixed Asset(s) processed.', ProcessedCount);
    end;

    var
        ProcessedCount: Integer;
}