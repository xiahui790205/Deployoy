# Deployly

一个「上传即部署」的静态站点托管平台：登录用户上传 ZIP 或 HTML 文件，系统自动解包并生成可直接访问的网址；访客可以在首页浏览所有人发布的项目。

**语言 / Language：** [简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md)



## Docker 部署（含飞牛 NAS / 群晖 NAS）

仓库用分支区分部署方式：`main` 分支是纯网页版源码，**Docker / NAS 相关文件只放在 `docker` 分支**。部署前请先切换到该分支：

```bash
git clone https://github.com/xiahui790205/Deployoy.git
cd Deployoy
git checkout docker
```

该分支包含 `Dockerfile`、`docker-compose.yml`、`.dockerignore`、自动发布工作流 `.github/workflows/docker-publish.yml`，以及打包好的 `deployly-nas.zip`。

### 方式一：Docker Compose（通用 Linux / 服务器）

```bash
# 1. 编辑 docker-compose.yml，把 ADMIN_PASSWORD 改成强密码

# 2. 后台启动并构建镜像
docker compose up -d --build
```

然后打开 <http://服务器IP:3000>。

`docker-compose.yml` 要点：

| 配置项 | 说明 |
| --- | --- |
| 端口 `3000:3000` | 宿主 3000 映射到容器；如需换端口，请同时修改 `ports` 与环境变量 `PORT` |
| `restart: unless-stopped` | 开机自启、异常自动重启 |
| `./app.py` / `./static` 只读挂载 | 更新代码后替换文件并重启容器即可，无需重建镜像 |
| `./data` / `./deployments` 挂载 | 用户数据与上传站点持久化保存在宿主目录 |

常用命令：

```bash
docker compose logs -f      # 查看日志
docker compose restart      # 重启
docker compose down         # 停止并移除容器
```

### 方式二：飞牛 NAS（fnOS）

1. 在 NAS 上新建文件夹，例如 `/docker/deployly`。
2. 将 `docker` 分支里的 `deployly-nas.zip` 上传并解压到该文件夹（内含 `app.py`、`static/`、`Dockerfile`、`docker-compose.yml` 等）。
3. 编辑 `docker-compose.yml`，把 `ADMIN_PASSWORD` 改成强密码。
4. 打开飞牛 NAS 的 **Docker / 容器管理** → **Compose / 项目** → 新建项目，目录选择刚才的文件夹，点击启动。
5. 浏览器访问 `http://NAS的IP:3000`。

> 首次启动会自动创建管理员账号，请及时修改默认密码。`data/` 与 `deployments/` 目录会在首次启动时自动生成，用于持久化用户数据和上传的站点。

### 方式三：群晖 NAS（Synology DSM）

群晖 DSM 7.x 推荐用 **Container Manager（容器管理器）** 的「项目」功能直接运行 `docker-compose.yml`；DSM 6.x 则使用 **Docker 套件** 配合 SSH 命令。

**DSM 7.x（Container Manager，图形界面）**

1. 在 File Station 中新建共享文件夹或目录，例如 `/docker/deployly`（若已有 `docker` 共享文件夹，直接在其下建 `deployly` 子目录）。
2. 将 `docker` 分支里的 `deployly-nas.zip` 上传并解压到该目录（内含 `app.py`、`static/`、`Dockerfile`、`docker-compose.yml` 等）。
3. 用文本编辑器打开 `docker-compose.yml`，把 `ADMIN_PASSWORD` 改成强密码；若 3000 端口被占用，可同时把 `ports` 与 `PORT` 改成例如 `3001`。
4. 打开 **Container Manager** → **项目** → **新增** → 项目名称填 `deployly`，路径选择刚才的文件夹（需在「转到」中选中含 `docker-compose.yml` 的目录），点击**创建**。
5. 构建完成后项目自动启动；若未启动，点**启动**。
6. 浏览器访问 `http://NAS的IP:3000`（若改了端口则填对应端口）。

**DSM 6.x（Docker 套件 + SSH）**

1. 在套件中心安装 **Docker**，并在 File Station 中把 `deployly-nas.zip` 解压到 `/volume1/docker/deployly`，编辑 `docker-compose.yml` 修改密码。
2. 通过 SSH 登录 NAS，执行：

```bash
cd /volume1/docker/deployly
sudo docker compose up -d --build
```

3. 浏览器访问 `http://NAS的IP:3000`。

**群晖常见问题**

| 问题 | 处理方式 |
| --- | --- |
| 容器启动后访问不到 | 确认 `ports` 中的宿主端口未被占用（DSM 占用 5000/5001，3000 通常空闲）；检查 Container Manager → 项目 → 日志 |
| 提示权限不足 / 无法写入 `data/` | 在 File Station 中给 `deployly` 目录赋予 `docker` 用户组读写权限，或 SSH 执行 `sudo chown -R 1000:1000 /volume1/docker/deployly` |
| 注册号/上传后文件丢失 | 确认 `./data` 与 `./deployments` 已挂载到宿主目录，不要只依赖容器可写层 |
| 想用域名 + HTTPS 访问 | 在 **控制面板 → 门户 → 反向代理** 中将域名 443 转发到本机 `http://localhost:3000`，并申请 Let's Encrypt 证书 |

> 首次启动会自动创建管理员账号 `admin`，请及时修改默认密码；`demo` 环境变量设为 `true` 时仅管理员可上传文件，适合公开演示。

### 发布到 Docker Hub（GitHub Actions 自动构建）

`docker` 分支自带 `.github/workflows/docker-publish.yml`，配置一次即可自动构建并推送镜像到 Docker Hub，之后在 NAS 上直接拉取镜像、无需本地构建。

1. 在 [Docker Hub](https://hub.docker.com) 注册账号并创建仓库 `<你的用户名>/deployly`；到 **Account Settings → Security → New Access Token** 生成具备 Read & Write 权限的 Access Token。
2. 在 GitHub 仓库 **Settings → Secrets and variables → Actions → New repository secret** 添加：
   - `DOCKERHUB_USERNAME`：Docker Hub 用户名
   - `DOCKERHUB_TOKEN`：上一步生成的 Access Token
3. 向 `docker` 分支推送提交即自动构建；也可在 **Actions → Publish Docker image to Docker Hub → Run workflow** 手动触发，或推送 `v*` 标签发布版本。

镜像标签规则：推送到 `docker` 分支或手动触发会更新 `<用户名>/deployly:latest` 与 `sha-<短哈希>`；推送 `v1.0.0` 等标签会生成 `<用户名>/deployly:v1.0.0`。

**用已发布的镜像部署**：把 `docker-compose.yml` 里的 `build: .` 改为 `image: <你的Docker用户名>/deployly:latest`，保留 `data/`、`deployments/` 挂载即可：

```bash
docker run -d -p 3000:3000 -e ADMIN_PASSWORD='请改成强密码' \
  -v "$PWD/data:/app/data" -v "$PWD/deployments:/app/deployments" \
  <你的Docker用户名>/deployly:latest
```

> 镜像已包含 `app.py` 与 `static/`，可独立运行；compose 中保留 `./app.py`、`./static` 只读挂载时，仍可在不重建镜像的情况下直接替换代码并重启容器。

## 部署到 Cloudflare Workers？

**结论：当前版本无法直接部署到 Cloudflare Workers。**

原因是两者运行模型不同，不是改一条命令就能解决：

| 本项目依赖 | Cloudflare Workers 的限制 |
| --- | --- |
| Python + FastAPI + Uvicorn 常驻进程 | Workers 是 V8 Isolate 上的短生命周期请求模型，不运行 Uvicorn 这类 Python ASGI 服务器 |
| 写入本地目录 `deployments/` 保存上传文件 | Workers 没有可写本地文件系统，必须用 R2 / KV 等绑定存储 |
| 本地 JSON 文件保存用户与会话 | 同上，需迁移到 KV / D1 |
| `FileResponse` 直接从磁盘读取站点文件 | 需改为从 R2 读取并通过 Response 返回 |
| PBKDF2 在请求中同步计算 | Workers 有 CPU 时间限制，高迭代哈希可能超时，建议改用 Web Crypto |

### 可行的替代方案

**方案 A：Cloudflare Containers（改动较小）**

Cloudflare Containers 可以运行 Docker 容器，能保留 Python/FastAPI 代码。但本地文件仍然不能持久化，需要把 `data/` 和 `deployments/` 换成 R2 或持久化卷，并确认容器实例的生命週期符合需求。适合想留在 Cloudflare 生态、又不想重写后端的场景。

**方案 B：普通 VPS / 云主机（最省事）**

直接在本项目目录运行：

```bash
pip install -r requirements.txt
python app.py
```

用 Nginx 反代 3000 端口并配置 HTTPS 即可。本地 JSON 与目录存储可直接使用，无需改动代码。这是目前最推荐的方式。

**方案 C：改写成 Workers 原生版本（工作量最大）**

若一定要跑在 Workers 上，需要另起一个相容实现：

- 用 Hono 等路由框架替代 FastAPI
- 上传文件写入 R2，站点元数据写入 KV 或 D1
- 会话改用签名的 Cookie 或 Durable Objects
- 密码哈希改用 Web Crypto API（PBKDF2 / Argon2 需注意 CPU 限额）

本项目目前不包含这套实现。

## 限制

- 仅支持静态站点（HTML / CSS / JS），不执行 `npm run build` 等构建流程
- 压缩包上限 50MB，解压后上限 150MB，文件数上限 800
- 单实例本地存储，不适合多副本横向扩展
- Cloudflare Workers 无法直接部署，见上一节
