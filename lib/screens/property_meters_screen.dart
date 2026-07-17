import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../model/property.dart';
import '../model/meter.dart';
import '../model/custom_user.dart';
import '../model/background.dart';
import '../services/firebase_service.dart';
import '../services/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/telegram_safe_area.dart';
import 'package:provider/provider.dart';
import 'add_meter_modal.dart';
import 'edit_meter_screen.dart';
import 'meter_history_screen.dart';
import 'submit_reading_modal.dart';

class PropertyMetersScreen extends StatefulWidget {
  final Property property;
  final CustomUser user;

  const PropertyMetersScreen({
    super.key,
    required this.property,
    required this.user,
  });

  @override
  State<PropertyMetersScreen> createState() => _PropertyMetersScreenState();
}

class _PropertyMetersScreenState extends State<PropertyMetersScreen> {
  List<Meter> _meters = [];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription? _metersSubscription;

  @override
  void initState() {
    super.initState();
    _setupMetersStream();
  }

  void _setupMetersStream() {
    _metersSubscription =
        FirebaseService().getPropertyMetersStream(widget.property.id).listen(
      (meters) {
        if (mounted) {
          setState(() {
            _meters = meters;
            _isLoading = false;
            _errorMessage = null;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Ошибка загрузки счетчиков: $error';
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return TelegramSafeArea(
      child: Background(
        isDarkTheme: themeProvider.isDarkTheme,
        child: CupertinoPageScaffold(
          backgroundColor: Colors.transparent,
          navigationBar: CupertinoNavigationBar(
            backgroundColor: Colors.transparent,
            leading: CupertinoButton(
              padding: EdgeInsets.zero,
              child: Text('Назад', style: AppTheme.bodyLarge(context)),
              onPressed: () => Navigator.pop(context),
            ),
            middle: Text(widget.property.name,
                style: AppTheme.titleMedium(context)),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              child: Icon(CupertinoIcons.plus, size: AppTheme.iconSizeLarge),
              onPressed: () => _showAddMeterModal(context),
            ),
          ),
          child: SafeArea(
            child: _buildContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState(context);
    }

    if (_meters.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildMetersList(context);
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppTheme.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: AppTheme.bodyLarge(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _setupMetersStream();
              },
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.barcode,
            size: 64,
            color: AppTheme.textTertiary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'Добавьте счетчики для учета коммунальных услуг',
            style: AppTheme.bodyLarge(context).copyWith(
              color: AppTheme.textTertiary(context),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          CupertinoButton.filled(
            onPressed: () => _showAddMeterModal(context),
            child: const Text('Добавить счетчик'),
          ),
        ],
      ),
    );
  }

  Widget _buildMetersList(BuildContext context) {
    return ListView.builder(
      padding: AppTheme.screenPadding,
      itemCount: _meters.length,
      itemBuilder: (context, index) {
        final meter = _meters[index];
        return _buildMeterCard(context, meter);
      },
    );
  }

  Widget _buildMeterCard(BuildContext context, Meter meter) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: AppTheme.glassCardWithBlur(context),
            child: Column(
              children: [
                Padding(
                  padding: AppTheme.cardPadding,
                  child: Row(
                    children: [
                      _buildMeterIcon(meter.type),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meter.name,
                              style: AppTheme.titleSmall(context),
                            ),
                            Text(
                              '№ ${meter.meterNumber}',
                              style: AppTheme.bodyMedium(context),
                            ),
                            const SizedBox(height: 4),
                            Column(
                              children: [
                                Text(
                                  'Текущие: ${meter.currentReading.toStringAsFixed(2)} ${meter.unit}',
                                  style: AppTheme.bodyMedium(context),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Тариф: ${meter.tariff.toStringAsFixed(2)} ₽/${meter.unit}',
                                  style: AppTheme.bodyMedium(context).copyWith(
                                    color: AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                            if (meter.consumption > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Расход: ${meter.consumption.toStringAsFixed(2)} ${meter.unit} • ${meter.currentCost.toStringAsFixed(2)} ₽',
                                style: AppTheme.bodySmall(context).copyWith(
                                  color: AppTheme.infoColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _buildStatusBadge(meter.isActive),
                    ],
                  ),
                ),
                Container(
                  height: 1,
                  color: AppTheme.systemGrey5(context),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildActionButton(
                        context: context,
                        icon: CupertinoIcons.pencil,
                        text: 'Редактировать',
                        onTap: () => _editMeter(meter),
                      ),
                      _buildActionButton(
                        context: context,
                        icon: CupertinoIcons.doc_text,
                        text: 'Подать показания',
                        onTap: () => _submitReading(meter),
                      ),
                      _buildActionButton(
                        context: context,
                        icon: CupertinoIcons.chart_bar,
                        text: 'История',
                        onTap: () => _showHistory(meter),
                      ),
                      _buildActionButton(
                        context: context,
                        icon: meter.isActive
                            ? CupertinoIcons.pause
                            : CupertinoIcons.play,
                        text: meter.isActive ? 'Отключить' : 'Включить',
                        onTap: () => _toggleMeter(meter),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeterIcon(String type) {
    final (icon, color) = switch (type) {
      'Электричество' => (CupertinoIcons.bolt_fill, AppTheme.warningColor),
      'Вода' => (CupertinoIcons.drop_fill, AppTheme.infoColor),
      'Газ' => (CupertinoIcons.flame_fill, AppTheme.errorColor),
      'Отопление' => (CupertinoIcons.thermometer_sun, AppTheme.warningColor),
      _ => (CupertinoIcons.barcode, CupertinoColors.systemGrey),
    };

    return Icon(icon, color: color, size: AppTheme.iconSizeLarge);
  }

  Widget _buildStatusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: AppTheme.statusBadgeDecoration(
        isActive ? AppTheme.successColor : CupertinoColors.systemGrey,
      ),
      child: Text(
        isActive ? 'Активен' : 'Отключен',
        style: AppTheme.statusBadgeTextStyle(
          isActive ? AppTheme.successColor : CupertinoColors.systemGrey,
        ).copyWith(
          color: isActive ? AppTheme.successColor : CupertinoColors.systemGrey,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? AppTheme.errorColor : AppTheme.infoColor;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: AppTheme.iconSizeMedium),
          const SizedBox(height: 4),
          Text(
            text,
            style: AppTheme.caption(context).copyWith(color: color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showAddMeterModal(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: AddMeterModal(
          property: widget.property,
          user: widget.user,
          onMeterCreated: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _editMeter(Meter meter) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: EditMeterScreen(
            meter: meter,
            onMeterUpdated: () {},
          ),
        ),
      ),
    );
  }

  void _submitReading(Meter meter) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => TelegramSafeArea(
        enableBottom: true,
        child: SubmitReadingModal(
          meter: meter,
          onReadingSubmitted: () {},
        ),
      ),
    );
  }

  void _showHistory(Meter meter) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => TelegramSafeArea(
          child: MeterHistoryScreen(meter: meter),
        ),
      ),
    );
  }

  void _toggleMeter(Meter meter) async {
    try {
      final updatedMeter = meter.copyWith(isActive: !meter.isActive);
      await FirebaseService().updateMeter(updatedMeter);

      _showSuccessMessage(
          context, meter.isActive ? 'Счетчик отключен' : 'Счетчик включен');
    } catch (e) {
      _showErrorMessage(context, 'Ошибка при изменении статуса: $e');
    }
  }

  void _showSuccessMessage(BuildContext context, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Успешно'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _showErrorMessage(BuildContext context, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Ошибка'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _metersSubscription?.cancel();
    super.dispose();
  }
}
