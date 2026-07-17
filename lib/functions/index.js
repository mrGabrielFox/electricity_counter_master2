// functions/index.js - ДОБАВЛЯЕМ ФУНКЦИЮ
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Автоматическое создание ежемесячных счетов
exports.createMonthlyInvoices = functions.pubsub
  .schedule('0 1 1 * *') // 1-е число каждого месяца в 01:00
  .timeZone('Europe/Moscow')
  .onRun(async (context) => {
    try {
      const now = new Date();
      const currentMonth = now.getMonth();
      const currentYear = now.getFullYear();
      
      // Период счета - предыдущий месяц
      const periodStart = new Date(currentYear, currentMonth - 1, 1);
      const periodEnd = new Date(currentYear, currentMonth, 0);
      
      // Срок оплаты - 10-е число текущего месяца
      const dueDate = new Date(currentYear, currentMonth, 10);

      // Получаем все активные договоры
      const agreementsSnapshot = await admin.firestore()
        .collection('rental_agreements')
        .where('status', '==', 'active')
        .get();

      let createdCount = 0;

      // Для каждого активного договора создаем счет
      for (const agreementDoc of agreementsSnapshot.docs) {
        const agreement = agreementDoc.data();
        
        // Проверяем, не создан ли уже счет за этот период
        const existingInvoice = await admin.firestore()
          .collection('invoices')
          .where('rentalAgreementId', '==', agreement.id)
          .where('periodStart', '==', admin.firestore.Timestamp.fromDate(periodStart))
          .get();

        if (!existingInvoice.empty) {
          console.log(`Счет за период ${periodStart.toISOString()} уже существует для договора ${agreement.id}`);
          continue;
        }

        // Получаем счетчики для недвижимости
        const metersSnapshot = await admin.firestore()
          .collection('meters')
          .where('propertyId', '==', agreement.propertyId)
          .where('isActive', '==', true)
          .get();

        const invoiceItems = [];

        // Добавляем арендную плату
        invoiceItems.push({
          id: `rent_${Date.now()}`,
          name: 'Арендная плата',
          type: 'rent',
          amount: agreement.rentAmount,
          quantity: 1,
          description: `За период ${formatDate(periodStart)} - ${formatDate(periodEnd)}`,
          period: `${formatDate(periodStart)} - ${formatDate(periodEnd)}`,
          referenceId: agreement.id,
        });

        // Добавляем коммунальные услуги по счетчикам
        for (const meterDoc of metersSnapshot.docs) {
          const meter = meterDoc.data();
          if (meter.consumption > 0) {
            invoiceItems.push({
              id: `meter_${meter.id}`,
              name: `${meter.type} (${meter.name})`,
              type: 'counter',
              amount: meter.currentCost,
              quantity: 1,
              description: `Потребление: ${meter.consumption.toFixed(2)} ${meter.unit}`,
              period: `${formatDate(periodStart)} - ${formatDate(periodEnd)}`,
              referenceId: meter.id,
            });
          }
        }

        // Рассчитываем общую сумму
        const totalAmount = invoiceItems.reduce((sum, item) => sum + item.amount, 0);

        // Создаем счет
        const invoice = {
          id: `${agreement.propertyId}_${currentYear}_${currentMonth}`,
          propertyId: agreement.propertyId,
          rentalAgreementId: agreement.id,
          tenantId: agreement.tenantId,
          periodStart: admin.firestore.Timestamp.fromDate(periodStart),
          periodEnd: admin.firestore.Timestamp.fromDate(periodEnd),
          dueDate: admin.firestore.Timestamp.fromDate(dueDate),
          totalAmount: totalAmount,
          paidAmount: 0,
          penaltyAmount: 0,
          status: 'pending',
          items: invoiceItems,
          createdAt: admin.firestore.Timestamp.fromDate(now),
          updatedAt: admin.firestore.Timestamp.fromDate(now),
        };

        await admin.firestore()
          .collection('invoices')
          .doc(invoice.id)
          .set(invoice);

        createdCount++;
        console.log(`Создан счет ${invoice.id} для договора ${agreement.id}`);
      }

      console.log(`Успешно создано ${createdCount} счетов за ${currentMonth + 1}/${currentYear}`);
      return null;

    } catch (error) {
      console.error('Ошибка при создании ежемесячных счетов:', error);
      return null;
    }
  });

    // Функция для расчета пени за просрочку
    exports.calculateLatePenalties = functions.pubsub
  .schedule('0 0 * * *') // Каждый день в 00:00
  .timeZone('Europe/Moscow')
  .onRun(async (context) => {
    try {
      const now = new Date();
      
      // Находим просроченные счета
      const overdueInvoices = await admin.firestore()
        .collection('invoices')
        .where('status', 'in', ['pending', 'partially_paid'])
        .where('dueDate', '<', admin.firestore.Timestamp.fromDate(now))
        .get();

      let updatedCount = 0;

      for (const invoiceDoc of overdueInvoices.docs) {
        const invoice = invoiceDoc.data();
        const dueDate = invoice.dueDate.toDate();
        const daysOverdue = Math.floor((now - dueDate) / (1000 * 60 * 60 * 24));
        
        if (daysOverdue <= 0) continue;

        // Получаем договор для расчета пени
        const agreementDoc = await admin.firestore()
          .collection('rental_agreements')
          .doc(invoice.rentalAgreementId)
          .get();

        if (!agreementDoc.exists) continue;

        const agreement = agreementDoc.data();
        const penaltyRate = agreement.latePaymentPenalty || 0.001; // 0.1% в день по умолчанию
        const dailyPenalty = invoice.totalAmount * penaltyRate;
        const totalPenalty = dailyPenalty * daysOverdue;

        // Обновляем счет с пеней
        await admin.firestore()
          .collection('invoices')
          .doc(invoice.id)
          .update({
            penaltyAmount: totalPenalty,
            updatedAt: admin.firestore.Timestamp.fromDate(now),
          });

        updatedCount++;
        console.log(`Начислена пеня ${totalPenalty.toFixed(2)} ₽ для счета ${invoice.id}`);
      }

      console.log(`Обновлено ${updatedCount} счетов с пеней`);
      return null;

    } catch (error) {
      console.error('Ошибка при расчете пени:', error);
      return null;
    }
  });
// Уведомление о необходимости подачи показаний счетчиков
exports.sendCounterReminders = functions.pubsub
  .schedule('0 9 25 * *') // 25-е число каждого месяца в 09:00
  .timeZone('Europe/Moscow')
  .onRun(async (context) => {
    try {
      const now = new Date();
      
      // Находим активные договоры
      const agreementsSnapshot = await admin.firestore()
        .collection('rental_agreements')
        .where('status', '==', 'active')
        .get();

      for (const agreementDoc of agreementsSnapshot.docs) {
        const agreement = agreementDoc.data();
        
        // Получаем счетчики для недвижимости
        const metersSnapshot = await admin.firestore()
          .collection('meters')
          .where('propertyId', '==', agreement.propertyId)
          .where('isActive', '==', true)
          .get();

        if (metersSnapshot.empty) continue;

        // Создаем уведомление для арендатора
        const notification = {
          id: `counter_reminder_${agreement.id}_${Date.now()}`,
          type: 'counter_reminder',
          title: 'Подайте показания счетчиков',
          message: `До конца месяца осталось ${31 - now.getDate()} дней для подачи показаний`,
          data: {
            propertyId: agreement.propertyId,
            metersCount: metersSnapshot.size,
          },
          isRead: false,
          timestamp: admin.firestore.Timestamp.fromDate(now),
          propertyId: agreement.propertyId,
          rentalAgreementId: agreement.id,
          userId: agreement.tenantId,
          actionType: 'submit_readings',
          actionTargetId: agreement.propertyId,
        };

        await admin.firestore()
          .collection('notifications')
          .doc(notification.id)
          .set(notification);

        console.log(`Создано уведомление о счетчиках для пользователя ${agreement.tenantId}`);
      }

      return null;
    } catch (error) {
      console.error('Ошибка при создании уведомлений о счетчиках:', error);
      return null;
    }
  });

// Уведомление о предстоящей оплате
exports.sendPaymentReminders = functions.pubsub
  .schedule('0 9 1 * *') // 1-е число каждого месяца в 09:00
  .timeZone('Europe/Moscow')
  .onRun(async (context) => {
    try {
      const now = new Date();
      const currentMonth = now.getMonth();
      const currentYear = now.getFullYear();
      
      // Период - текущий месяц
      const periodStart = new Date(currentYear, currentMonth, 1);
      
      // Находим активные договоры
      const agreementsSnapshot = await admin.firestore()
        .collection('rental_agreements')
        .where('status', '==', 'active')
        .get();

      for (const agreementDoc of agreementsSnapshot.docs) {
        const agreement = agreementDoc.data();
        
        // Проверяем, не создан ли уже счет за этот период
        const existingInvoice = await admin.firestore()
          .collection('invoices')
          .where('rentalAgreementId', '==', agreement.id)
          .where('periodStart', '==', admin.firestore.Timestamp.fromDate(periodStart))
          .get();

        if (!existingInvoice.empty) continue;

        // Создаем уведомление для арендодателя
        const notification = {
          id: `payment_reminder_${agreement.id}_${Date.now()}`,
          type: 'payment_reminder',
          title: 'Создайте счет за аренду',
          message: `Не забудьте создать счет для ${agreement.tenantInfo.fullName} за ${getMonthName(currentMonth)}`,
          data: {
            rentAmount: agreement.rentAmount,
            tenantName: agreement.tenantInfo.fullName,
          },
          isRead: false,
          timestamp: admin.firestore.Timestamp.fromDate(now),
          propertyId: agreement.propertyId,
          rentalAgreementId: agreement.id,
          userId: agreement.ownerId,
          actionType: 'create_invoice',
          actionTargetId: agreement.propertyId,
        };

        await admin.firestore()
          .collection('notifications')
          .doc(notification.id)
          .set(notification);

        console.log(`Создано уведомление об оплате для владельца ${agreement.ownerId}`);
      }

      return null;
    } catch (error) {
      console.error('Ошибка при создании уведомлений об оплате:', error);
      return null;
    }
  });

  // Вспомогательная функция для получения названия месяца
function getMonthName(monthIndex) {
  const months = [
    'январь', 'февраль', 'март', 'апрель', 'май', 'июнь',
    'июль', 'август', 'сентябрь', 'октябрь', 'ноябрь', 'декабрь'
  ];
  return months[monthIndex];
}
// Вспомогательная функция для форматирования даты
function formatDate(date) {
  const day = date.getDate().toString().padStart(2, '0');
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const year = date.getFullYear();
  return `${day}.${month}.${year}`;
}