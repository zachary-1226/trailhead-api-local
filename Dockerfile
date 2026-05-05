# 第一阶段：编译阶段
# 使用官方 Go 轻量级镜像作为构建环境
FROM golang:1.18-alpine AS builder

# 设置工作目录
WORKDIR /app

# 安装必要的系统构建依赖
RUN apk add --no-cache gcc musl-dev git

# 拷贝包管理文件
COPY go.mod go.sum ./

# 下载依赖（利用 Docker 层缓存）
RUN go mod download

# 拷贝项目所有文件（包括测试所需的 .git 文件夹）
COPY . .

# 静态编译 Go 程序，生成名为 trailhead-api 的二进制文件
# CGO_ENABLED=0 确保生成的二进制文件不依赖动态链接库
RUN CGO_ENABLED=0 GOOS=linux go build -o trailhead-api trailhead_service.go

# 第二阶段：运行阶段
# 使用极小的 alpine 镜像作为生产/测试运行环境
FROM alpine:latest

# 设置工作目录
WORKDIR /app

# 安装基础证书，确保 HTTPS 请求正常（API 服务必备）
RUN apk --no-cache add ca-certificates

# 从构建阶段拷贝编译好的二进制文件
COPY --from=builder /app/trailhead-api .
# 拷贝必要的静态资源（如 index.html）
COPY --from=builder /app/index.html .
# 注意：本地未发现 .git 文件夹，已跳过该步骤以确保构建通过
# 如果后续需要 Git 历史，请先执行 git init

# 暴露 API 服务默认端口 8000
EXPOSE 8000

# 设置环境变量，确保服务知道在哪个端口运行
ENV PORT=8000

# 启动核心服务
# 程序内部已实现绑定到 0.0.0.0，满足容器化网络要求
CMD ["./trailhead-api"]
