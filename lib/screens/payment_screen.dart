import 'dart:async';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../models.dart';
import '../services/app_service.dart';
import '../theme.dart';

class PaymentScreen extends StatefulWidget {
  final DoctorModel doctor;
  final DateTime dateTime;
  final String reason;
  const PaymentScreen(
      {super.key,
      required this.doctor,
      required this.dateTime,
      required this.reason});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final Razorpay _razorpay;
  Timer? _timer;
  Map<String, dynamic>? _order;
  int _secondsRemaining = 60;
  bool _opening = false, _verifying = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onWallet);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 1) {
        timer.cancel();
        if (mounted) setState(() => _secondsRemaining = 0);
      } else if (mounted) {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _razorpay.clear();
    super.dispose();
  }

  String get _time =>
      '${_secondsRemaining ~/ 60}:${(_secondsRemaining % 60).toString().padLeft(2, '0')}';
  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _openCheckout() async {
    if (_secondsRemaining == 0 || _opening || _verifying) return;
    setState(() => _opening = true);
    try {
      final order = await AppService.instance.createRazorpayOrder(
          doctor: widget.doctor,
          dateTime: widget.dateTime,
          reason: widget.reason);
      if (!mounted) return;
      _order = order;
      final user = AppService.instance.currentUser!;
      final profile = await AppService.instance.getUserProfile(user.uid);
      if (!mounted) return;
      _razorpay.open({
        'key': order['keyId'],
        'order_id': order['orderId'],
        'amount': order['amount'],
        'currency': order['currency'],
        'name': 'MediConnect',
        'description': 'Appointment with ${widget.doctor.name}',
        'timeout': _secondsRemaining,
        'prefill': {
          'name': profile['name'] ?? '',
          'email': user.email,
          'contact': profile['phone'] ?? ''
        },
        'theme': {'color': '#0D3158'},
      });
    } catch (error) {
      _message('Could not open Razorpay: $error');
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _onSuccess(PaymentSuccessResponse response) async {
    final order = _order;
    final orderId = response.orderId,
        paymentId = response.paymentId,
        signature = response.signature;
    if (order == null ||
        orderId == null ||
        paymentId == null ||
        signature == null ||
        orderId != order['orderId']) {
      _message('The Razorpay payment response could not be verified.');
      return;
    }
    setState(() => _verifying = true);
    try {
      await AppService.instance.verifyRazorpayPayment(
          orderId: orderId, paymentId: paymentId, signature: signature);
      if (!mounted) return;
      _timer?.cancel();
      await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialog) => AlertDialog(
                icon: const Icon(Icons.verified_rounded,
                    color: AppTheme.success, size: 42),
                title: const Text('Payment verified'),
                content: const Text(
                    'Your payment was verified securely and your appointment request was sent to the doctor.'),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(),
                      child: const Text('Done'))
                ],
              ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      _message('Payment could not be verified: $error');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  void _onError(PaymentFailureResponse response) =>
      _message(response.message ?? 'Payment was not completed.');
  void _onWallet(ExternalWalletResponse response) => _message(
      '${response.walletName ?? 'External wallet'} selected. Complete the payment there.');

  @override
  Widget build(BuildContext context) {
    final expired = _secondsRemaining == 0;
    return Scaffold(
        appBar: AppBar(title: const Text('Secure payment')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          AppCard(
              color: AppTheme.primary,
              child: Column(children: [
                const Text('PAYMENT WINDOW',
                    style: TextStyle(
                        color: Color(0xFFD9E5EF),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text(_time,
                    style: TextStyle(
                        color: expired ? const Color(0xFFFFC5C9) : Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                Text(
                    expired
                        ? 'This payment session has expired.'
                        : 'Complete secure checkout before time runs out.',
                    style: const TextStyle(color: Color(0xFFD9E5EF))),
              ])),
          const SizedBox(height: 18),
          AppCard(
              child: Row(children: [
            Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.medical_services,
                    color: AppTheme.primary)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(widget.doctor.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(widget.doctor.specialization,
                      style: const TextStyle(color: AppTheme.sage))
                ])),
            Text('₹${widget.doctor.fee}',
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ])),
          const SizedBox(height: 28),
          const Icon(Icons.lock_outline_rounded,
              size: 46, color: AppTheme.primary),
          const SizedBox(height: 10),
          const Text('Pay securely with Razorpay',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          const Text(
              'Test Mode uses a simulated UPI, card, or net-banking checkout. No real money is charged.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMuted, height: 1.4)),
          const SizedBox(height: 22),
          AppCard(
              color: AppTheme.sageLight,
              child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.verified_user_outlined, color: AppTheme.sage),
                    SizedBox(width: 10),
                    Expanded(
                        child: Text(
                            'Your appointment is created only after the payment signature is verified by the MediConnect backend.',
                            style: TextStyle(
                                color: AppTheme.textPrimary, height: 1.4)))
                  ])),
          const SizedBox(height: 26),
          PrimaryButton(
              text: expired
                  ? 'Payment session expired'
                  : _verifying
                      ? 'Verifying payment...'
                      : _opening
                          ? 'Opening Razorpay...'
                          : 'Pay ₹${widget.doctor.fee} with Razorpay',
              icon: expired
                  ? Icons.timer_off_outlined
                  : Icons.lock_outline_rounded,
              onPressed:
                  expired || _opening || _verifying ? null : _openCheckout),
          const SizedBox(height: 10),
          TextButton(
              onPressed: _opening || _verifying
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: Text(expired ? 'Return to booking' : 'Cancel payment')),
        ]));
  }
}
