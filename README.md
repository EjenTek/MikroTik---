# MikroTik Failover: eth + lte
Решение для сети: автоматическое переключение между основным каналом и резервным при падении интернета.

## Особенности

- Проверяет доступность **через конкретный интерфейс**, а не через маршрут по умолчанию
- Не нагружает память — нет постоянных логов
- Состояние определяется по `distance` маршрута — без временных файлов


## Конфигурация 

- MikroTik RouterOS 6.45+ / 7.x
- PPPoE на основном канале (`pppoe-out1`)
- LTE как второй шлюз (например, hAP LTE 6)


# Failover: Оптика + LTE

## Логика
- Основной канал: `pppoe-out1` (`distance=1`)
- Резервный: `eth2 → 10.0.1.2` (`distance=2`)
- При падении оптики: `distance=10`, `LTE distance=1`
- Возврат при восстановлении пинга **через pppoe-out1**

## Скрипт: check-internet
```routeros
/system script add name=check-internet source={
    :local current_dist [/ip route get [find where gateway=pppoe-out1] distance];
    :local optic_ping [/ping 77.88.8.8 count=3 interval=0.5 interface=pppoe-out1];
    :local lte_ping [/ping 77.88.8.8 count=3 interval=0.5 interface=eth2];

    # Переключение на LTE
    :if ($current_dist = 1 && $optic_ping = 0) do={
        /log warning "🚨 Main internet is DOWN! Switching to LTE...";
        /ip route set [find where gateway=pppoe-out1] distance=10;
        /ip route set [find where gateway=10.0.1.2] distance=1;
    }

    # Возврат на оптику
    :if ($current_dist = 10 && $optic_ping > 0) do={
        /log warning "✅ Main internet restored! Switching back to PPPoE...";
        /ip route set [find where gateway=pppoe-out1] distance=1;
        /ip route set [find where gateway=10.0.1.2] distance=2;
    }
}



## Запуск каждую 1 минуту для проверки.
/system scheduler add name=monitor-internet interval=1m on-event=check-internet


