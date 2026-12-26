import 'currency_config.dart';
import 'model_parsers.dart';

/// Supported circle types for shared expenses and AA friend splits.
enum GroupType {
  family,
  roommates,
  friends;

  static GroupType fromStorage(String? raw) => switch (raw?.toLowerCase()) {
        'family' => GroupType.family,
        'roommates' => GroupType.roommates,
        _ => GroupType.friends,
      };
}

/// Public lookup directory record stored at `user_directory/{emailLower}`.
/// Only exact-match `get` is permitted by Firestore Security Rules (no `list`).
class DirectoryUser {
  final String uid;
  final String name;
  final String emailLower;
  final int updatedAt;

  const DirectoryUser({
    required this.uid,
    required this.name,
    required this.emailLower,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'emailLower': emailLower.trim().toLowerCase(),
        'updatedAt': updatedAt,
      };

  factory DirectoryUser.fromMap(Map<String, dynamic> map) {
    final rawName = parseString(map['name']).trim();
    return DirectoryUser(
      uid: parseString(map['uid']),
      name: rawName.isNotEmpty ? rawName : 'Student',
      emailLower: parseString(map['emailLower']).trim().toLowerCase(),
      updatedAt: parseEpochMs(map['updatedAt']),
    );
  }
}

/// Membership record embedded inside [SpendGroup.members].
class GroupMember {
  final String uid;
  final String name;
  final String email;
  final String role; // 'owner' | 'member'
  final int joinedAt;

  const GroupMember({
    required this.uid,
    required this.name,
    required this.email,
    this.role = 'member',
    required this.joinedAt,
  });

  bool get isOwner => role == 'owner';

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'role': role,
        'joinedAt': joinedAt,
      };

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    final rawName = parseString(map['name']).trim();
    return GroupMember(
      uid: parseString(map['uid']),
      name: rawName.isNotEmpty ? rawName : 'Member',
      email: parseString(map['email']).trim(),
      role: parseString(map['role']).toLowerCase() == 'owner'
          ? 'owner'
          : 'member',
      joinedAt: parseEpochMs(map['joinedAt']),
    );
  }
}

/// Shared circle (`groups/{groupId}`) supporting Family, Roommates, or Friends.
class SpendGroup {
  final String id;
  final String name;
  final GroupType type;
  final String ownerUid;
  final String currencyCode;
  final String inviteCode;
  final double? monthlyBudget;
  final List<String> memberUids;
  final Map<String, GroupMember> members;
  final int createdAt;
  final int updatedAt;
  final bool isDeleted;

  const SpendGroup({
    required this.id,
    required this.name,
    required this.type,
    required this.ownerUid,
    this.currencyCode = CurrencyCatalog.defaultCode,
    required this.inviteCode,
    this.monthlyBudget,
    required this.memberUids,
    required this.members,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  SpendGroup copyWith({
    String? name,
    GroupType? type,
    String? currencyCode,
    String? inviteCode,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
    List<String>? memberUids,
    Map<String, GroupMember>? members,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return SpendGroup(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      ownerUid: ownerUid,
      currencyCode: currencyCode != null
          ? CurrencyCatalog.normalizeCode(currencyCode)
          : this.currencyCode,
      inviteCode: inviteCode ?? this.inviteCode,
      monthlyBudget:
          clearMonthlyBudget ? null : (monthlyBudget ?? this.monthlyBudget),
      memberUids: memberUids ?? this.memberUids,
      members: members ?? this.members,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'ownerUid': ownerUid,
        'currencyCode': CurrencyCatalog.normalizeCode(currencyCode),
        'inviteCode': inviteCode.toUpperCase(),
        'monthlyBudget': monthlyBudget,
        'memberUids': memberUids,
        'members': {
          for (final entry in members.entries) entry.key: entry.value.toMap(),
        },
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory SpendGroup.fromMap(Map<String, dynamic> map) {
    final rawUids = map['memberUids'];
    final memberUids = rawUids is List
        ? rawUids.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final membersMap = <String, GroupMember>{};
    final rawMembers = map['members'];
    if (rawMembers is Map) {
      for (final entry in rawMembers.entries) {
        if (entry.value is Map) {
          final parsed = GroupMember.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          );
          if (parsed.uid.isNotEmpty) {
            membersMap[parsed.uid] = parsed;
          }
        }
      }
    }

    final rawBudget = map['monthlyBudget'];
    final parsedBudget = rawBudget == null ? null : parseDouble(rawBudget);
    return SpendGroup(
      id: parseString(map['id']),
      name: parseString(map['name']).trim().isNotEmpty
          ? parseString(map['name']).trim()
          : 'Group',
      type: GroupType.fromStorage(parseNullableString(map['type'])),
      ownerUid: parseString(map['ownerUid']),
      currencyCode:
          CurrencyCatalog.normalizeCode(parseNullableString(map['currencyCode'])),
      inviteCode: parseString(map['inviteCode']).trim().toUpperCase(),
      monthlyBudget:
          (parsedBudget != null && parsedBudget > 0) ? parsedBudget : null,
      memberUids: memberUids,
      members: membersMap,
      createdAt: parseEpochMs(map['createdAt']),
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
    );
  }
}

/// Pending/resolved invitation stored at `group_invites/{inviteId}`.
class GroupInvite {
  final String id;
  final String groupId;
  final String groupName;
  final GroupType groupType;
  final String fromUid;
  final String fromName;
  final String fromEmail;
  final String toUid;
  final String toEmail;
  final String status; // 'pending' | 'accepted' | 'declined' | 'cancelled'
  final int createdAt;
  final int? respondedAt;

  const GroupInvite({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.groupType,
    required this.fromUid,
    required this.fromName,
    required this.fromEmail,
    required this.toUid,
    required this.toEmail,
    this.status = 'pending',
    required this.createdAt,
    this.respondedAt,
  });

  bool get isPending => status == 'pending';

  GroupInvite copyWith({
    String? status,
    int? respondedAt,
  }) {
    return GroupInvite(
      id: id,
      groupId: groupId,
      groupName: groupName,
      groupType: groupType,
      fromUid: fromUid,
      fromName: fromName,
      fromEmail: fromEmail,
      toUid: toUid,
      toEmail: toEmail,
      status: status ?? this.status,
      createdAt: createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'groupId': groupId,
        'groupName': groupName,
        'groupType': groupType.name,
        'fromUid': fromUid,
        'fromName': fromName,
        'fromEmail': fromEmail,
        'toUid': toUid,
        'toEmail': toEmail,
        'status': status,
        'createdAt': createdAt,
        'respondedAt': respondedAt,
      };

  factory GroupInvite.fromMap(Map<String, dynamic> map) {
    final rawResp = map['respondedAt'];
    return GroupInvite(
      id: parseString(map['id']),
      groupId: parseString(map['groupId']),
      groupName: parseString(map['groupName']),
      groupType: GroupType.fromStorage(parseNullableString(map['groupType'])),
      fromUid: parseString(map['fromUid']),
      fromName: parseString(map['fromName']),
      fromEmail: parseString(map['fromEmail']),
      toUid: parseString(map['toUid']),
      toEmail: parseString(map['toEmail']),
      status: parseString(map['status']).isNotEmpty
          ? parseString(map['status'])
          : 'pending',
      createdAt: parseEpochMs(map['createdAt']),
      respondedAt: rawResp == null ? null : parseEpochMs(rawResp),
    );
  }
}

/// One member's share inside a [SharedExpense].
class SharedExpenseShare {
  final String uid;
  final String name;
  final double amount;
  final bool settled;
  final bool syncedToPersonal;
  final String? personalTxId;

  const SharedExpenseShare({
    required this.uid,
    required this.name,
    required this.amount,
    this.settled = false,
    this.syncedToPersonal = false,
    this.personalTxId,
  });

  SharedExpenseShare copyWith({
    String? name,
    double? amount,
    bool? settled,
    bool? syncedToPersonal,
    String? personalTxId,
  }) {
    return SharedExpenseShare(
      uid: uid,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      settled: settled ?? this.settled,
      syncedToPersonal: syncedToPersonal ?? this.syncedToPersonal,
      personalTxId: personalTxId ?? this.personalTxId,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'amount': (amount * 100).round() / 100.0,
        'settled': settled,
        'syncedToPersonal': syncedToPersonal,
        'personalTxId': personalTxId,
      };

  factory SharedExpenseShare.fromMap(Map<String, dynamic> map) {
    return SharedExpenseShare(
      uid: parseString(map['uid']),
      name: parseString(map['name']),
      amount: parseDouble(map['amount']),
      settled: parseBool(map['settled']),
      syncedToPersonal: parseBool(map['syncedToPersonal']),
      personalTxId: parseNullableString(map['personalTxId']),
    );
  }
}

/// Shared expense / AA split record at `groups/{groupId}/shared_expenses/{id}`.
class SharedExpense {
  final String id;
  final String groupId;
  final String title;
  final String paidByUid;
  final String paidByName;
  final double totalAmount;
  final String currencyCode;
  final bool includeSc10;
  final bool includeSst6;
  final String splitMode; // 'equal' | 'custom'
  final String categoryKey;
  final String note;
  final DateTime date;
  final Map<String, SharedExpenseShare> shares;
  final int createdAt;
  final int updatedAt;
  final bool isDeleted;
  final bool isSettlement;

  const SharedExpense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.paidByUid,
    required this.paidByName,
    required this.totalAmount,
    this.currencyCode = CurrencyCatalog.defaultCode,
    this.includeSc10 = false,
    this.includeSst6 = false,
    this.splitMode = 'equal',
    this.categoryKey = 'food',
    this.note = '',
    required this.date,
    required this.shares,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSettlement = false,
  });

  /// Deterministic personal transaction ID ensuring idempotent 1-tap sync.
  String personalTxIdFor(String uid) => 'split_${id}_$uid';

  SharedExpense copyWith({
    String? title,
    double? totalAmount,
    String? currencyCode,
    bool? includeSc10,
    bool? includeSst6,
    String? splitMode,
    String? categoryKey,
    String? note,
    DateTime? date,
    Map<String, SharedExpenseShare>? shares,
    int? updatedAt,
    bool? isDeleted,
    bool? isSettlement,
  }) {
    return SharedExpense(
      id: id,
      groupId: groupId,
      title: title ?? this.title,
      paidByUid: paidByUid,
      paidByName: paidByName,
      totalAmount: totalAmount ?? this.totalAmount,
      currencyCode: currencyCode != null
          ? CurrencyCatalog.normalizeCode(currencyCode)
          : this.currencyCode,
      includeSc10: includeSc10 ?? this.includeSc10,
      includeSst6: includeSst6 ?? this.includeSst6,
      splitMode: splitMode ?? this.splitMode,
      categoryKey: categoryKey ?? this.categoryKey,
      note: note ?? this.note,
      date: date ?? this.date,
      shares: shares ?? this.shares,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSettlement: isSettlement ?? this.isSettlement,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'groupId': groupId,
        'title': title,
        'paidByUid': paidByUid,
        'paidByName': paidByName,
        'totalAmount': (totalAmount * 100).round() / 100.0,
        'currencyCode': CurrencyCatalog.normalizeCode(currencyCode),
        'includeSc10': includeSc10,
        'includeSst6': includeSst6,
        'splitMode': splitMode,
        'categoryKey': categoryKey,
        'note': note,
        'date': date.millisecondsSinceEpoch,
        'shares': {
          for (final entry in shares.entries) entry.key: entry.value.toMap(),
        },
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
        'isSettlement': isSettlement,
      };

  factory SharedExpense.fromMap(Map<String, dynamic> map) {
    final sharesMap = <String, SharedExpenseShare>{};
    final rawShares = map['shares'];
    if (rawShares is Map) {
      for (final entry in rawShares.entries) {
        if (entry.value is Map) {
          final parsed = SharedExpenseShare.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          );
          final key = parsed.uid.isNotEmpty ? parsed.uid : entry.key.toString();
          if (key.isNotEmpty) {
            sharesMap[key] = parsed;
          }
        }
      }
    }
    return SharedExpense(
      id: parseString(map['id']),
      groupId: parseString(map['groupId']),
      title: parseString(map['title']),
      paidByUid: parseString(map['paidByUid']),
      paidByName: parseString(map['paidByName']),
      totalAmount: parseDouble(map['totalAmount']),
      currencyCode:
          CurrencyCatalog.normalizeCode(parseNullableString(map['currencyCode'])),
      includeSc10: parseBool(map['includeSc10']),
      includeSst6: parseBool(map['includeSst6']),
      splitMode: parseString(map['splitMode']).toLowerCase() == 'custom'
          ? 'custom'
          : 'equal',
      categoryKey: parseString(map['categoryKey']).isNotEmpty
          ? parseString(map['categoryKey'])
          : 'food',
      note: parseString(map['note']),
      date: DateTime.fromMillisecondsSinceEpoch(parseEpochMs(map['date'])),
      shares: sharesMap,
      createdAt: parseEpochMs(map['createdAt']),
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
      isSettlement: parseBool(map['isSettlement']),
    );
  }
}

/// Directed transfer recommended to settle unsettled group balances.
class SettlementTransfer {
  final String fromUid;
  final String fromName;
  final String toUid;
  final String toName;
  final double amount;

  const SettlementTransfer({
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    required this.amount,
  });
}

/// Computes minimal debt-settlement transfers using exact integer sen math.
class GroupSettlementCalculator {
  const GroupSettlementCalculator._();

  /// Computes total amount paid per member excluding deleted & settlement rows.
  static Map<String, double> computeMemberPaidTotals(
    List<SharedExpense> expenses,
  ) {
    final senByUid = <String, int>{};
    for (final exp in expenses) {
      if (exp.isDeleted || exp.isSettlement) continue;
      final sen = (exp.totalAmount * 100).round();
      if (sen <= 0 || exp.paidByUid.isEmpty) continue;
      senByUid[exp.paidByUid] = (senByUid[exp.paidByUid] ?? 0) + sen;
    }
    return {
      for (final entry in senByUid.entries) entry.key: entry.value / 100.0,
    };
  }

  static List<SettlementTransfer> computeTransfers(
    List<SharedExpense> expenses,
    Map<String, GroupMember> members,
  ) {
    final balanceSen = <String, int>{};
    final nameMap = <String, String>{
      for (final m in members.values) m.uid: m.name,
    };

    for (final exp in expenses) {
      if (exp.isDeleted) continue;
      if (exp.paidByUid.isNotEmpty && exp.paidByName.isNotEmpty) {
        nameMap.putIfAbsent(exp.paidByUid, () => exp.paidByName);
      }
      for (final share in exp.shares.values) {
        if (share.uid.isNotEmpty && share.name.isNotEmpty) {
          nameMap.putIfAbsent(share.uid, () => share.name);
        }
        if (share.uid == exp.paidByUid || share.settled) continue;
        final sen = (share.amount * 100).round();
        if (sen <= 0) continue;
        balanceSen[exp.paidByUid] = (balanceSen[exp.paidByUid] ?? 0) + sen;
        balanceSen[share.uid] = (balanceSen[share.uid] ?? 0) - sen;
      }
    }

    final debtors = <MapEntry<String, int>>[];
    final creditors = <MapEntry<String, int>>[];
    for (final entry in balanceSen.entries) {
      if (entry.value < 0) {
        debtors.add(MapEntry(entry.key, -entry.value));
      } else if (entry.value > 0) {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <SettlementTransfer>[];
    int d = 0;
    int c = 0;
    while (d < debtors.length && c < creditors.length) {
      final debtor = debtors[d];
      final creditor = creditors[c];
      final settleSen =
          debtor.value < creditor.value ? debtor.value : creditor.value;
      if (settleSen > 0) {
        transfers.add(
          SettlementTransfer(
            fromUid: debtor.key,
            fromName: nameMap[debtor.key] ?? debtor.key,
            toUid: creditor.key,
            toName: nameMap[creditor.key] ?? creditor.key,
            amount: settleSen / 100.0,
          ),
        );
      }
      final remDebtor = debtor.value - settleSen;
      final remCreditor = creditor.value - settleSen;
      if (remDebtor == 0) {
        d++;
      } else {
        debtors[d] = MapEntry(debtor.key, remDebtor);
      }
      if (remCreditor == 0) {
        c++;
      } else {
        creditors[c] = MapEntry(creditor.key, remCreditor);
      }
    }

    return transfers;
  }
}
