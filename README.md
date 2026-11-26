# 青青草原伪装站一键脚本

给 3x-ui + REALITY 用的伪装站脚本，网页是青青草原，装好后每次运行自动拉最新版。

## 一键安装

```bash
curl -fsSL https://raw.githubusercontent.com/bigcow666/qingqingcaoyuan-nginx/main/qingqingcaoyuan.sh | bash
```

用 wget 也一样：

```bash
wget -qO- https://raw.githubusercontent.com/bigcow666/qingqingcaoyuan-nginx/main/qingqingcaoyuan.sh | bash
```

## 简单说明

- 第一次安装：先把脚本开头四个参数填上自己的域名、面板端口、面板路径再运行
- 已经装过的机器：参数留空直接运行就行，会自动读现有的值，不用再输
- 每次运行都会重新拉一遍最新青青草原，不用手动更新网页
- Nginx 只监听内部 sock 不占端口，主进程读证书、worker 用 www-data 干活
- 装完最后一步：去 3x-ui 面板，把 REALITY 入站的 dest 目标填 /dev/shm/reality.sock
