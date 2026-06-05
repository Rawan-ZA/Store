
class OrderModel {
  final String orderId;
  final String date;
  final double totalPrice;
  String status; // أزلنا final لتحديث الحالة محلياً فوراً عند الضغط على Refund
  final List<dynamic> items;
  final String paymentMethod;
  final String deliveryMethod;

  OrderModel({
    required this.orderId,
    required this.date,
    required this.totalPrice,
    required this.status,
    required this.items,
    this.paymentMethod = 'Credit Card',
    this.deliveryMethod = 'Standard Shipped',
  });

  // 🎯 دالة تحويل البيانات القادمة من الفايرستور (Snapshot) إلى كائن داخل التطبيق
  factory OrderModel.fromSnapshot(String docId, Map<String, dynamic>? json) {
    if (json == null) {
      return OrderModel(orderId: docId, date: '', totalPrice: 0.0, status: 'Pending', items: []);
    }

    String rawStatus = json['status']?.toString() ?? 'Pending';
    if (rawStatus.isNotEmpty) {
      rawStatus = rawStatus[0].toUpperCase() + rawStatus.substring(1).toLowerCase();
    }

    // 🟢 فحص مرن لجلب السعر بأي مسمى محتمل من الفايربيس وضمان عدم رجوعه بصفر
    var priceValue = json['total_price'] ??  // الصيغة القياسية
        json['totalPrice']  ??  // صيغة الكاميل كيس
        json['total']       ??  // صيغة مختصرة
        json['price']       ??  // حقل السعر البديل
        0.0;

    double finalPrice = 0.0;
    if (priceValue is num) {
      finalPrice = priceValue.toDouble();
    } else if (priceValue is String) {
      finalPrice = double.tryParse(priceValue) ?? 0.0;
    }

    return OrderModel(
      orderId: docId,
      date: json['date']?.toString() ?? '',
      totalPrice: finalPrice, // 👈 السعر الآمن والمحلل بدقة
      status: rawStatus,
      items: json['items'] is List ? json['items'] as List : [],
      paymentMethod: json['payment_method']?.toString() ?? 'Credit Card',
      deliveryMethod: json['delivery_method']?.toString() ?? 'Standard Shipped',
    );
  }


  // 🎯 دالة تحويل الكائن إلى Map لرفعه وتخزينه في الفايرستور بسهولة عند الشراء
  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'total_price': totalPrice,
      'status': status, // تُرفع 'Pending' تلقائياً عند الإنشاء
      'items': items,
      'payment_method': paymentMethod,
      'delivery_method': deliveryMethod,
    };
  }
}