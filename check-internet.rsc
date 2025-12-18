# MikroTik Failover Script
# Скрипт для проверки интернет соединения и переключения между каналами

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

# Создание планировщика для запуска скрипта каждую минуту
/system scheduler add name=monitor-internet interval=1m on-event=check-internet