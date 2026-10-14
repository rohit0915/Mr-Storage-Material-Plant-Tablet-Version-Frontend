import 'dart:async';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/network/api_client.dart';
import '../../freight_carriers/repository/freight_carriers_repository.dart';
import '../../project_details/repository/project_details_repository.dart';
import '../../shippers/repository/shippers_repository.dart';

/// Shared logistics form; field names match the vendor/carrier API contracts.
class LogisticsFormController extends GetxController {
  LogisticsFormController({
    required ApiClient apiClient,
    required this.carrier,
    this.recordId,
    Dio? geocoder,
  }) : vendors = ShippersRepository(apiClient: apiClient),
       carriers = FreightCarriersRepository(apiClient: apiClient),
       uploads = ProjectDetailsRepository(apiClient: apiClient),
       _geocoder = geocoder ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 10),
             ),
           ) {
    _geocoder.options.headers['Accept-Language'] = 'en-US,en;q=0.9';
    _geocoder.options.headers['User-Agent'] = 'SteelBuildingPlantPanel/1.0';
  }

  final bool carrier;
  final String? recordId;
  final ShippersRepository vendors;
  final FreightCarriersRepository carriers;
  final ProjectDetailsRepository uploads;
  final fields = <String, TextEditingController>{};
  final loading = false.obs, saving = false.obs, uploading = false.obs;
  final searching = false.obs;
  final error = ''.obs, searchError = ''.obs;
  final uploadProgress = 0.0.obs;
  final materials = <String>[].obs;
  final equipment = <Map<String, dynamic>>[].obs;
  final documents = <Map<String, dynamic>>[].obs;
  final addresses = <Map<String, dynamic>>[].obs;
  final Dio _geocoder;
  Timer? _searchDebounce;
  CancelToken? _searchCancelToken;
  bool _disposed = false;

  TextEditingController field(String key) =>
      fields.putIfAbsent(key, TextEditingController.new);
  String value(String key) => field(key).text.trim();
  void set(String key, dynamic value) =>
      field(key).text = (value ?? '').toString();

  Future<void> load() async {
    if (recordId == null) return;
    loading.value = true;
    error.value = '';
    try {
      final data = carrier
          ? await carriers.detail(recordId!)
          : await vendors.detail(recordId!);
      final nested = data[carrier ? 'carrier' : 'vendor'];
      final record = nested is Map ? Map<String, dynamic>.from(nested) : data;
      if (_disposed) return;
      for (final key in [
        'contactName',
        'email',
        'phone',
        'serviceType',
        'serviceArea',
        'yearsWithCompany',
        'serviceCategory',
        'vendorType',
        'internalNotes',
      ]) {
        set(key, record[key]);
      }
      set('name', record[carrier ? 'carrierName' : 'vendorName']);
      set('code', record[carrier ? 'carrierCode' : 'vendorCode']);
      final address = record['address'];
      if (address is Map) {
        for (final key in [
          'placeNumber',
          'streetAddress',
          'landmark',
          'city',
          'state',
          'postalCode',
        ]) {
          set(key, address[key]);
        }
        final gps = address['gpsCoordinates'];
        set(
          'gpsCoordinates',
          gps is Map ? '${gps['lat']}, ${gps['lng']}' : gps,
        );
      }
      materials.assignAll(
        (record['materialTypes'] as List? ?? []).map((e) => e.toString()),
      );
      documents.assignAll(
        (record['documents'] as List? ?? []).whereType<Map>().map(
          (e) => Map<String, dynamic>.from(e),
        ),
      );
      equipment.assignAll(
        (record['fleetEquipment'] as List? ?? []).whereType<Map>().map(
          (e) => <String, dynamic>{
            'equipmentName': e['equipmentName'],
            'quantity': e['quantity'],
          },
        ),
      );
      final capacity = record['fleetCapacity'];
      if (capacity is Map) {
        for (final key in [
          'totalVehicleCount',
          'maximumLoadCapacity',
          'averageFleetAge',
        ]) {
          set(key, capacity[key]);
        }
      }
    } catch (e) {
      if (!_disposed) error.value = 'Unable to load record: $e';
    } finally {
      if (!_disposed) loading.value = false;
    }
  }

  static Map<String, double>? coordinates(String text) {
    final parts = text.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      return null;
    }
    return {'lat': lat, 'lng': lng};
  }

  Map<String, dynamic> payload() {
    final address = <String, dynamic>{
      for (final key in [
        'placeNumber',
        'streetAddress',
        'landmark',
        'city',
        'state',
        'postalCode',
      ])
        key: value(key),
      'gpsCoordinates': coordinates(value('gpsCoordinates')),
    };
    return {
      carrier ? 'carrierName' : 'vendorName': value('name'),
      if (value('code').isNotEmpty)
        carrier ? 'carrierCode' : 'vendorCode': value('code'),
      for (final key in ['contactName', 'email', 'phone', 'internalNotes'])
        key: value(key),
      'address': address,
      'documents': documents
          .map(
            (d) => {
              'name': d['name'],
              'url': d['url'],
              if (d['size'] != null) 'size': d['size'],
            },
          )
          .toList(),
      if (carrier) ...{
        'serviceType': value('serviceType'),
        'serviceArea': value('serviceArea'),
        'fleetEquipment': equipment
            .map(
              (e) => {
                'equipmentName': e['equipmentName'],
                'quantity': int.parse(e['quantity'].toString()),
              },
            )
            .toList(),
        'fleetCapacity': {
          'totalVehicleCount': int.parse(value('totalVehicleCount')),
          'maximumLoadCapacity': num.parse(value('maximumLoadCapacity')),
          'averageFleetAge': num.parse(value('averageFleetAge')),
        },
      } else ...{
        'yearsWithCompany': num.parse(value('yearsWithCompany')),
        'serviceCategory': value('serviceCategory'),
        'vendorType': value('vendorType'),
        'materialTypes': materials.toList(),
      },
    };
  }

  Future<bool> save() async {
    if (saving.value || uploading.value || loading.value) return false;
    if (!carrier && materials.isEmpty) {
      error.value = 'Select at least one material type.';
      return false;
    }
    if (carrier &&
        (equipment.isEmpty ||
            equipment.any(
              (e) =>
                  (e['equipmentName'] ?? '').toString().isEmpty ||
                  (int.tryParse(e['quantity'].toString()) ?? 0) < 1,
            ))) {
      error.value = 'Add equipment and enter a quantity of at least 1.';
      return false;
    }
    saving.value = true;
    error.value = '';
    try {
      final body = payload();
      if (carrier) {
        if (recordId == null) {
          await carriers.create(body);
        } else {
          await carriers.update(recordId!, body);
        }
      } else {
        if (recordId == null) {
          await vendors.create(body);
        } else {
          await vendors.update(recordId!, body);
        }
      }
      return true;
    } catch (e) {
      if (!_disposed) error.value = 'Unable to save: $e';
      return false;
    } finally {
      if (!_disposed) saving.value = false;
    }
  }

  void onStreetAddressChanged(String query) {
    _searchDebounce?.cancel();
    _searchCancelToken?.cancel();
    _searchCancelToken = null;
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      addresses.clear();
      searchError.value = '';
      searching.value = false;
      return;
    }
    searching.value = true;
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      await searchAddressForQuery(trimmed);
    });
  }

  Future<void> searchAddressForQuery(String query, {bool immediate = false}) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      addresses.clear();
      searchError.value = '';
      searching.value = false;
      return;
    }
    _searchCancelToken?.cancel();
    final token = CancelToken();
    _searchCancelToken = token;
    searching.value = true;
    searchError.value = '';
    try {
      final response = await _geocoder.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': trimmed,
          'format': 'json',
          'limit': 5,
          'addressdetails': 1,
          'countrycodes': 'us,ca',
          'accept-language': 'en-US,en;q=0.9',
        },
        cancelToken: token,
      );
      if (_disposed || token.isCancelled) return;
      final data = response.data;
      if (data is! List) {
        addresses.clear();
        return;
      }
      if (identical(_searchCancelToken, token)) {
        addresses.assignAll(
          data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
        );
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      if (!_disposed && identical(_searchCancelToken, token)) {
        addresses.clear();
      }
    } finally {
      if (!_disposed && identical(_searchCancelToken, token)) {
        searching.value = false;
      }
    }
  }

  Future<void> searchAddress() async {
    _searchDebounce?.cancel();
    await searchAddressForQuery(value('streetAddress'), immediate: true);
  }

  void selectAddress(Map<String, dynamic> result) {
    final address = result['address'];
    if (address is Map) {
      final houseNum = (address['house_number'] ?? '').toString();
      final road = (address['road'] ??
              address['street'] ??
              address['pedestrian'] ??
              address['suburb'] ??
              address['neighbourhood'] ??
              '')
          .toString();
      final fullStreet = [
        if (houseNum.isNotEmpty) houseNum,
        if (road.isNotEmpty) road,
      ].join(' ');

      set('placeNumber', houseNum);
      set(
        'streetAddress',
        fullStreet.isNotEmpty
            ? fullStreet
            : (result['display_name'] ?? '').toString(),
      );
      set(
        'city',
        (address['city'] ??
                address['town'] ??
                address['village'] ??
                address['county'] ??
                address['hamlet'] ??
                '')
            .toString(),
      );
      set(
        'state',
        (address['state'] ??
                address['region'] ??
                address['state_district'] ??
                '')
            .toString(),
      );
      set('postalCode', (address['postcode'] ?? '').toString());
      set('country', (address['country'] ?? 'United States').toString());
    } else {
      set('streetAddress', (result['display_name'] ?? '').toString());
    }
    final lat = result['lat'];
    final lon = result['lon'];
    if (lat != null && lon != null) {
      set('gpsCoordinates', '$lat, $lon');
    }
    addresses.clear();
    searchError.value = '';
  }

  Future<void> selectMapPoint(double latitude, double longitude) async {
    set(
      'gpsCoordinates',
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
    );
    searching.value = true;
    try {
      final response = await _geocoder.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': latitude,
          'lon': longitude,
          'format': 'json',
          'addressdetails': 1,
        },
      );
      if (_disposed) return;
      final data = response.data;
      if (data is Map) {
        selectAddress(Map<String, dynamic>.from(data));
      }
    } catch (_) {
      // Ignore geocoding failure on tap
    } finally {
      if (!_disposed) searching.value = false;
    }
  }

  Future<void> usePinAddress() async {
    final original = value('gpsCoordinates');
    final gps = coordinates(original);
    if (gps == null || searching.value) {
      if (gps == null) {
        searchError.value = 'Select a location on the map first.';
      }
      return;
    }
    searching.value = true;
    searchError.value = '';
    try {
      final response = await _geocoder.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': gps['lat'],
          'lon': gps['lng'],
          'format': 'json',
          'addressdetails': 1,
        },
      );
      if (_disposed || value('gpsCoordinates') != original) return;
      final data = response.data;
      if (data is! Map || data['address'] is! Map) {
        searchError.value =
            'No address found for this location. Enter it manually.';
        return;
      }
      selectAddress(Map<String, dynamic>.from(data));
      // Keep the exact location the user selected, rather than the nearest road's coordinates.
      set('gpsCoordinates', original);
    } catch (_) {
      if (!_disposed) {
        searchError.value =
            'Address lookup unavailable. Enter the address manually.';
      }
    } finally {
      if (!_disposed) searching.value = false;
    }
  }

  Future<void> pickDocuments() async {
    if (uploading.value || saving.value) return;
    uploading.value = true;
    error.value = '';
    uploadProgress.value = 0;
    try {
      final picked = await FilePicker.pickFiles();
      if (picked.isEmpty || _disposed) return;
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          throw Exception('Cannot read ${file.name}');
        }
        final type = switch (file.name.split('.').last.toLowerCase()) {
          'pdf' => 'application/pdf',
          'png' => 'image/png',
          'jpg' || 'jpeg' => 'image/jpeg',
          'txt' => 'text/plain',
          'docx' =>
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          'xlsx' =>
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          _ => 'application/octet-stream',
        };
        final signed = await uploads.createPresignedUpload(
          fileName: file.name,
          fileType: type,
          folder: 'logistics',
        );
        final uploadUrl = signed['uploadUrl'], fileUrl = signed['fileUrl'];
        if (uploadUrl is! String || fileUrl is! String) {
          throw Exception('Upload URL missing');
        }
        await uploads.uploadToPresignedUrl(
          uploadUrl: uploadUrl,
          bytes: bytes,
          contentType: type,
          onProgress: (sent, total) {
            if (!_disposed && total > 0) uploadProgress.value = sent / total;
          },
        );
        if (_disposed) return;
        documents.add({
          'name': file.name,
          'url': fileUrl,
          'size': bytes.length,
        });
      }
    } catch (e) {
      if (!_disposed) error.value = 'Unable to upload document: $e';
    } finally {
      if (!_disposed) uploading.value = false;
    }
  }

  @override
  void onClose() {
    _disposed = true;
    _searchDebounce?.cancel();
    _searchCancelToken?.cancel();
    _geocoder.close(force: true);
    for (final c in fields.values) {
      c.dispose();
    }
    super.onClose();
  }
}
