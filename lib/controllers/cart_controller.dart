
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../core/localization/storaged_services.dart';
import '../core/constant/api_contants.dart';
import '../data/models/cart_model.dart';

class CartController extends GetxController {
  CartResponse? cartData;

  List<CartItem> cartItems = [];

  String? get token => Get.find<StorageService>().read('token');


  Future<void> fetchCart() async {
    if (token == null) return;
    EasyLoading.show(status: 'Updating...');
    try {
      var response = await http.get(
        Uri.parse(ApiConstants.getCart),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(response.body);

        if (jsonResponse['status'] == true) {
          cartData = CartResponse.fromJson(jsonResponse);

          // ✅ الحل هنا: نقوم بتفريغ القائمة وإعادة تعبئتها بدلاً من مساواتها مباشرة
          cartItems.clear();
          if (cartData?.cart != null) {
            cartItems.addAll(cartData!.cart!);
          }

          print("Cart Updated: ${cartItems.length} items");
        }
      }
    } catch (e) {
      print("Error Fetching Cart: $e");
    } finally {
      update(); // تأكدي أن هذا السطر يتم تنفيذه دائماً
      EasyLoading.dismiss();
    }
  }
  Future<void> addToCart(int? productId, {int quantity = 1}) async {
    if (productId == null) return;

    EasyLoading.show(status: 'Adding to cart...');

    try {
      final response = await http.post(
        Uri.parse(ApiConstants.addToCart),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: {
          'product_id': productId.toString(),
          'quantity': quantity.toString(),
        },
      );

      var data = json.decode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        EasyLoading.showSuccess(data['message'] ?? "Added Successfully!");

        // Refresh the cart data to show updated prices and items
        await fetchCart();
      } else {
        EasyLoading.showError(data['message'] ?? "Failed to add");
      }
    } catch (e) {
      print("Add to Cart Error: $e");
      EasyLoading.showError("Connection Error");
    } finally {
      update();
    }
  }
  Future<void> updateCartQuantity(int? cartId, int newQuantity) async {
    if (cartId == null || newQuantity < 1) return;
    EasyLoading.show(status: 'Updating...');
    try {
      final response = await http.put(
        Uri.parse(ApiConstants.updateItemInCart),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: {
          'key': cartId.toString(), // The ID of the item in the cart
          'quantity': newQuantity.toString(),
        },
      );

      var data = json.decode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        // Refresh cart to get new totals and prices
        await fetchCart();
        EasyLoading.dismiss();
        // 2. CRITICAL: Manually trigger the UI rebuild
        update();


      } else {
        EasyLoading.showError(data['message'] ?? "Update failed");
      }
    } catch (e) {
      print("Update Cart Error: $e");
      EasyLoading.showError("Connection Error");
    } finally {
      update();
    }
  }void incrementQuantity(CartItem item) {
    int newQty = (item.quantity ?? 1) + 1;

    item.quantity = newQty;
    update();

    updateCartQuantity(item.id, newQty);
  }

  void decrementQuantity(CartItem item) {
    if ((item.quantity ?? 1) > 1) {
      int newQty = (item.quantity ?? 1) - 1;

      item.quantity = newQty;
      update();

      updateCartQuantity(item.id, newQty);
    } else {
      EasyLoading.showInfo("Minimum quantity is 1");
    }
  }

  Future<void> deleteFromCart(int? cartId) async {
    if (cartId == null) return;

    EasyLoading.show(status: 'Removing item...');

    try {
      final response = await http.delete(
        Uri.parse(ApiConstants.removeItem),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: {
          'key': cartId.toString(),
        },
      );

      var data = json.decode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        // 1. Refresh the local list immediately from the server
        await fetchCart();

        // 2. Notify the UI
        update();

        EasyLoading.showSuccess(data['message'] ?? "Deleted Successfully");
      } else {
        EasyLoading.showError(data['message'] ?? "Failed to delete");
      }
    } catch (e) {
      print("Delete Error: $e");
      EasyLoading.showError("Connection Error");
    } finally {
      update();
    }
  }
  void clearCart() {
    cartItems.clear();
    update();
  }
  int get totalItemsCount => cartItems.length;

  double get finalTotalCost {
    double total = 0.0;
    for (var item in cartItems) {
      double unitPrice = double.tryParse(item.product?.unitPrice.toString() ?? '0') ?? 0.0;
      int quantity = item.quantity ?? 1;
      total += (unitPrice * quantity);
    }
    return total;
  }}