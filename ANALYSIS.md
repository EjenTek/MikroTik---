# Анализ скрипта MikroTik Failover

## Общая информация
Скрипт реализует автоматическое переключение между двумя интернет-каналами:
- Основной канал: pppoe-out1 (distance=1)
- Резервный канал: eth2 → 10.0.1.2 (distance=2)

## Текущая логика работы
1. Проверяется текущее значение distance для маршрута через pppoe-out1
2. Выполняется ping 77.88.8.8 через pppoe-out1 (основной канал)
3. Выполняется ping 77.88.8.8 через eth2 (резервный канал) - *результат НЕ используется*
4. Если основной канал недоступен и маршрут активен (distance=1), переключается на резервный
5. Если основной канал снова доступен и маршрут на резервном (distance=10), возвращается на основной

## Найденные проблемы
1. **Неиспользуемая переменная**: `lte_ping` определяется, но не используется в логике
2. **Неверная логика переключения**: возможно переключение на неработающий резервный канал
3. **Отсутствие проверки состояния резервного канала** перед переключением

## Рекомендации по улучшению
```
/system script add name=check-internet source={
    :local current_dist [/ip route get [find where gateway=pppoe-out1] distance];
    :local optic_ping [/ping 77.88.8.8 count=3 interval=0.5 interface=pppoe-out1];
    :local lte_ping [/ping 77.88.8.8 count=3 interval=0.5 interface=eth2];

    # Переключение на LTE только если он работает
    :if ($current_dist = 1 && $optic_ping = 0 && $lte_ping > 0) do={
        /log warning "🚨 Main internet is DOWN! Switching to LTE...";
        /ip route set [find where gateway=pppoe-out1] distance=10;
        /ip route set [find where gateway=10.0.1.2] distance=1;
    }

    # Возврат на оптику только если она снова работает
    :if ($current_dist = 10 && $optic_ping > 0) do={
        /log warning "✅ Main internet restored! Switching back to PPPoE...";
        /ip route set [find where gateway=pppoe-out1] distance=1;
        /ip route set [find where gateway=10.0.1.2] distance=2;
    }
}
```

## Заключение
Скрипт в базовом виде работоспособен, но требует доработки для повышения надежности переключений.