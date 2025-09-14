#!/bin/bash

# TradingAgents-CN 服务停止脚本
# 按顺序停止: Web应用 -> Redis -> MongoDB

echo "⏹️ TradingAgents-CN 服务停止脚本"
echo "=================================="

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查进程是否存在
check_process() {
    local pid=$1
    if kill -0 $pid 2>/dev/null; then
        return 0  # 进程存在
    else
        return 1  # 进程不存在
    fi
}

# 1. 停止 Web 应用
log_info "1. 停止 Web 应用..."

# 检查PID文件
if [ -f "logs/web_app.pid" ]; then
    WEB_PID=$(cat logs/web_app.pid)
    if check_process $WEB_PID; then
        log_info "正在停止Web应用 (PID: $WEB_PID)..."
        kill $WEB_PID
        
        # 等待进程结束
        local count=0
        while check_process $WEB_PID && [ $count -lt 10 ]; do
            echo -n "."
            sleep 1
            count=$((count + 1))
        done
        
        if check_process $WEB_PID; then
            log_warning "Web应用未正常停止，强制终止..."
            kill -9 $WEB_PID
        fi
        
        log_success "Web应用已停止"
    else
        log_warning "Web应用进程不存在 (PID: $WEB_PID)"
    fi
    
    # 清理PID文件
    rm -f logs/web_app.pid
else
    log_warning "未找到Web应用PID文件"
    
    # 尝试通过端口查找并停止进程
    WEB_PROCESS=$(lsof -ti:8501 2>/dev/null)
    if [ ! -z "$WEB_PROCESS" ]; then
        log_info "发现端口8501上的进程，正在停止..."
        kill $WEB_PROCESS
        log_success "Web应用已停止"
    else
        log_info "未发现运行中的Web应用"
    fi
fi

# 2. 停止 Redis
log_info "2. 停止 Redis..."
if brew services list | grep redis | grep started > /dev/null 2>&1; then
    brew services stop redis
    log_success "Redis 已停止"
else
    log_warning "Redis 未运行"
fi

# 3. 停止 MongoDB
log_info "3. 停止 MongoDB..."
if brew services list | grep mongodb-community | grep started > /dev/null 2>&1; then
    brew services stop mongodb/brew/mongodb-community
    log_success "MongoDB 已停止"
else
    log_warning "MongoDB 未运行"
fi

echo ""
log_success "所有服务已停止!"
echo "==================================" 