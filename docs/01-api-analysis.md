# 黄果短剧三项目 API 与接口功能分析

> 分析对象（`refe/` 下三个项目），结论来自源码与仓库内实测文档交叉核对。
> 本文件是 Flutter 客户端数据层设计的**事实来源**。

## 1. 分析对象

| 项目 | 技术形态 | 定位 |
|---|---|---|
| `refe/huangguo-web` | Cloudflare Worker + 静态前端 | API 代理层：反爬签名、dx150 加密、封面解密、HLS 代理 |
| `refe/Huangguo-Short-Drama-App` | uni-app x (UTS/uvue) | 最完整的 Android 客户端，四档加密通道 + 账号/互动 |
| `refe/HuangguoAPP` | Android Java + WebView + Media3 | 站点配置驱动 + SSR HTML 解析 + 原生播放器 |

三者指向**同一数据源**（黄果短剧站点 `huangguoai.com` / CloudFront 镜像），差异在取数通道：

1. 源站 API（明文 GET 或 dx150 加密 POST）—— 主通道
2. Cloudflare Worker 代理 —— 兜底解析 / 反爬 / 图片解密
3. SSR HTML 解析 —— 最终兜底（HuangguoAPP 的 `site-default.json` 选择器驱动）

## 2. 四档加密通道 `dx150-edge-v1`

站点把接口分四档，档位决定加密入口（`window.__cloudfrontCompat.encryptedAPIRoutes`）：

| 档位 | 入口 | 登录态 | 典型接口 |
|---|---|---|---|
| `public` | `POST /api/public/request` | 否 | `/api/site/config`、`/api/home/latest`、`/api/search/hot`、`/api/site/categories/video`、`/api/ranks/:type` |
| `dynamic` | `POST /api/dynamic/request` | 否 | `/api/home`、`/api/videos/:id`、`/api/search?q=`、`/api/videos/:id/comments` |
| `playback` | `POST /api/playback/request` | 否 | `/api/videos/:id/episodes/:ep/playback` |
| `user` | `POST /api/user/request` | 是（Bearer） | `/api/account/*`、`/api/users/me/*`、点赞/收藏/评论 |

**明文 GET 仍可用**：带 `?` 的普通 GET（如 `/api/site/config`）直接返回 JSON，加密只作用于 POST 的 `/api/<scope>/request`。客户端策略：先明文，失效再走加密通道。

### 握手与密钥派生
```
POST /api/<scope>/request
{"v":1,"type":"hello","client_pub": base64url(0x04||X||Y)}   // 65 字节 P-256 未压缩点

响应: {kid, sid, server_pub, salt, site, server_time, expires_at}
校验: expires_at - server_time <= 600 且 > 0

shared      = ECDH(P-256, client_priv, server_pub)  // 32B，取 X
info        = "dx150-edge-v1\n{scope}\n{site}\n{kid}\n{sid}"
requestKey  = HKDF-SHA256(shared, salt, info+"\nreq", 32)
responseKey = HKDF-SHA256(shared, salt, info+"\nres", 32)
```

### 调用与解密
```
调用体: {"v":1,"type":"call","kid","sid","seq","ts","ciphertext"}
iv      = 0000 | uint32be(seq)          // 12B
AAD(req)= info + "\nreq\n" + seq + "\n" + ts
明文信封: {"request":{"method","path","body":<base64>,"content_type","visitor_id","channel_code"}}
user 通道额外: "authorization":"Bearer <token>"

响应: {"v":1,"type":"result","kid","sid","seq","ts","ciphertext"}
AAD(res)= info + "\nres\n" + seq + "\n" + ts
明文: {"status":200,"headers":{...},"body":<base64(真实响应体)>}
```
约束：`seq` 每通道从 1 递增、上限 16384；`ts` 用 `server_time` 校正时钟；响应需逐项核对 `sid/kid/seq/ts`；`session_expired` 时丢弃会话重试一次。

## 3. API 端点总表

### 3.1 源站业务接口（客户端主用）

| 功能 | 方法/通道 | 路径 | 来源项目 |
|---|---|---|---|
| 首页聚合 | dynamic | `/api/home` | App(uni-app x) |
| 最近更新 | public | `/api/home/latest?page=` | App + Web |
| 首页推荐 | public | `/api/home/recommends?page=1` | App |
| 站点配置 | public(明文 GET) | `/api/site/config` | App + Android |
| 分类枚举 | public | `/api/site/categories/video` | App + Web |
| 排序枚举 | public | `/api/site/sorts/video` | App |
| 分类列表 | public | `/api/videos/category/{route}?page&size` | App + Web |
| 排序列表 | public | `/api/videos/sort/{route}?page&size` | App |
| 全部视频 | public | `/api/videos?page&size` | App |
| 原创列表 | public | `/api/videos?is_original=1&sort=new&page&size` | App |
| 长视频 | public | `/api/videos/long?page&size` | App |
| 标签列表 | public | `/api/videos/tag/{tag}?page&size` | App |
| 用户作品 | public | `/api/videos/user/{uid}?page&size` | App |
| 榜单 | public | `/api/ranks/{type}` (hot/recommend/potential) | 三项目 |
| 专题列表 | public | `/api/topics` | App + Web |
| 专题详情 | public | `/api/topics/{slug}?page` | App + Web |
| 吃瓜图文 | public | `/api/posts?cate=all&page&size` | App + Web |
| 搜索 | dynamic | `/api/search?q=&page=` | 三项目 |
| 热搜词 | public | `/api/search/hot` | App |
| 搜索联想 | public | `/api/search/suggest?q=` | App |
| 详情 | dynamic | `/api/videos/{id}` | 三项目 |
| 播放地址 | playback | `/api/videos/{id}/episodes/{ep}/playback` | App + Web |
| 下一条 | dynamic | `/api/videos/{id}/next` | App |
| 相关推荐 | public | `/api/videos/{id}/related?page` | App |
| 评论列表 | dynamic | `/api/videos/{id}/comments?page&size` | App |
| 信息流 | public | `/api/feed/recommend?page`、`/api/feed/today?page` | App |
| 作者资料 | dynamic | `/api/users/{id}` | App |
| 作者统计 | public | `/api/users/{id}/stats` | App |
| 作者帖子 | public | `/api/posts/user/{id}` | App |

### 3.2 账号 / 互动接口（user 通道，Bearer）

| 功能 | 方法 | 路径 |
|---|---|---|
| 密码登录 | POST | `/api/account/loginByPassword` |
| 注册 | POST | `/api/account/registerByPassword` |
| 当前用户 | GET | `/api/account/me` |
| 登出 | POST | `/api/account/logout` |
| 改资料 | PATCH | `/api/account/profile` |
| 改密码 | POST | `/api/account/password` |
| 收藏 / 取消 | POST/DELETE | `/api/videos/{id}/collect?ep=` |
| 点赞 / 取消 | POST/DELETE | `/api/videos/{id}/like?ep=` |
| 关注 / 取关 | POST/DELETE | `/api/users/{uid}/follow` |
| 评分 | POST | `/api/videos/{id}/rating` |
| 发表评论 | POST | `/api/videos/{id}/comments` |
| 观看历史 | GET/POST | `/api/users/me/history` |
| 收藏列表 | GET | `/api/users/me/collects?page&size` |
| 点赞列表 | GET | `/api/users/me/likes?page&size` |
| 关注列表 | GET | `/api/users/me/follows?page&size` |
| 消息 | GET | `/api/users/me/messages?page&size` |
| 未读数 | GET | `/api/users/me/messages/unread-count` |

### 3.3 Worker 代理接口（`huangguo-web`，兜底）

`GET /api/`（状态/枚举）、`/api/categories`、`/api/all`（聚合）、
`/api/category/{tid}?page&size&sort`、`/api/ranks/{type}`、`/api/topics[?slug=]`、
`/api/chigua?cate&page&size`、`/api/search/{kw}?page&size`、`/api/detail/{id}`、
`/api/play?url=&ep=`（播放解析）、`/media?url=`（封面解密）、`/raw?url=`（HLS 分片）、`/hls.js`。

Worker 有三层反爬：浏览器指纹、时间窗 HMAC（`X-HG-Ts`/`X-HG-Sig`）、Cache API；业务请求需 `X-HG-Proof`（静默人机验证票据）。**客户端应自建 Worker，不共用演示端点。**

## 4. 数据模型（Dart 侧契约来源）

来自 `common/models/video.uts` + `extra.uts` + 文档第 11 章字段映射：

- 卡片/列表：`VideoCard{id,title,cover,score,hot,episodeCount,isFinished,tags,desc,badge,durationSec,cateId}`
- 首页：`HomeData{banners,featured,latest,cateRec,topicRec}`、`HomeBanner`、`CateRec`、`TopicLite`
- 分类/榜单：`CategoryItem{id,name,route}`、`RankItem{rank,videoId,title,cover,cateName,episodeCount,isFinished,score,tags,metricLabel,metricValue}`
- 详情：`VideoDetail{...authorId,authorName,episodes[]}`、`EpisodeItem{epNum,title,durationSec,locked}`
- 播放：`PlaybackInfo{url,expiresAt}`
- 分页：`PageResult<T>{items,page,pages,total}`
- 扩展：`TopicItem/TopicDetail`、`PostCard/PostDetail/PostContentBlock`、`AuthorProfile`、`HistoryItem`、`CommentItem`、`MessageItem`、`SuggestResult`、`SiteConfig`

字段转换要点（文档 11.8）：`"344"`→int、`"2026-08-10 21:58:16"`→毫秒时间戳、`is_finished`→bool、`null` 保持可空、`total_episodes=0` 视为未知。

## 5. 图片加密与播放

**封面**：CDN 存 AES-128-CBC 密文（原始二进制，非 base64 文本），
`key=f5d965df75336270`、`iv=97b60394abc2fbe1`（文本→字节），iPhone/Android 均需二进制解密后校验 JPEG/PNG/WebP 魔数。
请求头 `Referer: https://huangguoai.com/`；相对路径补封面 CDN base（运行时由 `/api/site/config` 动态覆盖）。

**播放**：`data.streams.main` 是 AES-128 加密 HLS（`#EXT-X-KEY:METHOD=AES-128`），
media_kit（libmpv）原生支持 HLS+AES-128；签名地址有时效，`expiresAt` 到期需重新解析。
关键实测：**CDN 按出口 IP 下发不同时长**（住宅/移动 IP 240s/42片，数据中心 IP 54s/7片），
故优先让播放器直连原始 m3u8，Worker `/raw` 仅作直连失败兜底。倍速档位 `0.75/1.0/1.25/1.5/2.0`。

## 6. 对客户端设计的结论

1. **数据层通道抽象**：`ApiClient` 统一封装"明文 GET → dx150 加密 → Worker 兜底 → HTML 兜底"四级回退。
2. **站点配置动态化**：域名/封面 CDN/选择器/加密参数全部来自 `/api/site/config`，不写死（借鉴 HuangguoAPP）。
3. **会话管理**：每通道独立握手、单飞握手、复用窗口、时钟校正、`session_expired` 重试（借鉴 uni-app x）。
4. **播放器直连优先**：media_kit 直连 m3u8，`/raw` 兜底；支持倍速/续播/全屏/竖滑刷剧。
5. **本地能力**：登录态加密存储、观看历史/收藏/点赞本地缓存并支持云端同步。
