codeunit 50121 "Fix Sales Manager Name"
{
    trigger OnRun()
    begin
        CopyJobNames();
        FixPurchaseHeaders();
        Message('Done.\Projects updated: %1\Purchase Headers updated: %2', JobCount, PurchCount);
    end;

    var
        JobCount: Integer;
        PurchCount: Integer;

    local procedure CopyJobNames()
    var
        Job: Record Job;
    begin
        if Job.FindSet() then
            repeat
                // Old Code field "Sales Manager" -> new Text field, proper case
                if Job."Sales Manager" <> '' then begin
                    Job."Sales Manager" :=
                        CopyStr(ToProperCase(Job."Sales Manager"), 1, MaxStrLen(Job."Sales Manager"));
                    Job.Modify(true); // false = do not run triggers
                    JobCount += 1;
                end;
            until Job.Next() = 0;
    end;

    local procedure FixPurchaseHeaders()
    var
        PurchHeader: Record "Purchase Header";
    begin
        // Purchase Header field 50138 is Text[30]; fix it if fully in capitals
        if PurchHeader.FindSet() then
            repeat
                if NeedsFix(PurchHeader."Sales Manager") then begin
                    PurchHeader."Sales Manager" :=
                        CopyStr(ToProperCase(PurchHeader."Sales Manager"), 1, MaxStrLen(PurchHeader."Sales Manager"));
                    PurchHeader.Modify(true);
                    PurchCount += 1;
                end;
            until PurchHeader.Next() = 0;
    end;

    local procedure NeedsFix(Value: Text): Boolean
    begin
        exit((Value <> '') and (Value = UpperCase(Value)) and (Value <> LowerCase(Value)));
    end;

    local procedure ToProperCase(Input: Text): Text
    var
        Words: List of [Text];
        Word: Text;
        Result: TextBuilder;
    begin
        Words := LowerCase(Input).Split(' ');
        foreach Word in Words do
            if Word <> '' then begin
                if Result.Length() > 0 then
                    Result.Append(' ');
                if IsParticle(Word) and (Result.Length() > 0) then
                    Result.Append(Word)
                else
                    Result.Append(CapitalizeParts(Word));
            end;
        exit(Result.ToText());
    end;

    local procedure CapitalizeParts(Word: Text): Text
    var
        Parts: List of [Text];
        Part: Text;
        Result: TextBuilder;
    begin
        // Handles hyphenated names: jan-jaap -> Jan-Jaap
        Parts := Word.Split('-');
        foreach Part in Parts do begin
            if Result.Length() > 0 then
                Result.Append('-');
            if Part <> '' then
                Result.Append(UpperCase(CopyStr(Part, 1, 1)) + CopyStr(Part, 2));
        end;
        exit(Result.ToText());
    end;

    local procedure IsParticle(Word: Text): Boolean
    begin
        exit(Word in ['van', 'der', 'den', 'de', 'het', 'te', 'ten', 'ter', 'von', 'bin', 'al', 'v.d.']);
    end;
}
