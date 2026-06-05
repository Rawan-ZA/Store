import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../controllers/order_controller.dart';
import '../../core/theme/app_color.dart';
import '../../data/models/order_model.dart';
import '../widgets/store_text.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffffffff),
      appBar: AppBar(
        backgroundColor: const Color(0xffffffff),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: const Color(0xff181725), size: 24.r),
        ),
        title: StoreText(value: "My Orders", color: const Color(0xff181725), fontWeight: FontWeight.bold, fontSize: 20.sp),
      ),
      body: GetBuilder<OrderController>(
        init: OrderController(), // 🟢 تهيئة الـ Controller لأول مرة
        // 🎯 السطر السحري: بمجرد جهوزية الـ Controller والواجهة، يتم استدعاء دالة الجلب وإجبار الواجهة على التحديث
        builder: (controller) {
          // 1. عرض مؤشر التحميل طالما أن السيرفر يجلب البيانات
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColor.mainColor),
            );
          }

          // 2. عرض الشاشة الفارغة فقط إذا انتهى التحميل وكانت المصفوفة فارغة فعلياً
          if (controller.ordersList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 80.r, color: const Color(0xff7C7C7C)),
                  SizedBox(height: 15.h),
                  StoreText(value: "No orders found at the moment", color: const Color(0xff7C7C7C), fontSize: 16.sp, fontWeight: FontWeight.w500),
                ],
              ),
            );
          }

          // 3. عرض قائمة الطلبات بنجاح
          return ListView.builder(
            itemCount: controller.ordersList.length,
            padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final OrderModel order = controller.ordersList[index];
              final Color statusColor = controller.getStatusColor(order.status);
              final bool canRefund = order.status != 'Refunded' && controller.canCancelOrder(order.date);

              return Container(
                margin: EdgeInsets.only(bottom: 15.h),
                padding: const EdgeInsets.all(15).r,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25).r,
                  border: Border.all(color: const Color(0xffE2E2E2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StoreText(value: controller.generateReadableOrderId(order.orderId), color: const Color(0xff181725), fontWeight: FontWeight.bold, fontSize: 16.sp),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(15).r),
                          child: StoreText(value: controller.getStatusText(order.status), color: statusColor, fontWeight: FontWeight.bold, fontSize: 12.sp),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 18.r, color: const Color(0xff7C7C7C)),
                        SizedBox(width: 8.w),
                        StoreText(value: controller.formatOrderDate(order.date), color: const Color(0xff7C7C7C), fontWeight: FontWeight.w500, fontSize: 14.sp),
                      ],
                    ),
                    const Divider(color: Color(0xffE2E2E2), height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const StoreText(value: "Total Amount", color: Color(0xff7C7C7C), fontSize: 12, fontWeight: FontWeight.bold),
                            StoreText(value: "\$${order.totalPrice.toStringAsFixed(2)}", color: const Color(0xff181725), fontWeight: FontWeight.bold, fontSize: 18.sp),
                          ],
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => _showOrderDetailsBottomSheet(context, controller, order),
                              child: const StoreText(value: "Details", color: AppColor.mainColor, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            if (canRefund) ...[
                              SizedBox(width: 8.w),
                              ElevatedButton(
                                onPressed: () => controller.cancelAndRefundOrder(order.orderId, order.date),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12).r),
                                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                                  elevation: 0,
                                ),
                                child: StoreText(value: "Refund", color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.sp),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showOrderDetailsBottomSheet(BuildContext context, OrderController controller, OrderModel order) {
    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30))),
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StoreText(value: "Details: ${controller.generateReadableOrderId(order.orderId)}", color: const Color(0xFF181725), fontWeight: FontWeight.bold, fontSize: 18.sp),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Get.back()),
              ],
            ),
            const Divider(),
            const StoreText(value: "Ordered Items:", color: Color(0xff7C7C7C), fontWeight: FontWeight.bold, fontSize: 14),
            SizedBox(height: 8.h),
            Flexible(
              child: order.items.isEmpty
                  ? const Center(child: StoreText(value: "No items found", color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold))
                  : ListView.builder(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: order.items.length,
                itemBuilder: (context, i) {
                  final item = order.items[i];
                  final String title = item['product_name'] ?? item['title'] ?? 'Product';
                  final double price = (item['unit_price'] ?? item['price'] ?? 0.0).toDouble();
                  final int quantity = (item['quantity'] ?? 1).toInt();

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Image.network(
                      item['thumbnail'] ?? item['image'] ?? '',
                      width: 50.w,
                      height: 50.h,
                      errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag_outlined, color: AppColor.mainColor),
                    ),
                    title: StoreText(value: title, color: const Color(0xFF181725), fontWeight: FontWeight.bold, fontSize: 14.sp),
                    subtitle: StoreText(value: "Qty: $quantity x \$${price.toStringAsFixed(2)}", color: const Color(0xff7C7C7C), fontWeight: FontWeight.w500, fontSize: 12.sp),
                    trailing: StoreText(value: "\$${(quantity * price).toStringAsFixed(2)}", color: const Color(0xFF181725), fontWeight: FontWeight.bold, fontSize: 14.sp),
                  );
                },
              ),
            ),
            const Divider(),
            _buildDetailRow("Payment Method:", order.paymentMethod),
            _buildDetailRow("Delivery Method:", order.deliveryMethod),
            _buildDetailRow("Subtotal:", "\$${order.totalPrice.toStringAsFixed(2)}"),
            SizedBox(height: 10.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const StoreText(value: "Grand Total:", color: Color(0xFF181725), fontWeight: FontWeight.bold, fontSize: 16),
                StoreText(value: "\$${order.totalPrice.toStringAsFixed(2)}", color: AppColor.mainColor, fontWeight: FontWeight.bold, fontSize: 18.sp),
              ],
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildDetailRow(String title, String val) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          StoreText(value: title, color: const Color(0xff7C7C7C), fontWeight: FontWeight.w500, fontSize: 13.sp),
          StoreText(value: val, color: const Color(0xFF181725), fontWeight: FontWeight.bold, fontSize: 13.sp),
        ],
      ),
    );
  }
}