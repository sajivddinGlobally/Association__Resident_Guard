// // // To parse this JSON data, do
// // //
// // //     final getServiceRequestDetailsModel = getServiceRequestDetailsModelFromJson(jsonString);

// // import 'dart:convert';

// // GetServiceRequestDetailsModel getServiceRequestDetailsModelFromJson(String str) => GetServiceRequestDetailsModel.fromJson(json.decode(str));

// // String getServiceRequestDetailsModelToJson(GetServiceRequestDetailsModel data) => json.encode(data.toJson());

// // class GetServiceRequestDetailsModel {
// //     bool? status;
// //     Data? data;

// //     GetServiceRequestDetailsModel({
// //         this.status,
// //         this.data,
// //     });

// //     factory GetServiceRequestDetailsModel.fromJson(Map<String, dynamic> json) => GetServiceRequestDetailsModel(
// //         status: json["status"],
// //         data: json["data"] == null ? null : Data.fromJson(json["data"]),
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "status": status,
// //         "data": data?.toJson(),
// //     };
// // }

// // class Data {
// //     Header? header;
// //     TicketBanner? ticketBanner;
// //     RaisedBy? raisedBy;
// //     RequestInformation? requestInformation;
// //     IssueDescription? issueDescription;
// //     Priority? priority;
// //     AssignedService? assignedService;
// //     List<CurrentStatus>? currentStatus;
// //     ActionButton? actionButton;

// //     Data({
// //         this.header,
// //         this.ticketBanner,
// //         this.raisedBy,
// //         this.requestInformation,
// //         this.issueDescription,
// //         this.priority,
// //         this.assignedService,
// //         this.currentStatus,
// //         this.actionButton,
// //     });

// //     factory Data.fromJson(Map<String, dynamic> json) => Data(
// //         header: json["header"] == null ? null : Header.fromJson(json["header"]),
// //         ticketBanner: json["ticket_banner"] == null ? null : TicketBanner.fromJson(json["ticket_banner"]),
// //         raisedBy: json["raised_by"] == null ? null : RaisedBy.fromJson(json["raised_by"]),
// //         requestInformation: json["request_information"] == null ? null : RequestInformation.fromJson(json["request_information"]),
// //         issueDescription: json["issue_description"] == null ? null : IssueDescription.fromJson(json["issue_description"]),
// //         priority: json["priority"] == null ? null : Priority.fromJson(json["priority"]),
// //         assignedService: json["assigned_service"] == null ? null : AssignedService.fromJson(json["assigned_service"]),
// //         currentStatus: json["current_status"] == null ? [] : List<CurrentStatus>.from(json["current_status"]!.map((x) => CurrentStatus.fromJson(x))),
// //         actionButton: json["action_button"] == null ? null : ActionButton.fromJson(json["action_button"]),
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "header": header?.toJson(),
// //         "ticket_banner": ticketBanner?.toJson(),
// //         "raised_by": raisedBy?.toJson(),
// //         "request_information": requestInformation?.toJson(),
// //         "issue_description": issueDescription?.toJson(),
// //         "priority": priority?.toJson(),
// //         "assigned_service": assignedService?.toJson(),
// //         "current_status": currentStatus == null ? [] : List<dynamic>.from(currentStatus!.map((x) => x.toJson())),
// //         "action_button": actionButton?.toJson(),
// //     };
// // }

// // class ActionButton {
// //     String? label;
// //     String? trackingUrl;

// //     ActionButton({
// //         this.label,
// //         this.trackingUrl,
// //     });

// //     factory ActionButton.fromJson(Map<String, dynamic> json) => ActionButton(
// //         label: json["label"],
// //         trackingUrl: json["tracking_url"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "label": label,
// //         "tracking_url": trackingUrl,
// //     };
// // }

// // class AssignedService {
// //     int? providerId;
// //     String? providerName;
// //     String? category;
// //     String? subtitle;
// //     String? status;
// //     String? contact;
// //     String? actionText;

// //     AssignedService({
// //         this.providerId,
// //         this.providerName,
// //         this.category,
// //         this.subtitle,
// //         this.status,
// //         this.contact,
// //         this.actionText,
// //     });

// //     factory AssignedService.fromJson(Map<String, dynamic> json) => AssignedService(
// //         providerId: json["provider_id"],
// //         providerName: json["provider_name"],
// //         category: json["category"],
// //         subtitle: json["subtitle"],
// //         status: json["status"],
// //         contact: json["contact"],
// //         actionText: json["action_text"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "provider_id": providerId,
// //         "provider_name": providerName,
// //         "category": category,
// //         "subtitle": subtitle,
// //         "status": status,
// //         "contact": contact,
// //         "action_text": actionText,
// //     };
// // }

// // class CurrentStatus {
// //     int? step;
// //     String? title;
// //     String? dateTime;
// //     bool? isCompleted;
// //     bool? isCurrent;

// //     CurrentStatus({
// //         this.step,
// //         this.title,
// //         this.dateTime,
// //         this.isCompleted,
// //         this.isCurrent,
// //     });

// //     factory CurrentStatus.fromJson(Map<String, dynamic> json) => CurrentStatus(
// //         step: json["step"],
// //         title: json["title"],
// //         dateTime: json["date_time"],
// //         isCompleted: json["is_completed"],
// //         isCurrent: json["is_current"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "step": step,
// //         "title": title,
// //         "date_time": dateTime,
// //         "is_completed": isCompleted,
// //         "is_current": isCurrent,
// //     };
// // }

// // class Header {
// //     String? title;
// //     String? subtitle;

// //     Header({
// //         this.title,
// //         this.subtitle,
// //     });

// //     factory Header.fromJson(Map<String, dynamic> json) => Header(
// //         title: json["title"],
// //         subtitle: json["subtitle"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "title": title,
// //         "subtitle": subtitle,
// //     };
// // }

// // class IssueDescription {
// //     String? title;
// //     String? description;

// //     IssueDescription({
// //         this.title,
// //         this.description,
// //     });

// //     factory IssueDescription.fromJson(Map<String, dynamic> json) => IssueDescription(
// //         title: json["title"],
// //         description: json["description"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "title": title,
// //         "description": description,
// //     };
// // }

// // class Priority {
// //     String? title;
// //     String? subtitle;
// //     String? level;
// //     bool? isHigh;

// //     Priority({
// //         this.title,
// //         this.subtitle,
// //         this.level,
// //         this.isHigh,
// //     });

// //     factory Priority.fromJson(Map<String, dynamic> json) => Priority(
// //         title: json["title"],
// //         subtitle: json["subtitle"],
// //         level: json["level"],
// //         isHigh: json["is_high"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "title": title,
// //         "subtitle": subtitle,
// //         "level": level,
// //         "is_high": isHigh,
// //     };
// // }

// // class RaisedBy {
// //     String? name;
// //     String? role;
// //     String? avatar;
// //     String? unitBadge;
// //     String? flatNumber;
// //     String? contact;

// //     RaisedBy({
// //         this.name,
// //         this.role,
// //         this.avatar,
// //         this.unitBadge,
// //         this.flatNumber,
// //         this.contact,
// //     });

// //     factory RaisedBy.fromJson(Map<String, dynamic> json) => RaisedBy(
// //         name: json["name"],
// //         role: json["role"],
// //         avatar: json["avatar"],
// //         unitBadge: json["unit_badge"],
// //         flatNumber: json["flat_number"],
// //         contact: json["contact"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "name": name,
// //         "role": role,
// //         "avatar": avatar,
// //         "unit_badge": unitBadge,
// //         "flat_number": flatNumber,
// //         "contact": contact,
// //     };
// // }

// // class RequestInformation {
// //     String? requestType;
// //     String? category;
// //     String? location;
// //     String? preferredVisit;
// //     List<Item>? items;

// //     RequestInformation({
// //         this.requestType,
// //         this.category,
// //         this.location,
// //         this.preferredVisit,
// //         this.items,
// //     });

// //     factory RequestInformation.fromJson(Map<String, dynamic> json) => RequestInformation(
// //         requestType: json["request_type"],
// //         category: json["category"],
// //         location: json["location"],
// //         preferredVisit: json["preferred_visit"],
// //         items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "request_type": requestType,
// //         "category": category,
// //         "location": location,
// //         "preferred_visit": preferredVisit,
// //         "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
// //     };
// // }

// // class Item {
// //     String? label;
// //     String? value;

// //     Item({
// //         this.label,
// //         this.value,
// //     });

// //     factory Item.fromJson(Map<String, dynamic> json) => Item(
// //         label: json["label"],
// //         value: json["value"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "label": label,
// //         "value": value,
// //     };
// // }

// // class TicketBanner {
// //     String? tag;
// //     String? ticketNumber;
// //     String? status;
// //     String? statusKey;
// //     String? title;
// //     String? subtitle;
// //     String? raisedOn;
// //     String? lastUpdated;

// //     TicketBanner({
// //         this.tag,
// //         this.ticketNumber,
// //         this.status,
// //         this.statusKey,
// //         this.title,
// //         this.subtitle,
// //         this.raisedOn,
// //         this.lastUpdated,
// //     });

// //     factory TicketBanner.fromJson(Map<String, dynamic> json) => TicketBanner(
// //         tag: json["tag"],
// //         ticketNumber: json["ticket_number"],
// //         status: json["status"],
// //         statusKey: json["status_key"],
// //         title: json["title"],
// //         subtitle: json["subtitle"],
// //         raisedOn: json["raised_on"],
// //         lastUpdated: json["last_updated"],
// //     );

// //     Map<String, dynamic> toJson() => {
// //         "tag": tag,
// //         "ticket_number": ticketNumber,
// //         "status": status,
// //         "status_key": statusKey,
// //         "title": title,
// //         "subtitle": subtitle,
// //         "raised_on": raisedOn,
// //         "last_updated": lastUpdated,
// //     };
// // }

// // To parse this JSON data, do
// //
// //     final getServiceRequestDetailsModel = getServiceRequestDetailsModelFromJson(jsonString);

// import 'dart:convert';

// GetServiceRequestDetailsModel getServiceRequestDetailsModelFromJson(String str) => GetServiceRequestDetailsModel.fromJson(json.decode(str));

// String getServiceRequestDetailsModelToJson(GetServiceRequestDetailsModel data) => json.encode(data.toJson());

// class GetServiceRequestDetailsModel {
//     bool? status;
//     Data? data;

//     GetServiceRequestDetailsModel({
//         this.status,
//         this.data,
//     });

//     factory GetServiceRequestDetailsModel.fromJson(Map<String, dynamic> json) => GetServiceRequestDetailsModel(
//         status: json["status"],
//         data: json["data"] == null ? null : Data.fromJson(json["data"]),
//     );

//     Map<String, dynamic> toJson() => {
//         "status": status,
//         "data": data?.toJson(),
//     };
// }

// class Data {
//     Header? header;
//     TicketBanner? ticketBanner;
//     RaisedBy? raisedBy;
//     RequestInformation? requestInformation;
//     IssueDescription? issueDescription;
//     Priority? priority;
//     AssignedService? assignedService;
//     List<CurrentStatus>? currentStatus;
//     ActionButton? actionButton;
//     SrActions? actions; // Association: Assign Vendor / In Progress / Close

//     Data({
//         this.header,
//         this.ticketBanner,
//         this.raisedBy,
//         this.requestInformation,
//         this.issueDescription,
//         this.priority,
//         this.assignedService,
//         this.currentStatus,
//         this.actionButton,
//         this.actions,
//     });

//     factory Data.fromJson(Map<String, dynamic> json) => Data(
//         header: json["header"] == null ? null : Header.fromJson(json["header"]),
//         ticketBanner: json["ticket_banner"] == null ? null : TicketBanner.fromJson(json["ticket_banner"]),
//         raisedBy: json["raised_by"] == null ? null : RaisedBy.fromJson(json["raised_by"]),
//         requestInformation: json["request_information"] == null ? null : RequestInformation.fromJson(json["request_information"]),
//         issueDescription: json["issue_description"] == null ? null : IssueDescription.fromJson(json["issue_description"]),
//         priority: json["priority"] == null ? null : Priority.fromJson(json["priority"]),
//         assignedService: json["assigned_service"] == null ? null : AssignedService.fromJson(json["assigned_service"]),
//         currentStatus: json["current_status"] == null ? [] : List<CurrentStatus>.from(json["current_status"]!.map((x) => CurrentStatus.fromJson(x))),
//         actionButton: json["action_button"] == null ? null : ActionButton.fromJson(json["action_button"]),
//         actions: json["actions"] is Map<String, dynamic> ? SrActions.fromJson(json["actions"]) : null,
//     );

//     Map<String, dynamic> toJson() => {
//         "header": header?.toJson(),
//         "ticket_banner": ticketBanner?.toJson(),
//         "raised_by": raisedBy?.toJson(),
//         "request_information": requestInformation?.toJson(),
//         "issue_description": issueDescription?.toJson(),
//         "priority": priority?.toJson(),
//         "assigned_service": assignedService?.toJson(),
//         "current_status": currentStatus == null ? [] : List<dynamic>.from(currentStatus!.map((x) => x.toJson())),
//         "action_button": actionButton?.toJson(),
//         "actions": actions?.toJson(),
//     };
// }

// /// Service Request flow: Submitted -> Vendor Assigned -> In Progress -> Completed (resident) -> Closed
// class SrActions {
//     String? statusKey;
//     String? statusLabel;
//     int? step;
//     int? totalSteps;
//     bool hasVendor;
//     int? assignedVendorId;
//     String? assignedVendorName;
//     bool canAssignVendor;
//     bool canMarkInProgress;
//     bool canMarkCompleted;
//     bool canClose;
//     String? hint;
//     List<SrVendorOption> vendorOptions;

//     SrActions({
//         this.statusKey,
//         this.statusLabel,
//         this.step,
//         this.totalSteps,
//         this.hasVendor = false,
//         this.assignedVendorId,
//         this.assignedVendorName,
//         this.canAssignVendor = false,
//         this.canMarkInProgress = false,
//         this.canMarkCompleted = false,
//         this.canClose = false,
//         this.hint,
//         this.vendorOptions = const [],
//     });

//     static int? _int(dynamic v) => v is int ? v : int.tryParse("${v ?? ""}");

//     factory SrActions.fromJson(Map<String, dynamic> json) => SrActions(
//         statusKey: json["status_key"]?.toString(),
//         statusLabel: json["status_label"]?.toString(),
//         step: _int(json["step"]),
//         totalSteps: _int(json["total_steps"]),
//         hasVendor: json["has_vendor"] == true,
//         assignedVendorId: _int(json["assigned_vendor_id"]),
//         assignedVendorName: json["assigned_vendor_name"]?.toString(),
//         canAssignVendor: json["can_assign_vendor"] == true,
//         canMarkInProgress: json["can_mark_in_progress"] == true,
//         canMarkCompleted: json["can_mark_completed"] == true,
//         canClose: json["can_close"] == true,
//         hint: json["hint"]?.toString(),
//         vendorOptions: json["vendor_options"] is List
//             ? List<SrVendorOption>.from((json["vendor_options"] as List)
//                 .whereType<Map<String, dynamic>>()
//                 .map((x) => SrVendorOption.fromJson(x)))
//             : [],
//     );

//     Map<String, dynamic> toJson() => {
//         "status_key": statusKey,
//         "status_label": statusLabel,
//         "step": step,
//         "total_steps": totalSteps,
//         "has_vendor": hasVendor,
//         "assigned_vendor_id": assignedVendorId,
//         "assigned_vendor_name": assignedVendorName,
//         "can_assign_vendor": canAssignVendor,
//         "can_mark_in_progress": canMarkInProgress,
//         "can_mark_completed": canMarkCompleted,
//         "can_close": canClose,
//         "hint": hint,
//         "vendor_options": vendorOptions.map((x) => x.toJson()).toList(),
//     };
// }

// class SrVendorOption {
//     int? id;
//     String? name;
//     String? label;
//     String? contact;

//     SrVendorOption({this.id, this.name, this.label, this.contact});

//     factory SrVendorOption.fromJson(Map<String, dynamic> json) => SrVendorOption(
//         id: json["id"] is int ? json["id"] : int.tryParse("${json["id"] ?? ""}"),
//         name: json["name"]?.toString(),
//         label: json["label"]?.toString(),
//         contact: json["contact"]?.toString(),
//     );

//     Map<String, dynamic> toJson() => {"id": id, "name": name, "label": label, "contact": contact};
// }

// class ActionButton {
//     String? label;
//     String? trackingUrl;

//     ActionButton({
//         this.label,
//         this.trackingUrl,
//     });

//     factory ActionButton.fromJson(Map<String, dynamic> json) => ActionButton(
//         label: json["label"],
//         trackingUrl: json["tracking_url"],
//     );

//     Map<String, dynamic> toJson() => {
//         "label": label,
//         "tracking_url": trackingUrl,
//     };
// }

// class AssignedService {
//     int? providerId;
//     String? providerName;
//     String? category;
//     String? subtitle;
//     String? status;
//     String? contact;
//     String? actionText;

//     AssignedService({
//         this.providerId,
//         this.providerName,
//         this.category,
//         this.subtitle,
//         this.status,
//         this.contact,
//         this.actionText,
//     });

//     factory AssignedService.fromJson(Map<String, dynamic> json) => AssignedService(
//         providerId: json["provider_id"],
//         providerName: json["provider_name"],
//         category: json["category"],
//         subtitle: json["subtitle"],
//         status: json["status"],
//         contact: json["contact"],
//         actionText: json["action_text"],
//     );

//     Map<String, dynamic> toJson() => {
//         "provider_id": providerId,
//         "provider_name": providerName,
//         "category": category,
//         "subtitle": subtitle,
//         "status": status,
//         "contact": contact,
//         "action_text": actionText,
//     };
// }

// class CurrentStatus {
//     int? step;
//     String? title;
//     String? dateTime;
//     bool? isCompleted;
//     bool? isCurrent;

//     CurrentStatus({
//         this.step,
//         this.title,
//         this.dateTime,
//         this.isCompleted,
//         this.isCurrent,
//     });

//     factory CurrentStatus.fromJson(Map<String, dynamic> json) => CurrentStatus(
//         step: json["step"],
//         title: json["title"],
//         dateTime: json["date_time"],
//         isCompleted: json["is_completed"],
//         isCurrent: json["is_current"],
//     );

//     Map<String, dynamic> toJson() => {
//         "step": step,
//         "title": title,
//         "date_time": dateTime,
//         "is_completed": isCompleted,
//         "is_current": isCurrent,
//     };
// }

// class Header {
//     String? title;
//     String? subtitle;

//     Header({
//         this.title,
//         this.subtitle,
//     });

//     factory Header.fromJson(Map<String, dynamic> json) => Header(
//         title: json["title"],
//         subtitle: json["subtitle"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "subtitle": subtitle,
//     };
// }

// class IssueDescription {
//     String? title;
//     String? description;

//     IssueDescription({
//         this.title,
//         this.description,
//     });

//     factory IssueDescription.fromJson(Map<String, dynamic> json) => IssueDescription(
//         title: json["title"],
//         description: json["description"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "description": description,
//     };
// }

// class Priority {
//     String? title;
//     String? subtitle;
//     String? level;
//     bool? isHigh;

//     Priority({
//         this.title,
//         this.subtitle,
//         this.level,
//         this.isHigh,
//     });

//     factory Priority.fromJson(Map<String, dynamic> json) => Priority(
//         title: json["title"],
//         subtitle: json["subtitle"],
//         level: json["level"],
//         isHigh: json["is_high"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "subtitle": subtitle,
//         "level": level,
//         "is_high": isHigh,
//     };
// }

// class RaisedBy {
//     String? name;
//     String? role;
//     String? avatar;
//     String? unitBadge;
//     String? flatNumber;
//     String? contact;

//     RaisedBy({
//         this.name,
//         this.role,
//         this.avatar,
//         this.unitBadge,
//         this.flatNumber,
//         this.contact,
//     });

//     factory RaisedBy.fromJson(Map<String, dynamic> json) => RaisedBy(
//         name: json["name"],
//         role: json["role"],
//         avatar: json["avatar"],
//         unitBadge: json["unit_badge"],
//         flatNumber: json["flat_number"],
//         contact: json["contact"],
//     );

//     Map<String, dynamic> toJson() => {
//         "name": name,
//         "role": role,
//         "avatar": avatar,
//         "unit_badge": unitBadge,
//         "flat_number": flatNumber,
//         "contact": contact,
//     };
// }

// class RequestInformation {
//     String? requestType;
//     String? category;
//     String? location;
//     String? preferredVisit;
//     List<Item>? items;

//     RequestInformation({
//         this.requestType,
//         this.category,
//         this.location,
//         this.preferredVisit,
//         this.items,
//     });

//     factory RequestInformation.fromJson(Map<String, dynamic> json) => RequestInformation(
//         requestType: json["request_type"],
//         category: json["category"],
//         location: json["location"],
//         preferredVisit: json["preferred_visit"],
//         items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
//     );

//     Map<String, dynamic> toJson() => {
//         "request_type": requestType,
//         "category": category,
//         "location": location,
//         "preferred_visit": preferredVisit,
//         "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
//     };
// }

// class Item {
//     String? label;
//     String? value;

//     Item({
//         this.label,
//         this.value,
//     });

//     factory Item.fromJson(Map<String, dynamic> json) => Item(
//         label: json["label"],
//         value: json["value"],
//     );

//     Map<String, dynamic> toJson() => {
//         "label": label,
//         "value": value,
//     };
// }

// class TicketBanner {
//     String? tag;
//     String? ticketNumber;
//     String? status;
//     String? statusKey;
//     String? title;
//     String? subtitle;
//     String? raisedOn;
//     String? lastUpdated;

//     TicketBanner({
//         this.tag,
//         this.ticketNumber,
//         this.status,
//         this.statusKey,
//         this.title,
//         this.subtitle,
//         this.raisedOn,
//         this.lastUpdated,
//     });

//     factory TicketBanner.fromJson(Map<String, dynamic> json) => TicketBanner(
//         tag: json["tag"],
//         ticketNumber: json["ticket_number"],
//         status: json["status"],
//         statusKey: json["status_key"],
//         title: json["title"],
//         subtitle: json["subtitle"],
//         raisedOn: json["raised_on"],
//         lastUpdated: json["last_updated"],
//     );

//     Map<String, dynamic> toJson() => {
//         "tag": tag,
//         "ticket_number": ticketNumber,
//         "status": status,
//         "status_key": statusKey,
//         "title": title,
//         "subtitle": subtitle,
//         "raised_on": raisedOn,
//         "last_updated": lastUpdated,
//     };
// }

// // To parse this JSON data, do
// //
// //     final getServiceRequestDetailsModel = getServiceRequestDetailsModelFromJson(jsonString);

// import 'dart:convert';

// GetServiceRequestDetailsModel getServiceRequestDetailsModelFromJson(String str) => GetServiceRequestDetailsModel.fromJson(json.decode(str));

// String getServiceRequestDetailsModelToJson(GetServiceRequestDetailsModel data) => json.encode(data.toJson());

// class GetServiceRequestDetailsModel {
//     bool? status;
//     Data? data;

//     GetServiceRequestDetailsModel({
//         this.status,
//         this.data,
//     });

//     factory GetServiceRequestDetailsModel.fromJson(Map<String, dynamic> json) => GetServiceRequestDetailsModel(
//         status: json["status"],
//         data: json["data"] == null ? null : Data.fromJson(json["data"]),
//     );

//     Map<String, dynamic> toJson() => {
//         "status": status,
//         "data": data?.toJson(),
//     };
// }

// class Data {
//     Header? header;
//     TicketBanner? ticketBanner;
//     RaisedBy? raisedBy;
//     RequestInformation? requestInformation;
//     IssueDescription? issueDescription;
//     Priority? priority;
//     AssignedService? assignedService;
//     List<CurrentStatus>? currentStatus;
//     ActionButton? actionButton;

//     Data({
//         this.header,
//         this.ticketBanner,
//         this.raisedBy,
//         this.requestInformation,
//         this.issueDescription,
//         this.priority,
//         this.assignedService,
//         this.currentStatus,
//         this.actionButton,
//     });

//     factory Data.fromJson(Map<String, dynamic> json) => Data(
//         header: json["header"] == null ? null : Header.fromJson(json["header"]),
//         ticketBanner: json["ticket_banner"] == null ? null : TicketBanner.fromJson(json["ticket_banner"]),
//         raisedBy: json["raised_by"] == null ? null : RaisedBy.fromJson(json["raised_by"]),
//         requestInformation: json["request_information"] == null ? null : RequestInformation.fromJson(json["request_information"]),
//         issueDescription: json["issue_description"] == null ? null : IssueDescription.fromJson(json["issue_description"]),
//         priority: json["priority"] == null ? null : Priority.fromJson(json["priority"]),
//         assignedService: json["assigned_service"] == null ? null : AssignedService.fromJson(json["assigned_service"]),
//         currentStatus: json["current_status"] == null ? [] : List<CurrentStatus>.from(json["current_status"]!.map((x) => CurrentStatus.fromJson(x))),
//         actionButton: json["action_button"] == null ? null : ActionButton.fromJson(json["action_button"]),
//     );

//     Map<String, dynamic> toJson() => {
//         "header": header?.toJson(),
//         "ticket_banner": ticketBanner?.toJson(),
//         "raised_by": raisedBy?.toJson(),
//         "request_information": requestInformation?.toJson(),
//         "issue_description": issueDescription?.toJson(),
//         "priority": priority?.toJson(),
//         "assigned_service": assignedService?.toJson(),
//         "current_status": currentStatus == null ? [] : List<dynamic>.from(currentStatus!.map((x) => x.toJson())),
//         "action_button": actionButton?.toJson(),
//     };
// }

// class ActionButton {
//     String? label;
//     String? trackingUrl;

//     ActionButton({
//         this.label,
//         this.trackingUrl,
//     });

//     factory ActionButton.fromJson(Map<String, dynamic> json) => ActionButton(
//         label: json["label"],
//         trackingUrl: json["tracking_url"],
//     );

//     Map<String, dynamic> toJson() => {
//         "label": label,
//         "tracking_url": trackingUrl,
//     };
// }

// class AssignedService {
//     int? providerId;
//     String? providerName;
//     String? category;
//     String? subtitle;
//     String? status;
//     String? contact;
//     String? actionText;

//     AssignedService({
//         this.providerId,
//         this.providerName,
//         this.category,
//         this.subtitle,
//         this.status,
//         this.contact,
//         this.actionText,
//     });

//     factory AssignedService.fromJson(Map<String, dynamic> json) => AssignedService(
//         providerId: json["provider_id"],
//         providerName: json["provider_name"],
//         category: json["category"],
//         subtitle: json["subtitle"],
//         status: json["status"],
//         contact: json["contact"],
//         actionText: json["action_text"],
//     );

//     Map<String, dynamic> toJson() => {
//         "provider_id": providerId,
//         "provider_name": providerName,
//         "category": category,
//         "subtitle": subtitle,
//         "status": status,
//         "contact": contact,
//         "action_text": actionText,
//     };
// }

// class CurrentStatus {
//     int? step;
//     String? title;
//     String? dateTime;
//     bool? isCompleted;
//     bool? isCurrent;

//     CurrentStatus({
//         this.step,
//         this.title,
//         this.dateTime,
//         this.isCompleted,
//         this.isCurrent,
//     });

//     factory CurrentStatus.fromJson(Map<String, dynamic> json) => CurrentStatus(
//         step: json["step"],
//         title: json["title"],
//         dateTime: json["date_time"],
//         isCompleted: json["is_completed"],
//         isCurrent: json["is_current"],
//     );

//     Map<String, dynamic> toJson() => {
//         "step": step,
//         "title": title,
//         "date_time": dateTime,
//         "is_completed": isCompleted,
//         "is_current": isCurrent,
//     };
// }

// class Header {
//     String? title;
//     String? subtitle;

//     Header({
//         this.title,
//         this.subtitle,
//     });

//     factory Header.fromJson(Map<String, dynamic> json) => Header(
//         title: json["title"],
//         subtitle: json["subtitle"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "subtitle": subtitle,
//     };
// }

// class IssueDescription {
//     String? title;
//     String? description;

//     IssueDescription({
//         this.title,
//         this.description,
//     });

//     factory IssueDescription.fromJson(Map<String, dynamic> json) => IssueDescription(
//         title: json["title"],
//         description: json["description"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "description": description,
//     };
// }

// class Priority {
//     String? title;
//     String? subtitle;
//     String? level;
//     bool? isHigh;

//     Priority({
//         this.title,
//         this.subtitle,
//         this.level,
//         this.isHigh,
//     });

//     factory Priority.fromJson(Map<String, dynamic> json) => Priority(
//         title: json["title"],
//         subtitle: json["subtitle"],
//         level: json["level"],
//         isHigh: json["is_high"],
//     );

//     Map<String, dynamic> toJson() => {
//         "title": title,
//         "subtitle": subtitle,
//         "level": level,
//         "is_high": isHigh,
//     };
// }

// class RaisedBy {
//     String? name;
//     String? role;
//     String? avatar;
//     String? unitBadge;
//     String? flatNumber;
//     String? contact;

//     RaisedBy({
//         this.name,
//         this.role,
//         this.avatar,
//         this.unitBadge,
//         this.flatNumber,
//         this.contact,
//     });

//     factory RaisedBy.fromJson(Map<String, dynamic> json) => RaisedBy(
//         name: json["name"],
//         role: json["role"],
//         avatar: json["avatar"],
//         unitBadge: json["unit_badge"],
//         flatNumber: json["flat_number"],
//         contact: json["contact"],
//     );

//     Map<String, dynamic> toJson() => {
//         "name": name,
//         "role": role,
//         "avatar": avatar,
//         "unit_badge": unitBadge,
//         "flat_number": flatNumber,
//         "contact": contact,
//     };
// }

// class RequestInformation {
//     String? requestType;
//     String? category;
//     String? location;
//     String? preferredVisit;
//     List<Item>? items;

//     RequestInformation({
//         this.requestType,
//         this.category,
//         this.location,
//         this.preferredVisit,
//         this.items,
//     });

//     factory RequestInformation.fromJson(Map<String, dynamic> json) => RequestInformation(
//         requestType: json["request_type"],
//         category: json["category"],
//         location: json["location"],
//         preferredVisit: json["preferred_visit"],
//         items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
//     );

//     Map<String, dynamic> toJson() => {
//         "request_type": requestType,
//         "category": category,
//         "location": location,
//         "preferred_visit": preferredVisit,
//         "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
//     };
// }

// class Item {
//     String? label;
//     String? value;

//     Item({
//         this.label,
//         this.value,
//     });

//     factory Item.fromJson(Map<String, dynamic> json) => Item(
//         label: json["label"],
//         value: json["value"],
//     );

//     Map<String, dynamic> toJson() => {
//         "label": label,
//         "value": value,
//     };
// }

// class TicketBanner {
//     String? tag;
//     String? ticketNumber;
//     String? status;
//     String? statusKey;
//     String? title;
//     String? subtitle;
//     String? raisedOn;
//     String? lastUpdated;

//     TicketBanner({
//         this.tag,
//         this.ticketNumber,
//         this.status,
//         this.statusKey,
//         this.title,
//         this.subtitle,
//         this.raisedOn,
//         this.lastUpdated,
//     });

//     factory TicketBanner.fromJson(Map<String, dynamic> json) => TicketBanner(
//         tag: json["tag"],
//         ticketNumber: json["ticket_number"],
//         status: json["status"],
//         statusKey: json["status_key"],
//         title: json["title"],
//         subtitle: json["subtitle"],
//         raisedOn: json["raised_on"],
//         lastUpdated: json["last_updated"],
//     );

//     Map<String, dynamic> toJson() => {
//         "tag": tag,
//         "ticket_number": ticketNumber,
//         "status": status,
//         "status_key": statusKey,
//         "title": title,
//         "subtitle": subtitle,
//         "raised_on": raisedOn,
//         "last_updated": lastUpdated,
//     };
// }

// To parse this JSON data, do
//
//     final getServiceRequestDetailsModel = getServiceRequestDetailsModelFromJson(jsonString);

import 'dart:convert';

GetServiceRequestDetailsModel getServiceRequestDetailsModelFromJson(String str) => GetServiceRequestDetailsModel.fromJson(json.decode(str));

String getServiceRequestDetailsModelToJson(GetServiceRequestDetailsModel data) => json.encode(data.toJson());

class GetServiceRequestDetailsModel {
    bool? status;
    Data? data;

    GetServiceRequestDetailsModel({
        this.status,
        this.data,
    });

    factory GetServiceRequestDetailsModel.fromJson(Map<String, dynamic> json) => GetServiceRequestDetailsModel(
        status: json["status"],
        data: json["data"] == null ? null : Data.fromJson(json["data"]),
    );

    Map<String, dynamic> toJson() => {
        "status": status,
        "data": data?.toJson(),
    };
}

class Data {
    Header? header;
    TicketBanner? ticketBanner;
    RaisedBy? raisedBy;
    RequestInformation? requestInformation;
    IssueDescription? issueDescription;
    Priority? priority;
    AssignedService? assignedService;
    List<CurrentStatus>? currentStatus;
    ActionButton? actionButton;
    SrActions? actions; // Association: Assign Vendor / In Progress / Close

    Data({
        this.header,
        this.ticketBanner,
        this.raisedBy,
        this.requestInformation,
        this.issueDescription,
        this.priority,
        this.assignedService,
        this.currentStatus,
        this.actionButton,
        this.actions,
    });

    factory Data.fromJson(Map<String, dynamic> json) => Data(
        header: json["header"] == null ? null : Header.fromJson(json["header"]),
        ticketBanner: json["ticket_banner"] == null ? null : TicketBanner.fromJson(json["ticket_banner"]),
        raisedBy: json["raised_by"] == null ? null : RaisedBy.fromJson(json["raised_by"]),
        requestInformation: json["request_information"] == null ? null : RequestInformation.fromJson(json["request_information"]),
        issueDescription: json["issue_description"] == null ? null : IssueDescription.fromJson(json["issue_description"]),
        priority: json["priority"] == null ? null : Priority.fromJson(json["priority"]),
        assignedService: json["assigned_service"] == null ? null : AssignedService.fromJson(json["assigned_service"]),
        currentStatus: json["current_status"] == null ? [] : List<CurrentStatus>.from(json["current_status"]!.map((x) => CurrentStatus.fromJson(x))),
        actionButton: json["action_button"] == null ? null : ActionButton.fromJson(json["action_button"]),
        actions: json["actions"] is Map<String, dynamic> ? SrActions.fromJson(json["actions"]) : null,
    );

    Map<String, dynamic> toJson() => {
        "header": header?.toJson(),
        "ticket_banner": ticketBanner?.toJson(),
        "raised_by": raisedBy?.toJson(),
        "request_information": requestInformation?.toJson(),
        "issue_description": issueDescription?.toJson(),
        "priority": priority?.toJson(),
        "assigned_service": assignedService?.toJson(),
        "current_status": currentStatus == null ? [] : List<dynamic>.from(currentStatus!.map((x) => x.toJson())),
        "action_button": actionButton?.toJson(),
        "actions": actions?.toJson(),
    };
}

/// Service Request flow: Submitted -> Vendor Assigned -> In Progress -> Completed (resident) -> Closed
class SrActions {
    String? statusKey;
    String? statusLabel;
    int? step;
    int? totalSteps;
    bool hasVendor;
    int? assignedVendorId;
    String? assignedVendorName;
    bool canAssignVendor;
    bool canMarkInProgress;
    bool canMarkCompleted;
    bool canClose;
    String? hint;
    List<SrVendorOption> vendorOptions;
    // Complaint ke liye (SR mein nahi aate -> default SR wale labels)
    String? kind; // service_request / complaint
    String? title; // "Manage Complaint"
    List<String> steps; // 5 step labels
    String? completeLabel; // "Mark Resolved"
    String? closeLabel; // "Close Complaint"

    SrActions({
        this.statusKey,
        this.statusLabel,
        this.step,
        this.totalSteps,
        this.hasVendor = false,
        this.assignedVendorId,
        this.assignedVendorName,
        this.canAssignVendor = false,
        this.canMarkInProgress = false,
        this.canMarkCompleted = false,
        this.canClose = false,
        this.hint,
        this.vendorOptions = const [],
        this.kind,
        this.title,
        this.steps = const [],
        this.completeLabel,
        this.closeLabel,
    });

    bool get isComplaint => kind == "complaint";

    static int? _int(dynamic v) => v is int ? v : int.tryParse("${v ?? ""}");

    factory SrActions.fromJson(Map<String, dynamic> json) => SrActions(
        statusKey: json["status_key"]?.toString(),
        statusLabel: json["status_label"]?.toString(),
        step: _int(json["step"]),
        totalSteps: _int(json["total_steps"]),
        hasVendor: json["has_vendor"] == true,
        assignedVendorId: _int(json["assigned_vendor_id"]),
        assignedVendorName: json["assigned_vendor_name"]?.toString(),
        canAssignVendor: json["can_assign_vendor"] == true,
        canMarkInProgress: json["can_mark_in_progress"] == true,
        canMarkCompleted: json["can_mark_completed"] == true,
        canClose: json["can_close"] == true,
        hint: json["hint"]?.toString(),
        vendorOptions: json["vendor_options"] is List
            ? List<SrVendorOption>.from((json["vendor_options"] as List)
                .whereType<Map<String, dynamic>>()
                .map((x) => SrVendorOption.fromJson(x)))
            : [],
        kind: json["kind"]?.toString(),
        title: json["title"]?.toString(),
        steps: json["steps"] is List
            ? List<String>.from((json["steps"] as List).map((x) => "$x"))
            : [],
        completeLabel: json["complete_label"]?.toString(),
        closeLabel: json["close_label"]?.toString(),
    );

    Map<String, dynamic> toJson() => {
        "status_key": statusKey,
        "status_label": statusLabel,
        "step": step,
        "total_steps": totalSteps,
        "has_vendor": hasVendor,
        "assigned_vendor_id": assignedVendorId,
        "assigned_vendor_name": assignedVendorName,
        "can_assign_vendor": canAssignVendor,
        "can_mark_in_progress": canMarkInProgress,
        "can_mark_completed": canMarkCompleted,
        "can_close": canClose,
        "hint": hint,
        "vendor_options": vendorOptions.map((x) => x.toJson()).toList(),
        "kind": kind,
        "title": title,
        "steps": steps,
        "complete_label": completeLabel,
        "close_label": closeLabel,
    };
}

class SrVendorOption {
    int? id;
    String? name;
    String? label;
    String? contact;
    // Plan expired (5 Dec 2026): dropdown mein dikhta hai par select nahi hota
    bool planExpired;

    SrVendorOption({this.id, this.name, this.label, this.contact, this.planExpired = false});

    factory SrVendorOption.fromJson(Map<String, dynamic> json) => SrVendorOption(
        id: json["id"] is int ? json["id"] : int.tryParse("${json["id"] ?? ""}"),
        name: json["name"]?.toString(),
        label: json["label"]?.toString(),
        contact: json["contact"]?.toString(),
        planExpired: json["plan_expired"] == true || json["disabled"] == true,
    );

    Map<String, dynamic> toJson() => {"id": id, "name": name, "label": label, "contact": contact, "plan_expired": planExpired};
}

class ActionButton {
    String? label;
    String? trackingUrl;

    ActionButton({
        this.label,
        this.trackingUrl,
    });

    factory ActionButton.fromJson(Map<String, dynamic> json) => ActionButton(
        label: json["label"],
        trackingUrl: json["tracking_url"],
    );

    Map<String, dynamic> toJson() => {
        "label": label,
        "tracking_url": trackingUrl,
    };
}

class AssignedService {
    int? providerId;
    String? providerName;
    String? category;
    String? subtitle;
    String? status;
    String? contact;
    String? actionText;

    AssignedService({
        this.providerId,
        this.providerName,
        this.category,
        this.subtitle,
        this.status,
        this.contact,
        this.actionText,
    });

    factory AssignedService.fromJson(Map<String, dynamic> json) => AssignedService(
        providerId: json["provider_id"],
        providerName: json["provider_name"],
        category: json["category"],
        subtitle: json["subtitle"],
        status: json["status"],
        contact: json["contact"],
        actionText: json["action_text"],
    );

    Map<String, dynamic> toJson() => {
        "provider_id": providerId,
        "provider_name": providerName,
        "category": category,
        "subtitle": subtitle,
        "status": status,
        "contact": contact,
        "action_text": actionText,
    };
}

class CurrentStatus {
    int? step;
    String? title;
    String? dateTime;
    bool? isCompleted;
    bool? isCurrent;

    CurrentStatus({
        this.step,
        this.title,
        this.dateTime,
        this.isCompleted,
        this.isCurrent,
    });

    factory CurrentStatus.fromJson(Map<String, dynamic> json) => CurrentStatus(
        step: json["step"],
        title: json["title"],
        dateTime: json["date_time"],
        isCompleted: json["is_completed"],
        isCurrent: json["is_current"],
    );

    Map<String, dynamic> toJson() => {
        "step": step,
        "title": title,
        "date_time": dateTime,
        "is_completed": isCompleted,
        "is_current": isCurrent,
    };
}

class Header {
    String? title;
    String? subtitle;

    Header({
        this.title,
        this.subtitle,
    });

    factory Header.fromJson(Map<String, dynamic> json) => Header(
        title: json["title"],
        subtitle: json["subtitle"],
    );

    Map<String, dynamic> toJson() => {
        "title": title,
        "subtitle": subtitle,
    };
}

class IssueDescription {
    String? title;
    String? description;

    IssueDescription({
        this.title,
        this.description,
    });

    factory IssueDescription.fromJson(Map<String, dynamic> json) => IssueDescription(
        title: json["title"],
        description: json["description"],
    );

    Map<String, dynamic> toJson() => {
        "title": title,
        "description": description,
    };
}

class Priority {
    String? title;
    String? subtitle;
    String? level;
    bool? isHigh;

    Priority({
        this.title,
        this.subtitle,
        this.level,
        this.isHigh,
    });

    factory Priority.fromJson(Map<String, dynamic> json) => Priority(
        title: json["title"],
        subtitle: json["subtitle"],
        level: json["level"],
        isHigh: json["is_high"],
    );

    Map<String, dynamic> toJson() => {
        "title": title,
        "subtitle": subtitle,
        "level": level,
        "is_high": isHigh,
    };
}

class RaisedBy {
    String? name;
    String? role;
    String? avatar;
    String? unitBadge;
    String? flatNumber;
    String? contact;

    RaisedBy({
        this.name,
        this.role,
        this.avatar,
        this.unitBadge,
        this.flatNumber,
        this.contact,
    });

    factory RaisedBy.fromJson(Map<String, dynamic> json) => RaisedBy(
        name: json["name"],
        role: json["role"],
        avatar: json["avatar"],
        unitBadge: json["unit_badge"],
        flatNumber: json["flat_number"],
        contact: json["contact"],
    );

    Map<String, dynamic> toJson() => {
        "name": name,
        "role": role,
        "avatar": avatar,
        "unit_badge": unitBadge,
        "flat_number": flatNumber,
        "contact": contact,
    };
}

class RequestInformation {
    String? requestType;
    String? category;
    String? location;
    String? preferredVisit;
    List<Item>? items;

    RequestInformation({
        this.requestType,
        this.category,
        this.location,
        this.preferredVisit,
        this.items,
    });

    factory RequestInformation.fromJson(Map<String, dynamic> json) => RequestInformation(
        requestType: json["request_type"],
        category: json["category"],
        location: json["location"],
        preferredVisit: json["preferred_visit"],
        items: json["items"] == null ? [] : List<Item>.from(json["items"]!.map((x) => Item.fromJson(x))),
    );

    Map<String, dynamic> toJson() => {
        "request_type": requestType,
        "category": category,
        "location": location,
        "preferred_visit": preferredVisit,
        "items": items == null ? [] : List<dynamic>.from(items!.map((x) => x.toJson())),
    };
}

class Item {
    String? label;
    String? value;

    Item({
        this.label,
        this.value,
    });

    factory Item.fromJson(Map<String, dynamic> json) => Item(
        label: json["label"],
        value: json["value"],
    );

    Map<String, dynamic> toJson() => {
        "label": label,
        "value": value,
    };
}

class TicketBanner {
    String? tag;
    String? ticketNumber;
    String? status;
    String? statusKey;
    String? title;
    String? subtitle;
    String? raisedOn;
    String? lastUpdated;

    TicketBanner({
        this.tag,
        this.ticketNumber,
        this.status,
        this.statusKey,
        this.title,
        this.subtitle,
        this.raisedOn,
        this.lastUpdated,
    });

    factory TicketBanner.fromJson(Map<String, dynamic> json) => TicketBanner(
        tag: json["tag"],
        ticketNumber: json["ticket_number"],
        status: json["status"],
        statusKey: json["status_key"],
        title: json["title"],
        subtitle: json["subtitle"],
        raisedOn: json["raised_on"],
        lastUpdated: json["last_updated"],
    );

    Map<String, dynamic> toJson() => {
        "tag": tag,
        "ticket_number": ticketNumber,
        "status": status,
        "status_key": statusKey,
        "title": title,
        "subtitle": subtitle,
        "raised_on": raisedOn,
        "last_updated": lastUpdated,
    };
}
