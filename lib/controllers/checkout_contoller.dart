import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'cart_controller.dart';

class CheckoutController extends GetxController {
  final CartController cartController = Get.find<CartController>();

  // تعريف كائنات الفايربيس الأساسية
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  double subTotal = 0.0;

  // متغيرات تفاعلية لتخزين اختيارات المستخدم
  var selectedDelivery = "Select Method".obs;
  var deliveryCost = 0.0.obs;

  var selectedPayment = "MasterCard".obs;
  var promoCode = "Pick discount".obs;
  var discountPercentage = 0.0.obs;

  // حساب التكلفة الكلية النهائية تلقائياً (السعر من السلة + التوصيل - الخصم)
  double get totalCost {
    double discountAmount = subTotal * discountPercentage.value;
    double finalCost = subTotal + deliveryCost.value - discountAmount;
    return finalCost < 0 ? 0.0 : finalCost; // ضمان عدم ظهور قيم سالبة
  }

  void updateDelivery(String method, double cost) {
    selectedDelivery.value = method;
    deliveryCost.value = cost;
  }

  void applyPromoCode(String code, double discount) {
    promoCode.value = code;
    discountPercentage.value = discount;
  }

  // 🟢 دالة إرسال الطلب وحفظه في الفايربيس (Firestore)
  Future<bool> placeOrderToFirebase() async {
    // 1. التحقق من اختيار طريقة الشحن
    if (selectedDelivery.value == "Select Method" || deliveryCost.value == 0.0 && selectedDelivery.value != "Standard") {
      EasyLoading.showInfo("Please select a delivery method first");
      return false;
    }

    // 2. التحقق من وجود منتجات في السلة
    if (cartController.cartItems.isEmpty) {
      EasyLoading.showError("Your cart is empty!");
      return false;
    }

    EasyLoading.show(status: 'Placing your order...');

    try {
      // جلب الـ UID الخاص بالمستخدم الحالي من الفايربيس
      String userId = _auth.currentUser?.uid ?? "guest_user";

      // تجهيز قائمة المنتجات وتحويلها لـ List of Maps متوافقة مع Firestore
      List<Map<String, dynamic>> itemsList = cartController.cartItems.map((item) {
        final double unitPrice = double.tryParse(item.product?.unitPrice.toString() ?? '0') ?? 0.0;
        return {
          'product_id': item.id,
          'product_name': item.product?.name ?? '',
          'quantity': item.quantity ?? 1,
          'unit_price': unitPrice,
          'thumbnail': item.thumbnail ?? '',
        };
      }).toList();

      // بناء جسم الوثيقة (Document) بالكامل
      Map<String, dynamic> orderData = {
        'user_id': userId,
        'items': itemsList,
        'subtotal': subTotal,
        'delivery_method': selectedDelivery.value,
        'delivery_cost': deliveryCost.value,
        'payment_method': selectedPayment.value,
        'promo_code': promoCode.value,
        'discount_percentage': discountPercentage.value,
        'total_cost': double.parse(totalCost.toStringAsFixed(2)),
        'order_status': 'Pending', // حالة الطلب المبدئية
        'created_at': FieldValue.serverTimestamp(), // توقيت السيرفر لـ Firebase
      };

      // الحفظ في كولكشن orders بـ ID عشوائي وتلقائي
      await _firestore.collection('orders').add(orderData);

      // تفريغ السلة محلياً بعد نجاح العملية
      cartController.clearCart();

      // إعادة تهيئة خيارات الـ checkout الافتراضية
      resetCheckout();

      EasyLoading.showSuccess("Order Placed Successfully!");
      return true;

    } catch (e) {
      print("Firebase Order Error: $e");
      EasyLoading.showError("Failed to place order. Try again.");
      return false;
    }
  }

  // دالة لإعادة تهيئة البيانات بعد نجاح الطلب
  void resetCheckout() {
    selectedDelivery.value = "Select Method";
    deliveryCost.value = 0.0;
    selectedPayment.value = "MasterCard";
    promoCode.value = "Pick discount";
    discountPercentage.value = 0.0;
  }
}