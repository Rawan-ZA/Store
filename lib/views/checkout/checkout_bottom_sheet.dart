import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:store_app/routes/app_routes.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/checkout_contoller.dart';

class CheckoutBottomSheet extends StatelessWidget {
  const CheckoutBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final CheckoutController checkoutController = Get.put(CheckoutController());
    final CartController cartController = Get.find<CartController>();

    // جلب السعر الكلي للمنتجات من السلة وتحديثه في كود الدفع
    final double currentSubtotal = double.tryParse(cartController.finalTotalCost.toString()) ?? 0.0;
    checkoutController.subTotal = currentSubtotal;

    return Container(
      // تحديد ارتفاع متجاوب يمنع خروج العناصر عن الشاشة
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFFF2F3F2),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: 25.w, vertical: 25.h),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // العنوان الرئيسي ورر الإغلاق
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Checkout",
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF181725),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF181725)),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            const Divider(color: Color(0xFFE2E2E2), thickness: 1),

            // 1. قسم خيارات الشحن والتوصيل (Delivery Methods)
            _buildSectionTitle("Delivery Method"),
            SizedBox(height: 10.h),
            Obx(() => Row(
              children: [
                _buildSelectionCard(
                  title: "Standard",
                  subtitle: "Free",
                  isSelected: checkoutController.selectedDelivery.value == "Standard",
                  icon: Icons.local_shipping_outlined,
                  onTap: () => checkoutController.updateDelivery("Standard", 0.0),
                ),
                SizedBox(width: 15.w),
                _buildSelectionCard(
                  title: "Express",
                  subtitle: "\$5.00",
                  isSelected: checkoutController.selectedDelivery.value == "Express",
                  icon: Icons.bolt_outlined,
                  onTap: () => checkoutController.updateDelivery("Express", 5.0),
                ),
              ],
            )),
            SizedBox(height: 20.h),
            const Divider(color: Color(0xFFE2E2E2), thickness: 1),

            // 2. قسم خيارات الدفع (Payment Methods)
            _buildSectionTitle("Payment Method"),
            SizedBox(height: 10.h),
            Obx(() => Column(
              children: [
                Row(
                  children: [
                    _buildSelectionCard(
                      title: "Credit Card",
                      subtitle: "Visa/MasterCard",
                      isSelected: checkoutController.selectedPayment.value == "Credit Card",
                      icon: Icons.credit_card_outlined,
                      onTap: () => checkoutController.selectedPayment.value = "Credit Card",
                    ),
                    SizedBox(width: 15.w),
                    _buildSelectionCard(
                      title: "Apple Pay",
                      subtitle: "Fast & Secure",
                      isSelected: checkoutController.selectedPayment.value == "Apple Pay",
                      icon: Icons.apple,
                      onTap: () => checkoutController.selectedPayment.value = "Apple Pay",
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    _buildSelectionCard(
                      title: "Mada",
                      subtitle: "Local Card",
                      isSelected: checkoutController.selectedPayment.value == "Mada",
                      icon: Icons.payment_outlined,
                      onTap: () => checkoutController.selectedPayment.value = "Mada",
                    ),
                    SizedBox(width: 15.w),
                    _buildSelectionCard(
                      title: "Cash On Delivery",
                      subtitle: "Pay at door",
                      isSelected: checkoutController.selectedPayment.value == "Cash On Delivery",
                      icon: Icons.handshake_outlined,
                      onTap: () => checkoutController.selectedPayment.value = "Cash On Delivery",
                    ),
                  ],
                ),
              ],
            )),
            SizedBox(height: 20.h),
            const Divider(color: Color(0xFFE2E2E2), thickness: 1),

            // 3. كود الخصم (Promo Code)
            _buildCheckoutRow(
              title: "Promo Code",
              trailing: Obx(() => Text(
                checkoutController.promoCode.value == "Pick discount"
                    ? "Pick discount"
                    : checkoutController.promoCode.value,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: checkoutController.promoCode.value == "Pick discount"
                      ? Colors.grey
                      : const Color(0xFF53B175),
                  fontSize: 15.sp,
                ),
              )),
              onTap: () {
                // تطبيق خصم تجريبي بنسبة 10%
                checkoutController.applyPromoCode("DISCOUNT10 (10%)", 0.10);
              },
            ),

            // 4. ملخص الحساب النهائي (Order Summary Breakdown)
            SizedBox(height: 15.h),
            Container(
              padding: EdgeInsets.all(15.r),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15).r,
              ),
              child: Column(
                children: [
                  _buildSummaryItem("Subtotal", "\$${currentSubtotal.toStringAsFixed(2)}"),
                  SizedBox(height: 8.h),
                  Obx(() => _buildSummaryItem(
                      "Shipping",
                      checkoutController.deliveryCost.value == 0.0
                          ? "Free"
                          : "\$${checkoutController.deliveryCost.value.toStringAsFixed(2)}"
                  )),
                  SizedBox(height: 8.h),
                  Obx(() {
                    double discountCash = checkoutController.subTotal * checkoutController.discountPercentage.value;
                    return discountCash > 0
                        ? Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: _buildSummaryItem(
                        "Discount",
                        "-\$${discountCash.toStringAsFixed(2)}",
                        valueColor: Colors.red,
                      ),
                    )
                        : const SizedBox.shrink();
                  }),
                  const Divider(color: Color(0xFFE2E2E2)),
                  SizedBox(height: 4.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Total Cost",
                        style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: const Color(0xFF181725)),
                      ),
                      Obx(() => Text(
                        "\$${checkoutController.totalCost.toStringAsFixed(2)}",
                        style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: const Color(0xFF181725)),
                      )),
                    ],
                  ),
                ],
              ),
            ),

            // الشروط والأحكام
            SizedBox(height: 20.h),
            RichText(
              text: TextSpan(
                style: TextStyle(color: const Color(0xFF7C7C7C), fontSize: 13.sp, height: 1.4),
                children: const [
                  TextSpan(text: "By placing an order you agree to our\n"),
                  TextSpan(
                    text: "Terms ",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF181725)),
                  ),
                  TextSpan(text: "And "),
                  TextSpan(
                    text: "Conditions",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF181725)),
                  ),
                ],
              ),
            ),
            SizedBox(height: 25.h),

            // زر إتمام وحفظ الطلب في الفايربيس
            SizedBox(
              width: double.infinity,
              height: 60.h,
              child: ElevatedButton(
                onPressed: () async {
                  // استدعاء دالة الرفع السحابي للفايربيس وانتظار النتيجة
                  bool isSaved = await checkoutController.placeOrderToFirebase();

                  if (isSaved) {
                    // الانتقال لشاشة نجاح العملية في حال الرفع السليم
                    Get.toNamed(AppRoutes.orderAccept);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF53B175),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(19).r,
                  ),
                  elevation: 0,
                ),
                child: Text(
                  "Place Order",
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF7C7C7C),
      ),
    );
  }

  Widget _buildSelectionCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12).r,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12).r,
            border: Border.all(
              color: isSelected ? const Color(0xFF53B175) : Colors.transparent,
              width: 2.w,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 6,
                offset: const Offset(0, 3),
              )
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: isSelected ? const Color(0xFF53B175) : const Color(0xFF181725), size: 24.sp),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold, color: const Color(0xFF181725)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11.sp, color: Colors.grey, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckoutRow({
    required String title,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 15.h),
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF7C7C7C),
                  ),
                ),
                const Spacer(),
                trailing,
                SizedBox(width: 10.w),
                const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF181725)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E2E2)),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14.sp, color: const Color(0xFF7C7C7C), fontWeight: FontWeight.w500),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 14.sp, color: valueColor ?? const Color(0xFF181725), fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}