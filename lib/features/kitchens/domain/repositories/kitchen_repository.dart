import '../../../../core/errors/result.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../models/kitchen.dart';

abstract interface class KitchenRepository {
  Future<Result<List<Kitchen>>> discoverKitchens({
    required String addressId,
    String? query,
    bool vegOnly = false,
  });

  Future<Result<List<MenuItem>>> getKitchenMenu({
    required String kitchenId,
    required String kitchenName,
  });

  Future<Result<List<MenuItem>>> searchMenuItems({
    required String addressId,
    required String query,
    bool vegOnly = false,
  });

  Future<Result<List<HostelAddress>>> listAddresses();

  Future<Result<List<HostelAddress>>> saveAddress(
    HostelAddress address, {
    bool isNew = false,
  });
}
