# ---------------------------------------------------------------------------
# 多阶段构建：
#   1. build   —— 用 Node 安装依赖并执行 `npm run build`，产出 dist/
#   2. runtime —— 只把 dist/ 放进 nginx，镜像小、无 Node/源码泄漏
#
# 构建：docker build -t my-vue-project002 .
# 运行：docker run -d --name my-vue-app -p 8080:80 my-vue-project002
# 访问：http://localhost:8080
# ---------------------------------------------------------------------------

# ---------- 阶段 1：构建 ----------
FROM node:24-alpine AS build

WORKDIR /app

# 先只拷贝依赖清单：源码改动时仍能复用依赖安装层
COPY package.json package-lock.json ./

# 依赖走 lockfile 里记录的镜像源（registry.npmmirror.com），--no-audit/--no-fund 加速
RUN npm ci --no-audit --no-fund

# 再拷贝源码并构建（type-check + vite build）
COPY . .

RUN npm run build

# ---------- 阶段 2：运行 ----------
FROM nginx:alpine AS runtime

# 自定义 nginx 配置：SPA 路由回退、gzip、静态资源缓存
COPY nginx.conf /etc/nginx/conf.d/default.conf

# 拷贝构建产物
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80

# 容器健康检查（nginx:alpine 自带 busybox wget）
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q --spider http://127.0.0.1/ || exit 1

# 前台运行，保持容器存活
CMD ["nginx", "-g", "daemon off;"]
