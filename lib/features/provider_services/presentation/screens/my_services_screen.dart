
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../services/data/models/service_model.dart';
import '../../../services/data/repositories/service_repository.dart';
import 'add_service_screen.dart';
import 'edit_service_screen.dart';
import '../../../services/presentation/providers/service_provider.dart';
import '../../../services/presentation/widgets/service_image.dart';
import 'service_availability_screen.dart';

final myServicesProvider = FutureProvider<List<ServiceModel>>((ref) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    return [];
  }

  final repository = ref.watch(serviceRepositoryProvider);

  return repository.getMyServices(user.id);
});

class MyServicesScreen extends ConsumerWidget {
  const MyServicesScreen({super.key});

  void _openAddService(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddServiceScreen(),
      ),
    );
  }

  void _openEditService(
      BuildContext context,
      ServiceModel service,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditServiceScreen(service: service),
      ),
    );
  }

  void _openServiceAvailability(
      BuildContext context,
      ServiceModel service,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceAvailabilityScreen(service: service),
      ),
    );
  }

  Future<void> _updateServiceStatus(
      BuildContext context,
      WidgetRef ref,
      ServiceModel service,
      bool isActive,
      ) async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) return;

    try {
      await ref.read(serviceRepositoryProvider).updateServiceStatus(
        serviceId: service.id,
        providerId: user.id,
        isActive: isActive,
      );

      ref.invalidate(myServicesProvider);
      ref.invalidate(servicesByCategoryProvider);
      ref.invalidate(allActiveServicesProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive
                ? 'Service activated successfully!'
                : 'Service deactivated successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update service status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteService(
      BuildContext context,
      WidgetRef ref,
      ServiceModel service,
      ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Service?'),
          content: Text(
            'Are you sure you want to delete "${service.title}"? '
                'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) return;

    try {
      await ref.read(serviceRepositoryProvider).deleteService(
        serviceId: service.id,
        providerId: user.id,
      );

      ref.invalidate(myServicesProvider);
      ref.invalidate(servicesByCategoryProvider);
      ref.invalidate(allActiveServicesProvider);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete service: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(myServicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Services'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddService(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
      ),
      body: servicesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unable to load your services.'),
              TextButton(
                onPressed: () {
                  ref.invalidate(myServicesProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (services) {
          if (services.isEmpty) {
            return const Center(
              child: Text('You have not added any services yet.'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myServicesProvider);
              await ref.read(myServicesProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: services.length,
              separatorBuilder: (_, _) =>
              const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final service = services[index];

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ServiceImage(
                            imageUrl: service.imageUrl,
                            width: 70,
                            height: 70,
                            placeholderIconSize: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '৳${service.price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Color(0xFF059669),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                service.isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  color: service.isActive
                                      ? Colors.green
                                      : Colors.red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Flexible(
                                    child: Text(
                                      'Visible to customers',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: service.isActive,
                                    activeThumbColor:
                                    const Color(0xFF059669),
                                    onChanged: (value) {
                                      _updateServiceStatus(
                                        context,
                                        ref,
                                        service,
                                        value,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'availability') {
                              _openServiceAvailability(
                                context,
                                service,
                              );
                            } else if (value == 'edit') {
                              _openEditService(context, service);
                            } else if (value == 'delete') {
                              _deleteService(context, ref, service);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'availability',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_month_outlined,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Manage Availability'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 8),
                                  Text('Delete'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
