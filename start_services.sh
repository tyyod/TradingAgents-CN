#!/bin/bash

# TradingAgents-CN 服务启动脚本
# 按顺序启动: MongoDB -> Redis -> Web应用

set -e  # 遇到错误时退出

echo "🚀 TradingAgents-CN 服务启动脚本"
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

# 检查服务是否运行
check_service() {
    local service_name=$1
    local check_command=$2
    
    if eval "$check_command" > /dev/null 2>&1; then
        return 0  # 服务正在运行
    else
        return 1  # 服务未运行
    fi
}

# 等待服务启动
wait_for_service() {
    local service_name=$1
    local check_command=$2
    local max_attempts=30
    local attempt=1
    
    log_info "等待 $service_name 启动..."
    
    while [ $attempt -le $max_attempts ]; do
        if check_service "$service_name" "$check_command"; then
            log_success "$service_name 已启动"
            return 0
        fi
        
        echo -n "."
        sleep 2
        attempt=$((attempt + 1))
    done
    
    log_error "$service_name 启动超时"
    return 1
}

# 1. 启动 MongoDB
log_info "1. 启动 MongoDB..."
if check_service "MongoDB" "brew services list | grep mongodb-community | grep started"; then
    log_warning "MongoDB 已经在运行"
else
    brew services start mongodb/brew/mongodb-community
    wait_for_service "MongoDB" "brew services list | grep mongodb-community | grep started"
fi

# 2. 启动 Redis
log_info "2. 启动 Redis..."
if check_service "Redis" "brew services list | grep redis | grep started"; then
    log_warning "Redis 已经在运行"
else
    brew services start redis
    wait_for_service "Redis" "brew services list | grep redis | grep started"
fi

# 3. 检查虚拟环境
log_info "3. 检查Python环境..."
if [[ "$VIRTUAL_ENV" != "" ]]; then
    log_success "虚拟环境已激活: $VIRTUAL_ENV"
else
    log_warning "未检测到虚拟环境，建议激活虚拟环境"
    if [ -d "env" ]; then
        log_info "发现本地虚拟环境，正在激活..."
        source env/bin/activate
    fi
fi

# 4. 启动 Web 应用
log_info "4. 启动 Web 应用..."
log_info "Web应用将在 http://localhost:8501 启动"
log_info "按 Ctrl+C 停止所有服务"

# 创建PID文件目录
mkdir -p logs

# 启动Web应用并保存PID
python start_web.py &
WEB_PID=$!
echo $WEB_PID > logs/web_app.pid

log_success "所有服务已启动!"
log_info "Web应用PID: $WEB_PID"
log_info "访问地址: http://localhost:8501"

# 等待Web应用
wait $WEB_PID

# 清理PID文件
rm -f logs/web_app.pid
log_info "Web应用已停止" 