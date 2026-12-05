class UserModel {
  final int userID;
  final String userEmail;
  final String userName;
  final String userRole;
  final String? userContact;
  final bool isVerify;
  final String accountStatus;
  final String? userMatricNo;
  final String? userMatricCard;

  UserModel({
    required this.userID,
    required this.userEmail,
    required this.userName,
    required this.userRole,
    this.userContact,
    required this.isVerify,
    this.accountStatus = 'Active',
    this.userMatricNo,
    this.userMatricCard,
  });

  /// False when the admin has deactivated the account.
  bool get isActive => accountStatus.toLowerCase() != 'inactive';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final verify = json['IsVerify'];

    return UserModel(
      userID: json['UserID'] is int
          ? json['UserID'] as int
          : int.tryParse(json['UserID']?.toString() ?? '') ?? 0,
      userEmail: json['UserEmail']?.toString() ?? '',
      userName: json['UserName']?.toString() ?? '',
      userRole: json['UserRole']?.toString() ?? '',
      userContact: json['UserContact']?.toString(),
      isVerify: verify == true || verify == 1 || verify?.toString() == '1',
      // Users saved on the phone before this update have no AccountStatus.
      accountStatus: json['AccountStatus']?.toString() ?? 'Active',
      userMatricNo: json['UserMatricNo']?.toString(),
      userMatricCard: json['UserMatricCard']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'UserID': userID,
      'UserEmail': userEmail,
      'UserName': userName,
      'UserRole': userRole,
      'UserContact': userContact,
      'IsVerify': isVerify,
      'AccountStatus': accountStatus,
      'UserMatricNo': userMatricNo,
      'UserMatricCard': userMatricCard,
    };
  }
}
