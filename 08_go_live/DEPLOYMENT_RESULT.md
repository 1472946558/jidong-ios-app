# 悸动部署结果

## 当前公网地址

- API Base URL：`http://del.social.meteor-x.com`
- 健康检查：`http://del.social.meteor-x.com/health`

## 实际部署形态

- 服务器：`8.163.54.124`
- SSH 用户：`root`
- 部署目录：`/opt/social/jidong`
- 运行方式：`nginx + systemd + Java 21 + MySQL 8`
- systemd 服务名：`jidong-backend`
- 本机监听：`127.0.0.1:8787`
- 数据库：宿主机 `MySQL 8.0`

## 为什么没有走容器公网版

- 服务器无法稳定访问 `Docker Hub`
- 首次拉取 `mysql:8.0` 和 Java 基础镜像超时
- 为了尽快把演示环境跑通，最终落地为宿主机常驻服务

## 已完成验证

- `curl http://del.social.meteor-x.com/health`
- `./scripts/smoke_test.sh http://del.social.meteor-x.com`
- 烟测通过链路：
  - 验证码获取
  - 登录
  - bootstrap
  - 关注
  - 发帖
  - 点赞
  - 评论
  - 举报

## iOS 对接地址

- Release `TREEHOLE_API_BASE_URL`：
  - `http://del.social.meteor-x.com/api/v1/`

## 运维命令

```bash
ssh root@8.163.54.124 "systemctl status jidong-backend --no-pager"
ssh root@8.163.54.124 "systemctl restart jidong-backend"
ssh root@8.163.54.124 "journalctl -u jidong-backend -n 200 --no-pager"
ssh root@8.163.54.124 "curl -fsS http://127.0.0.1:8787/health"
```

## 反代路由

`del.social.meteor-x.com` 已新增：

```nginx
location / {
    proxy_pass http://127.0.0.1:8787;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
}
```

## 当前状态

这套后端已经在我们自己的域名下跑通，可用于真机联调、客户录屏演示和当面演示。
