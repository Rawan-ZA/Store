import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../data/models/order_model.dart'; // 👈 تأكدي من مسار الموديل في مشروعك

class OrderController extends GetxController {
  bool isLoading = false;
  List<OrderModel> ordersList = [];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void onInit() {
    super.onInit();
    fetchUserOrders(); // جلب الطلبات تلقائياً بمجرد فتح الشاشة
  }

  // ➕ دالة إنشاء وتخزين طلب جديد في الفايربيس
  Future<bool> placeOrder({
    required double totalPrice,
    required List<Map<String, dynamic>> cartItems,
    String paymentMethod = 'Credit Card',
    String deliveryMethod = 'Standard Shipped',
  }) async {
    EasyLoading.show(status: 'Placing your order...');
    try {
      DocumentReference docRef = _firestore.collection('orders').doc();

      OrderModel newOrder = OrderModel(
        orderId: docRef.id,
        date: DateTime.now().toIso8601String(),
        totalPrice: totalPrice,
        status: 'Pending',
        items: cartItems,
        paymentMethod: paymentMethod,
        deliveryMethod: deliveryMethod,
      );

      await docRef.set(newOrder.toJson());

      EasyLoading.showSuccess("Order placed successfully!");
      fetchUserOrders(); // إعادة تحديث القائمة فوراً
      return true;
    } catch (e) {
      print("❌ Error placing order: $e");
      EasyLoading.showError("Failed to place order");
      return false;
    }
  }

  // 🎯 دالة جلب الطلبات المعدلة والمؤمنة ضد الفهارس المفقودة (Indexes)
  Future<void> fetchUserOrders() async {
    isLoading = true;
    update(); // إشعار الواجهة لتبدأ بالتحميل

    try {
      print("🔍 جاري جلب المستندات مباشرة من كوليكشن 'orders'...");

      // جلب المستندات مباشرة بدون orderBy لتفادي مشكلة الفهرس تماماً
      QuerySnapshot snapshot = await _firestore.collection('orders').get();

      print("🟢 تم العثور على ${snapshot.docs.length} مستند في السيرفر.");

      final List<OrderModel> parsedOrders = [];

      for (var doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>?;
          if (data != null) {
            parsedOrders.add(OrderModel.fromSnapshot(doc.id, data));
          }
        } catch (e) {
          print("⚠️ Skipping broken document [${doc.id}]: $e");
        }
      }

      // ⚡ الترتيب البرمجي البديل: ترتيب البيانات تنازلياً من الأحدث للأقدم داخل التطبيق
      parsedOrders.sort((a, b) => b.date.compareTo(a.date));

      ordersList = parsedOrders;
      print("✅ تم معالجة وترتيب ${ordersList.length} طلبات بنجاح وهي جاهزة للعرض!");

    } catch (e) {
      print("❌ Error Fetching Orders: $e");
      EasyLoading.showError("Failed to load orders");
    } finally {
      isLoading = false;
      update(); // إجبار الـ GetBuilder في الواجهة على إعادة البناء وعرض البيانات فوراً
    }
  }

  // دالة إلغاء الطلب واسترجاع الأموال مع تحديث فوري للـ State محلياً
  Future<void> cancelAndRefundOrder(String orderId, String dateString) async {
    if (!canCancelOrder(dateString)) {
      EasyLoading.showError("The 24-hour refund limit has expired!");
      return;
    }

    EasyLoading.show(status: 'Processing refund...');

    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'Refunded',
        'refunded_at': FieldValue.serverTimestamp(),
      });

      // التحديث الفوري الموضعي (Optimistic UI Update)
      int index = ordersList.indexWhere((element) => element.orderId == orderId);
      if (index != -1) {
        ordersList[index].status = 'Refunded';
      }

      EasyLoading.showSuccess("Order cancelled & Funds refunded!");
      update();
    } catch (e) {
      print("❌ Refund Failed: $e");
      EasyLoading.showError("Failed to refund order");
    }
  }

  // فحص شرط الـ 24 ساعة بناءً على تاريخ الطلب
  bool canCancelOrder(String dateString) {
    try {
      DateTime orderTime = DateTime.parse(dateString);
      final now = DateTime.now();
      return now.difference(orderTime).inHours < 24;
    } catch (e) {
      return true;
    }
  }

  String generateReadableOrderId(String docId) {
    if (docId.isEmpty) return "#ORD-EMPTY";
    if (docId.length < 5) return "#ORD-${docId.toUpperCase()}";
    return "#ORD-${docId.substring(0, 5).toUpperCase()}";
  }

  String formatOrderDate(String dateString) {
    try {
      DateTime dateTime = DateTime.parse(dateString);
      return DateFormat('yyyy-MM-dd | hh:mm a').format(dateTime);
    } catch (e) {
      return dateString;
    }
  }

  Color getStatusColor(String status) {
    switch (status.trim()) {
      case 'Pending': return const Color(0xffF8A44C); // برتقالي
      case 'Accepted': return const Color(0xff53B175); // 🟢 أخضر للحالة المقبولة
      case 'Refunded': return Colors.red; // أحمر
      case 'Completed': return const Color(0xff53B175); // أخضر
      default: return const Color(0xff7C7C7C); // رمادي لأي حالة أخرى
    }
  }
// دالة لتحديث حالة الطلب إلى مقبول في الفايربيس وتحديث الواجهة فوراً
  Future<void> acceptOrder(String orderId) async {
    try {
      // 1. تحديث السيرفر
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'Accepted',
      });

      // 2. تحديث القائمة المحلية محلياً لتتغير الشاشة فوراً بدون إعادة تحميل
      int index = ordersList.indexWhere((element) => element.orderId == orderId);
      if (index != -1) {
        ordersList[index].status = 'Accepted';
      }

      EasyLoading.showSuccess("Order Approved!");
      update(); // 👈 تحديث الـ GetBuilder
    } catch (e) {
      print("❌ Failed to accept order: $e");
    }
  }
  String getStatusText(String status) => status.trim();
}