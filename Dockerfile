# ---------- 构建阶段：SDK 编译发布 ----------
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# 先还原依赖，充分利用 Docker 层缓存（源码改动不触发重新还原）
COPY CrcWeb.csproj .
RUN dotnet restore

# 再拷贝全部源码并发布
COPY . .
RUN dotnet publish -c Release -o /app/publish --no-restore

# ---------- 运行阶段：Alpine 复合运行时镜像（官方多架构，含 linux/arm64，适配树莓派） ----------
# composite：runtime+aspnet 预合并，压缩后约 45MB/架构（Debian 版约 110MB）；
# 不含 ICU，依赖项目已开启的 InvariantGlobalization=true（无区域格式化需求）
FROM mcr.microsoft.com/dotnet/aspnet:10.0-alpine-composite AS final
WORKDIR /app
COPY --from=build /app/publish .
# 图标副本：放进飞牛「容器图标管家」等工具的约定扫描路径（/app/public），
# 文件名含 favicon 关键词，工具的「容器自带」标签页可直接选作容器/桌面图标
COPY --from=build /app/publish/wwwroot/favicon.ico /app/public/favicon.ico

# 容器内监听 8080（非特权端口）；宿主端口由 -p / compose 映射决定
ENV ASPNETCORE_URLS=http://+:8080 \
    ASPNETCORE_ENVIRONMENT=Production
EXPOSE 8080

ENTRYPOINT ["dotnet", "CrcWeb.dll"]
