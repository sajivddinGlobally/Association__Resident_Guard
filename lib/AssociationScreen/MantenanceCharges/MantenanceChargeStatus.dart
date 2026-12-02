import 'package:flutter/material.dart';

import 'mmc/MmcCollectionScreen.dart';

/// MMC (Monthly Service Charges) - Collection screen.
/// Class ka naam wahi rakha hai taaki Home / baaki jagah se navigation same rahe.
/// Nayi screen: poori society ka collection + saare flats (paid / unpaid / no bill).
class MantenanceChargeStatus extends StatelessWidget {
  const MantenanceChargeStatus({super.key});

  @override
  Widget build(BuildContext context) => const MmcCollectionScreen();
}
