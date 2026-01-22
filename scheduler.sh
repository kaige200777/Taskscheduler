#!/bin/sh

# 超简化版主调度脚本，用于在手机Linux下实现定时任务和深度休眠

# 配置文件路径
CONFIG_FILE="/sdcard/trae/scheduler.conf"

# 设置默认值
WORK_DIR="/sdcard/trae"
TIME_POINTS="07:50,11:50,13:50,16:50"
SCRIPT_TO_RUN="$WORK_DIR/x.sh"
LOG_FILE="$WORK_DIR/scheduler.log"
PID_FILE="$WORK_DIR/scheduler.pid"
CHECK_INTERVAL=60
LOG_LEVEL="INFO"

# 从配置文件读取配置
if [ -f "$CONFIG_FILE" ]; then
    # 使用source命令直接读取配置文件，这样可以直接导入变量
    # 先创建一个临时文件，去除配置文件中的注释、引号和Windows换行符
    TEMP_CONFIG=$(mktemp)
    cat "$CONFIG_FILE" | sed 's/\s*#.*$//' | sed 's/"//g' | sed 's/\r$//' | grep -v '^$' > "$TEMP_CONFIG"
    
    # 导入配置变量
    . "$TEMP_CONFIG"
    
    # 清理临时文件
    rm -f "$TEMP_CONFIG"
    
    # 确保WORK_DIR被正确设置
    WORK_DIR=${WORK_DIR:-"/sdcard/trae"}
    # 修复路径中的变量引用
    SCRIPT_TO_RUN=$(echo "$SCRIPT_TO_RUN" | sed "s|\$WORK_DIR|$WORK_DIR|g")
    LOG_FILE=$(echo "$LOG_FILE" | sed "s|\$WORK_DIR|$WORK_DIR|g")
    PID_FILE=$(echo "$PID_FILE" | sed "s|\$WORK_DIR|$WORK_DIR|g")
else
    # 配置文件不存在，使用默认值
    echo "配置文件 $CONFIG_FILE 不存在，使用默认配置"
fi

# 获取当前日志级别的数值
get_log_level_value() {
    case "$LOG_LEVEL" in
        DEBUG) echo "0" ;;
        INFO) echo "1" ;;
        WARNING) echo "2" ;;
        ERROR) echo "3" ;;
        *) echo "1" ;;
    esac
}

# 函数：记录日志，支持日志级别
log() {
    local message="$1"
    local level="INFO"
    
    # 检查是否带有日志级别前缀（使用兼容的方法）
    if echo "$message" | grep -q '^\[(DEBUG\|INFO\|WARNING\|ERROR)\]'; then
        level=$(echo "$message" | sed 's/^\[\([^]]*\)\].*/\1/')
        message=$(echo "$message" | sed 's/^\[[^]]*\] //')
    fi
    
    # 获取当前日志级别数值
    local current_level=$(get_log_level_value)
    
    # 日志级别对应的数值
    local level_value
    case "$level" in
        DEBUG) level_value=0 ;;
        INFO) level_value=1 ;;
        WARNING) level_value=2 ;;
        ERROR) level_value=3 ;;
        *) level_value=1 ;;
    esac
    
    # 只有当日志级别数值大于等于当前设置时才记录
    if [ "$level_value" -ge "$current_level" ]; then
        local timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
        echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
        echo "[$timestamp] [$level] $message"
    fi
}

# 单进程保证：检查是否已有进程在运行
if [ -f "$PID_FILE" ]; then
    existing_pid=$(cat "$PID_FILE")
    if ps -p "$existing_pid" > /dev/null 2>&1; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误：调度器已在运行，PID: $existing_pid"
        exit 1
    else
        # PID文件存在但进程已结束，删除旧PID文件
        rm -f "$PID_FILE"
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：发现旧PID文件，已删除"
    fi
fi

# 写入当前PID到PID文件
echo $$ > "$PID_FILE"
log "PID文件已创建：$PID_FILE，PID: $$"

# 函数：获取当前时间（HH:MM）
get_current_time() {
    date '+%H:%M'
}

# 函数：获取当前小时
get_current_hour() {
    date '+%H'
}

# 初始化日志
log "[INFO] 启动简化版调度器"
log "[INFO] 配置的时间点：$TIME_POINTS"
log "[INFO] 要执行的脚本：$SCRIPT_TO_RUN"
log "[INFO] 检查间隔：$CHECK_INTERVAL 秒"
log "[INFO] 日志级别：$LOG_LEVEL"

# 创建任务状态目录
mkdir -p "$WORK_DIR/tasks"

# 主循环
while true; do
    current_hour=$(get_current_hour)
    current_time=$(get_current_time)
    
    log "[DEBUG] 检查时间：$current_time"
    
    # 检查是否需要进入深度休眠（6:00前或20:00后）
    if [ "$current_hour" -lt "06" ] || [ "$current_hour" -ge "20" ]; then
        # 从配置的时间点中获取最早的时间点作为下次任务时间
    OLD_IFS=$IFS
    IFS=","
    earliest_time="24:00"
    for time_point in $TIME_POINTS; do
        # 跳过空时间点
        if [ -z "$time_point" ]; then
            continue
        fi
        
        # 比较时间，找出最早的时间点
        if [ "$time_point" \< "$earliest_time" ]; then
            earliest_time="$time_point"
        fi
    done
    IFS=$OLD_IFS
        
        # 使用找到的最早时间点作为下次任务时间
        next_task_time="$earliest_time"
        
        # 简化非工作时间处理：不使用复杂的日期计算，直接使用固定间隔
        # 非工作时间（6:00前或20:00后）统一使用较长的检查间隔
        log "[DEBUG] 进入非工作时间模式，使用固定检查间隔"
        
        # 根据当前时间调整检查间隔
        if [ "$current_hour" -ge "20" ] || [ "$current_hour" -lt "06" ]; then
            # 深夜时间，使用最长检查间隔
            check_interval=18000  # 5小时
            log "[DEBUG] 深夜时间，使用检查间隔18000秒"
        else
            # 其他非工作时间，使用中等检查间隔
            check_interval=3600   # 2小时
            log "[DEBUG] 非工作时间，使用检查间隔3600秒"    
        fi
        
        # 重置时间差变量，避免后续使用
        time_until_next=0
        
        log "[DEBUG] 进入休眠状态，$check_interval 秒后唤醒"
        
        # 尝试不同的休眠方式
        if [ -w "/sys/power/state" ]; then
            log "[DEBUG] 尝试写入sysfs进行深度休眠 $check_interval 秒"
            echo mem > /sys/power/state 2>/dev/null || log "[WARNING] 写入sysfs失败，使用sleep代替"
        else
            # 使用固定的检查间隔进行sleep
            log "[DEBUG] 使用sleep进行休眠 $check_interval 秒"
            sleep "$check_interval"
        fi
        
        # 唤醒后继续循环
        log "[DEBUG] 唤醒，继续执行"
        continue
    fi
       
    # 分割时间点并检查每个时间点
    OLD_IFS=$IFS
    IFS=","
    for time_point in $TIME_POINTS; do
        IFS=$OLD_IFS
        
        # 跳过空时间点
        if [ -z "$time_point" ]; then
            continue
        fi
        
        log "[DEBUG] 检查任务：时间点 $time_point"
        
        # 检查任务是否已经执行过
        TASK_MARKER="$WORK_DIR/tasks/$(date '+%Y%m%d')_${time_point//:/_}.done"
        if [ -f "$TASK_MARKER" ]; then
            log "[DEBUG] 任务 $time_point 今日已执行"
            continue
        fi
        
        # 直接比较时间字符串（HH:MM格式）
        if [ "$current_time" = "$time_point" ] || [ "$current_time" \> "$time_point" ]; then
            # 计算时间差（分钟）
            # 将时间转换为秒数进行计算
            current_seconds=$(date -d "$current_time" +%s 2>/dev/null || echo 0)
            task_seconds=$(date -d "$time_point" +%s 2>/dev/null || echo 0)
            
            if [ "$current_seconds" -gt "0" ] && [ "$task_seconds" -gt "0" ]; then
                time_diff=$(( (current_seconds - task_seconds) / 60 ))
                log "[DEBUG] 时间差：$time_diff 分钟"
                
                # 如果时间差在0-30分钟之间，执行任务
                if [ "$time_diff" -ge "0" ] && [ "$time_diff" -le "30" ]; then
                    log "[INFO] 执行任务：$SCRIPT_TO_RUN（时间点：$time_point）"
                    
                    # 执行脚本，添加详细的错误处理和日志记录
                    log "[DEBUG] 准备执行脚本：$SCRIPT_TO_RUN"
                    log "[DEBUG] 当前工作目录：$(pwd)"
                    log "[DEBUG] 脚本权限：$(ls -la "$SCRIPT_TO_RUN")"
                    
                    # 执行脚本并捕获完整输出和退出码
                    script_output=$(sh "$SCRIPT_TO_RUN" 2>&1)
                    script_exit=$?
                    
                    if [ "$script_exit" -eq 0 ]; then
                        log "[INFO] 成功执行 $SCRIPT_TO_RUN，退出码：$script_exit"
                        log "[DEBUG] 脚本输出：$script_output"
                    else
                        log "[WARNING] 执行 $SCRIPT_TO_RUN 失败，退出码：$script_exit"
                        log "[WARNING] 错误输出：$script_output"
                    fi
                    
                    # 标记任务已执行
                    touch "$TASK_MARKER"
                    log "[DEBUG] 任务已标记为完成：$TASK_MARKER"
                fi
            else
                # 简单比较：如果当前时间大于等于任务时间，且在同一天，执行任务
                log "[DEBUG] 使用简单时间比较"
                
                # 获取当前小时和分钟
                current_h=$(echo "$current_time" | cut -d':' -f1)
                current_m=$(echo "$current_time" | cut -d':' -f2)
                task_h=$(echo "$time_point" | cut -d':' -f1)
                task_m=$(echo "$time_point" | cut -d':' -f2)
                
                # 检查是否在同一天的合理时间范围内
                if [ "$current_h" -eq "$task_h" ]; then
                    if [ "$current_m" -ge "$task_m" ]; then
                        log "[INFO] 执行任务：$SCRIPT_TO_RUN（时间点：$time_point）"
                        sh "$SCRIPT_TO_RUN" >> "$LOG_FILE" 2>&1 || log "[WARNING] 执行 $SCRIPT_TO_RUN 失败！"
                        touch "$TASK_MARKER"
                        log "[DEBUG] 任务已标记为完成：$TASK_MARKER"
                    fi
                elif [ "$current_h" -gt "$task_h" ]; then
                    # 小时已过，检查是否在30分钟内
                    hour_diff=$((current_h - task_h))
                    if [ "$hour_diff" -eq "1" ] && [ "$current_m" -le "30" ]; then
                        log "[INFO] 执行任务：$SCRIPT_TO_RUN（时间点：$time_point）"
                        sh "$SCRIPT_TO_RUN" >> "$LOG_FILE" 2>&1 || log "[WARNING] 执行 $SCRIPT_TO_RUN 失败！"
                        touch "$TASK_MARKER"
                        log "[DEBUG] 任务已标记为完成：$TASK_MARKER"
                    elif [ "$hour_diff" -eq "0" ]; then
                        log "[INFO] 执行任务：$SCRIPT_TO_RUN（时间点：$time_point）"
                        sh "$SCRIPT_TO_RUN" >> "$LOG_FILE" 2>&1 || log "[WARNING] 执行 $SCRIPT_TO_RUN 失败！"
                        touch "$TASK_MARKER"
                        log "[DEBUG] 任务已标记为完成：$TASK_MARKER"
                    fi
                fi
            fi
        fi
        
        OLD_IFS=$IFS
        IFS=","
    done
    IFS=$OLD_IFS
    
    # 在工作时间内，根据距离下次任务的时间调整检查间隔
    # 计算下次任务的时间
    next_task=""
    next_task_minutes=0
    
    current_minutes=$((current_hour * 60 + $(echo "$current_time" | cut -d':' -f2)))
    
    # 遍历所有时间点，找到下一个要执行的任务
    OLD_IFS=$IFS
    IFS=","
    for time_point in $TIME_POINTS; do
        IFS=$OLD_IFS
        
        if [ -z "$time_point" ]; then
            continue
        fi
        
        # 跳过已执行的任务
        TASK_MARKER="$WORK_DIR/tasks/$(date '+%Y%m%d')_${time_point//:/_}.done"
        if [ -f "$TASK_MARKER" ]; then
            continue
        fi
        
        # 转换时间点为分钟数
        task_h=$(echo "$time_point" | cut -d':' -f1)
        task_m=$(echo "$time_point" | cut -d':' -f2)
        task_minutes=$((task_h * 60 + task_m))
        
        # 找到下一个任务（时间点大于当前时间）
        if [ "$task_minutes" -gt "$current_minutes" ]; then
            if [ -z "$next_task" ] || [ "$task_minutes" -lt "$next_task_minutes" ]; then
                next_task="$time_point"
                next_task_minutes=$task_minutes
            fi
        fi
        
        OLD_IFS=$IFS
        IFS=","
    done
    IFS=$OLD_IFS
    
    if [ -n "$next_task" ]; then
        # 计算距离下次任务的时间（秒）
        time_until_next=$(((next_task_minutes - current_minutes) * 60))
        log "[DEBUG] 距离下次任务 $next_task 还有 $time_until_next 秒"
        
        # 根据距离下次任务的时间调整检查间隔
        if [ "$time_until_next" -gt "900" ]; then
            # 距离下次任务 > 900秒（15分钟），每300秒（5分钟）检查一次
            work_check_interval=300
            log "[DEBUG] 工作时间：距离下次任务 > 15分钟，每300秒检查一次"
        elif [ "$time_until_next" -gt "300" ]; then
            # 距离下次任务 300-900秒（5-15分钟），每60秒（1分钟）检查一次
            work_check_interval=60
            log "[DEBUG] 工作时间：距离下次任务 5-15分钟，每60秒检查一次"
        else
            # 距离下次任务 ≤ 300秒（5分钟），每30秒（30秒）检查一次
            work_check_interval=30
            log "[DEBUG] 工作时间：距离下次任务 ≤ 5分钟，每30秒检查一次"
        fi
    else
        # 没有找到下次任务，使用默认间隔1800秒
        work_check_interval=1800
        log "[DEBUG] 工作时间：今日所有任务已执行或无后续任务，每1800秒检查一次"
    fi
    
    # 等待调整后的间隔后再次检查
    log "[DEBUG] 计划等待 $work_check_interval 秒后再次检查"
    
    # 如果距离下次任务的时间小于工作检查间隔，使用更精确的sleep时间
    actual_work_sleep=$work_check_interval
    if [ -n "$next_task" ]; then
        if [ "$time_until_next" -le "900" ]; then
            # 距离下次任务 ≤ 15分钟，直接休眠到下次任务前10秒
            actual_work_sleep=$((time_until_next - 10))
            if [ "$actual_work_sleep" -lt "10" ]; then
                actual_work_sleep=10
            fi
            log "[DEBUG] 距离下次任务时间较近，调整sleep时间为 $actual_work_sleep 秒"
        else
            # 距离下次任务 > 15分钟，直接休眠到距离下次任务还有900秒（15分钟）
            actual_work_sleep=$((time_until_next - 900))
            if [ "$actual_work_sleep" -lt "300" ]; then
                actual_work_sleep=300
            fi
            log "[DEBUG] 距离下次任务时间较远，调整sleep时间为 $actual_work_sleep 秒，将在距离下次任务900秒时再次检查"
        fi
    fi
    
    sleep $actual_work_sleep
done
