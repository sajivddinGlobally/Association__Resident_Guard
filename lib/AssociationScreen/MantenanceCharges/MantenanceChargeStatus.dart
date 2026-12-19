import 'package:flutter/material.dart';

import 'mmc/assoc/mmc_assoc_home_screen.dart';

/// MMC (Monthly Service Charges) - Association app ki main MMC screen.
/// Class ka naam wahi rakha hai taaki Home / baaki jagah se navigation same rahe.
/// 16 Dec 2026: naya design (website jaisa) - Dashboard · Verification · Receipts · Payment Details · Collection · Old Records.
/// Purani Collection screen "Collection" tab se khulti hai.
class MantenanceChargeStatus extends StatelessWidget {
  final String initialTab;
  final String initialStatus;
  const MantenanceChargeStatus({
    super.key,
    this.initialTab = MmcAssocTab.dashboard,
    this.initialStatus = 'all',
  });

  @override
  Widget build(BuildContext context) =>
      MmcAssocHomeScreen(initialTab: initialTab, initialStatus: initialStatus);
}
