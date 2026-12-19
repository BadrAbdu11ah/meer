import 'package:flutter/material.dart';

class SellerOrderEmpty extends StatelessWidget {
  const SellerOrderEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'لا توجد طلبات واردة حاليًا.',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'ستظهر طلبات عملائك هنا عند استلام طلب جديد،\n'
              'وسيتطلب كل طلب جديد قرارًا منك.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
