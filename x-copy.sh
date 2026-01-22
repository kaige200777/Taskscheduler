#!/system/bin/sh

# 任务脚本 x.sh
# 集成钉钉自动化任务和系统监控功能
# 版本: 钉钉自动化 v1.0 + 系统监控

# 脚本信息
SCRIPT_NAME="钉钉自动化任务脚本"
VERSION="2.0"
AUTHOR="AutoScheduler"

# 钉钉自动化日志文件
DING_LOG_FILE="/sdcard/ding_auto.log"

# 日志函数
log() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] [x.sh] $message"
}

# 钉钉日志函数
ding_log() {
    local message="$1"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $message" >> "$DING_LOG_FILE"
}

# 获取系统信息
get_system_info() {
    log "INFO" "=== 开始执行系统监控任务 ==="

    # 基本信息
    log "INFO" "设备型号: $(getprop ro.product.model 2>/dev/null || echo 'Unknown')"
    log "INFO" "Android版本: $(getprop ro.build.version.release 2>/dev/null || echo 'Unknown')"
    log "INFO" "当前时间: $(date)"
    log "INFO" "运行用户: $(whoami 2>/dev/null || echo 'Unknown')"

    # 内存信息
    if [ -f /proc/meminfo ]; then
        local total_mem=$(grep MemTotal /proc/meminfo | awk '{print $2}')
        local free_mem=$(grep MemFree /proc/meminfo | awk '{print $2}')
        log "INFO" "内存使用: $((total_mem / 1024))MB total, $((free_mem / 1024))MB free"
    fi

    # 存储信息
    if [ -d /sdcard ]; then
        local sdcard_size=$(df /sdcard | tail -1 | awk '{print $2}')
        local sdcard_used=$(df /sdcard | tail -1 | awk '{print $3}')
        local sdcard_avail=$(df /sdcard | tail -1 | awk '{print $4}')
        log "INFO" "存储使用: $((sdcard_used / 1024))MB used, $((sdcard_avail / 1024))MB available"
    fi
}

# 执行自定义任务
execute_custom_tasks() {
    log "INFO" "=== 执行自定义任务 ==="

    # 示例任务1：创建测试文件
    local test_file="/sdcard/d/test_$(date +%Y%m%d_%H%M%S).txt"
    echo "测试文件创建时间: $(date)" > "$test_file"
    echo "设备信息: $(getprop ro.product.model)" >> "$test_file"
    log "SUCCESS" "创建测试文件: $test_file"

    # 示例任务2：网络连接测试
    log "INFO" "测试网络连接..."
    if ping -c 1 8.8.8.8 >/dev/null 2>&1; then
        log "SUCCESS" "网络连接正常"
    else
        log "WARNING" "网络连接异常"
    fi

    # 示例任务3：CPU信息
    if [ -f /proc/cpuinfo ]; then
        local cpu_cores=$(grep -c "processor" /proc/cpuinfo)
        log "INFO" "CPU核心数: $cpu_cores"
    fi

    # 示例任务4：电池信息
    if [ -d /sys/class/power_supply/battery ]; then
        local battery_level=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "Unknown")
        local battery_status=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
        log "INFO" "电池状态: $battery_level% ($battery_status)"
    fi
}

# 执行清理任务
cleanup_tasks() {
    log "INFO" "=== 执行清理任务 ==="

    # 清理3天前的测试文件
    local cleanup_count=$(find /sdcard/d -name "test_*.txt" -mtime +3 -delete -print 2>/dev/null | wc -l)
    if [ "$cleanup_count" -gt 0 ]; then
        log "INFO" "清理了 $cleanup_count 个旧测试文件"
    else
        log "INFO" "没有需要清理的旧文件"
    fi

    # 清理日志文件（保留最近3天）
    local log_cleanup=$(find /sdcard/d -name "*.log" -mtime +3 -delete -print 2>/dev/null | wc -l)
    if [ "$log_cleanup" -gt 0 ]; then
        log "INFO" "清理了 $log_cleanup 个旧日志文件"
    fi
}

# 性能监控
performance_monitor() {
    log "INFO" "=== 性能监控 ==="

    # CPU使用率
    if [ -f /proc/loadavg ]; then
        local load_avg=$(cat /proc/loadavg | awk '{print $1}')
        log "INFO" "系统负载: $load_avg"
    fi

    # 进程信息
    local process_count=$(ps | wc -l)
    log "INFO" "运行进程数: $process_count"

    # 温度信息（如果可用）
    if [ -d /sys/class/thermal ]; then
        local temp_zones=$(ls /sys/class/thermal/thermal_zone*/temp 2>/dev/null | wc -l)
        if [ "$temp_zones" -gt 0 ]; then
            log "INFO" "检测到 $temp_zones 个温度传感器"
        fi
    fi
}

# 钉钉自动化任务
execute_dingtalk_automation() {
    ding_log "=== 开始执行钉钉自动化任务 ==="
    log "INFO" "开始钉钉自动化任务..."
    
    # 1. 智能屏幕状态检测和处理
    ding_log "步骤1: 检查屏幕状态..."
    
    # 检查屏幕是否开启 - 改进检测方法
    SCREEN_STATE=$(dumpsys power 2>/dev/null | grep -E "mWakefulness=|Display Power: state=" | head -n 1)
    ding_log "屏幕状态信息: $SCREEN_STATE"
    
    if echo "$SCREEN_STATE" | grep -qE "mWakefulness=Awake|state=ON"; then
        ding_log "屏幕状态: 已开启，保持开启"
        log "INFO" "屏幕已开启"
    else
        ding_log "屏幕关闭，唤醒设备..."
        log "INFO" "唤醒屏幕..."
        input keyevent 26
        sleep 2
        ding_log "尝试滑动解锁..."
        input swipe 300 1340 300 50
        sleep 1
        input keyevent 4
        sleep 1
        input keyevent 4
        sleep 1
        input keyevent 3
        sleep 1
        ding_log "屏幕开启成功"
        log "INFO" "屏幕解锁完成"
    fi
    
    ding_log "屏幕准备就绪，开始主流程..."
    log "INFO" "开始钉钉登录流程..."
    
    # 2. 主任务: 钉钉登录和操作流程
    # 返回桌面
    input keyevent 3
    sleep 1
    # 使用am命令启动应用（更可靠的方式）
    am start -n com.alibaba.android.rimet/.biz.LaunchHomeActivity > /dev/null 2>&1
    
    sleep 20
    
    # 登录过程
    ding_log "开始登录流程..."
    input tap 620 557
    sleep 2
    input text 627706
    sleep 2
    input tap 152 850
    sleep 2
    input tap 360 742
    sleep 2 
    input tap 350 1110
    sleep 2
    input text ddddd1
    sleep 2
    input tap 354 717
    sleep 10
    
    # 登录后操作
    ding_log "执行登录后操作..."
    input tap 320 430
    sleep 5
    input tap 175 1400
    sleep 5
    
    # 获取电量、日期和时间
    BATTERY_LEVEL=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || dumpsys battery | grep level | awk '{print $2}')
    MESSAGE="${BATTERY_LEVEL}"
    
    ding_log "发送消息: $MESSAGE"
    input text "$MESSAGE"
    sleep 2
    input tap 640 860
    sleep 2
    input keyevent 4
    sleep 2
    
    # 退出登录流程
    ding_log "开始退出登录..."
    input tap 523 1383
    sleep 2
    input swipe 300 940 300 50
    sleep 2
    input tap 310 1238
    sleep 2
    input swipe 300 1340 300 50
    sleep 2
    input tap 380 1340
    sleep 2
    input tap 483 866
    sleep 5
    
    # 返回操作
    input keyevent 4
    sleep 2
    input keyevent 4
    sleep 2    
    input keyevent 3
    sleep 2
    
    # 强制停止钉钉
    am force-stop com.alibaba.android.rimet
    input keyevent 26
    
    ding_log "=== 钉钉自动化脚本执行完成 ==="
    log "SUCCESS" "钉钉自动化任务完成"
}

# 错误处理
error_handling() {
    if [ $? -ne 0 ]; then
        log "ERROR" "脚本执行过程中出现错误"
        return 1
    else
        log "SUCCESS" "所有任务执行完成"
        return 0
    fi
}

# 主函数
main() {
    log "INFO" "启动 $SCRIPT_NAME v$VERSION"
    log "INFO" "=== 执行系统监控任务 ==="
    
    # 执行系统监控任务
    get_system_info
    execute_custom_tasks
    performance_monitor
    cleanup_tasks
    
    log "INFO" "=== 执行钉钉自动化任务 ==="
    
    # 执行钉钉自动化任务
    execute_dingtalk_automation
    
    # 错误检查
    error_handling
    
    log "INFO" "=== 脚本执行结束 ==="
}

# 启动脚本
main "$@"
