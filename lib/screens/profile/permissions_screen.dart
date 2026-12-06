import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../app_colours.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _isLoading = true;
  PermissionStatus _notificationStatus = PermissionStatus.denied;
  PermissionStatus _photosStatus = PermissionStatus.denied;
  PermissionStatus _cameraStatus = PermissionStatus.denied;

  @override
  void initState() {
    super.initState();
    _checkAll();
  }

  Future<void> _checkAll() async {
    setState(() => _isLoading = true);
    final notification = await Permission.notification.status;
    final photos = await Permission.photos.status;
    final camera = await Permission.camera.status;
    if (!mounted) return;
    setState(() {
      _notificationStatus = notification;
      _photosStatus = photos;
      _cameraStatus = camera;
      _isLoading = false;
    });
  }

  Future<void> _handlePermission(
      Permission permission, PermissionStatus current) async {
    if (current.isPermanentlyDenied) {
      // The app can no longer ask: send them to the system settings.
      await openAppSettings();
      // Re-check when they come back.
      await _checkAll();
      return;
    }
    final result = await permission.request();
    if (!mounted) return;
    setState(() {
      if (permission == Permission.notification) {
        _notificationStatus = result;
      } else if (permission == Permission.photos) {
        _photosStatus = result;
      } else {
        _cameraStatus = result;
      }
    });
    if (result.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Permission not allowed. '
                'You can change it here any time.')),
      );
    }
  }

  String _statusText(PermissionStatus status) {
    if (status.isGranted) return 'Allowed';
    if (status.isLimited) return 'Limited';
    if (status.isPermanentlyDenied) return 'Blocked';
    if (status.isRestricted) return 'Restricted';
    return 'Not allowed';
  }

  Color _statusColour(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return Colors.green;
    }
    if (status.isPermanentlyDenied) return Colors.redAccent;
    return AppColors.textSecondary;
  }

  Widget _permissionTile({
    required IconData icon,
    required String title,
    required String description,
    required Permission permission,
    required PermissionStatus status,
  }) {
    final actionLabel =
        status.isPermanentlyDenied ? 'Open Settings' : 'Allow';
    final canChange = !status.isGranted && !status.isLimited;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryOrange),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColour(status).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusText(status),
                  style: TextStyle(
                    color: _statusColour(status),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (canChange) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primaryOrange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _handlePermission(permission, status),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Permissions',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textPrimary),
            onPressed: _checkAll,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOrange,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'These permissions let the app send you booking updates, '
                        'and let you add photos of your horses. '
                        'On the web version your browser asks for some of these '
                        'itself — if a button does nothing here, check the '
                        'browser\'s site settings for this page.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _permissionTile(
                      icon: Icons.notifications_outlined,
                      title: 'Notifications',
                      description:
                          'Booking confirmations, reminders and yard announcements.',
                      permission: Permission.notification,
                      status: _notificationStatus,
                    ),
                    _permissionTile(
                      icon: Icons.photo_library_outlined,
                      title: 'Photos',
                      description:
                          'Choose photos from your library for your horses.',
                      permission: Permission.photos,
                      status: _photosStatus,
                    ),
                    _permissionTile(
                      icon: Icons.camera_alt_outlined,
                      title: 'Camera',
                      description:
                          'Take a photo of a horse straight from the app.',
                      permission: Permission.camera,
                      status: _cameraStatus,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}