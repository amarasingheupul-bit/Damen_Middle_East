// codeunit 50122 "Auto Remove Restrictions"
// {
//     Permissions = tabledata "Restricted Record" = rimd,
//                   tabledata "Approval Entry" = r;

//     [EventSubscriber(ObjectType::Table, Database::"Approval Entry", OnAfterModifyEvent, '', false, false)]
//     local procedure OnApprovalEntryModify(var Rec: Record "Approval Entry"; var xRec: Record "Approval Entry"; RunTrigger: Boolean)
//     var
//         OtherEntry: Record "Approval Entry";
//     begin
//         if Rec.IsTemporary() then
//             exit;

//         // Approved wela witharai
//         if Rec.Status <> Rec.Status::Approved then
//             exit;

//         // Thawa approval step ekak pending nam skip karanna
//         OtherEntry.SetRange("Record ID to Approve", Rec."Record ID to Approve");
//         OtherEntry.SetFilter(Status, '%1|%2', OtherEntry.Status::Open, OtherEntry.Status::Created);
//         if not OtherEntry.IsEmpty() then
//             exit;

//         if IsSupportedTable(Rec."Table ID") then
//             ReleaseRestriction(Rec."Record ID to Approve");
//     end;

//     local procedure IsSupportedTable(TableID: Integer): Boolean
//     begin
//         exit(TableID in [
//             Database::"Sales Header",
//             Database::"Purchase Header",
//             Database::"Gen. Journal Batch",
//             Database::"Gen. Journal Line"]);
//     end;

//     local procedure ReleaseRestriction(RecID: RecordId)
//     var
//         RestrictedRecord: Record "Restricted Record";
//         RecordRestrictionMgt: Codeunit "Record Restriction Mgt.";
//     begin
//         RestrictedRecord.SetRange("Record ID", RecID);
//         if not RestrictedRecord.IsEmpty() then
//             RecordRestrictionMgt.AllowRecordUsage(RecID);
//     end;
// }