# 阶段 1：用 Node 构建 dist
FROM node:24-alpine AS build
WORKDIR /app

# 先拷贝依赖清单并安装，源码改动时可复用这层缓存
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

COPY . .
RUN npm run build

# 阶段 2：用 nginx 托管 dist
FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
