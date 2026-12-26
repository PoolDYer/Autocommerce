import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/catalog_models.dart';

/// Adaptador real de catálogo y almacenamiento de imágenes en Supabase.
final class SupabaseCatalogRepository implements CatalogRepository {
  const SupabaseCatalogRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  List<ProductCategory> loadCategories() => const [];

  @override
  List<CatalogProduct> loadProducts() => const [];

  @override
  Future<
    Result<({List<ProductCategory> categories, List<CatalogProduct> products})>
  >
  fetchCatalog(String businessId) async {
    if (businessId.isEmpty) {
      return const Success((categories: [], products: []));
    }
    try {
      final catRows = await _client
          .from('categories')
          .select('id, name, position')
          .eq('business_id', businessId)
          .order('position');

      final prodRows = await _client
          .from('products')
          .select(
            'id, category_id, name, description, price_minor, available, image_url',
          )
          .eq('business_id', businessId)
          .eq('active', true)
          .order('created_at', ascending: false);

      final categories = [
        for (final row in catRows)
          ProductCategory(
            id: row['id'] as String,
            name: row['name'] as String,
            position: (row['position'] as num?)?.toInt() ?? 0,
          ),
      ];

      final products = <CatalogProduct>[];
      for (final row in prodRows) {
        String? resolvedImage = row['image_url'] as String?;
        if (resolvedImage != null &&
            resolvedImage.isNotEmpty &&
            !resolvedImage.startsWith('http')) {
          try {
            resolvedImage = await _client.storage
                .from('product-images')
                .createSignedUrl(resolvedImage, 3600);
          } on Exception {
            resolvedImage = null;
          }
        }
        products.add(
          CatalogProduct(
            id: row['id'] as String,
            categoryId: row['category_id'] as String,
            name: row['name'] as String,
            description: (row['description'] as String?) ?? '',
            priceMinor: (row['price_minor'] as num).toInt(),
            available: (row['available'] as bool?) ?? true,
            imageUrl: resolvedImage,
          ),
        );
      }

      return Success((categories: categories, products: products));
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo cargar el catálogo.'));
    }
  }

  @override
  Future<Result<ProductCategory>> createCategory({
    required String businessId,
    required String name,
    required int position,
  }) async {
    try {
      final row = await _client
          .from('categories')
          .insert({
            'business_id': businessId,
            'name': name.trim(),
            'position': position,
          })
          .select('id, name, position')
          .single();
      return Success(
        ProductCategory(
          id: row['id'] as String,
          name: row['name'] as String,
          position: (row['position'] as num).toInt(),
        ),
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo crear la categoría.'));
    }
  }

  @override
  Future<Result<void>> deleteCategory({
    required String businessId,
    required String categoryId,
  }) async {
    try {
      await _client
          .from('categories')
          .delete()
          .eq('id', categoryId)
          .eq('business_id', businessId);
      return const Success(null);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo eliminar la categoría.'),
      );
    }
  }

  @override
  Future<Result<CatalogProduct>> createProduct({
    required String businessId,
    required String categoryId,
    required String name,
    required String description,
    required int priceMinor,
    String? imageUrl,
  }) async {
    try {
      final row = await _client
          .from('products')
          .insert({
            'business_id': businessId,
            'category_id': categoryId,
            'name': name.trim(),
            'description': description.trim(),
            'price_minor': priceMinor,
            'available': true,
            'active': true,
            'image_url': imageUrl,
          })
          .select(
            'id, category_id, name, description, price_minor, available, image_url',
          )
          .single();
      return Success(
        CatalogProduct(
          id: row['id'] as String,
          categoryId: row['category_id'] as String,
          name: row['name'] as String,
          description: (row['description'] as String?) ?? '',
          priceMinor: (row['price_minor'] as num).toInt(),
          available: (row['available'] as bool?) ?? true,
          imageUrl: row['image_url'] as String?,
        ),
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo crear el producto.'));
    }
  }

  @override
  Future<Result<CatalogProduct>> updateProduct({
    required String businessId,
    required CatalogProduct product,
  }) async {
    try {
      await _client
          .from('products')
          .update({
            'category_id': product.categoryId,
            'name': product.name.trim(),
            'description': product.description.trim(),
            'price_minor': product.priceMinor,
            'available': product.available,
            if (product.imageUrl != null &&
                !product.imageUrl!.startsWith('http'))
              'image_url': product.imageUrl,
          })
          .eq('id', product.id)
          .eq('business_id', businessId);
      return Success(product);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo actualizar el producto.'),
      );
    }
  }

  @override
  Future<Result<void>> deleteProduct({
    required String businessId,
    required String productId,
  }) async {
    try {
      await _client
          .from('products')
          .update({'active': false, 'available': false})
          .eq('id', productId)
          .eq('business_id', businessId);
      return const Success(null);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(NetworkAppError('No se pudo eliminar el producto.'));
    }
  }

  @override
  Future<Result<String>> uploadProductImage({
    required String businessId,
    required String fileName,
    required List<int> bytes,
    required String contentType,
  }) async {
    try {
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storagePath =
          '$businessId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await _client.storage
          .from('product-images')
          .uploadBinary(
            storagePath,
            Uint8List.fromList(bytes),
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );
      return Success(storagePath);
    } on StorageException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo subir la imagen del producto.'),
      );
    }
  }
}
