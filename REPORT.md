# 合并报告

生成时间: 2026-12-30 01:22:52 UTC

原规则集: 157 个 → 合并后: 23 个（全部 23 个均由本库托管并跟随上游自动更新）

| 文件 | 策略 | 来源数 | 原规则 | 组内去重 | 参考库补充 | 剔除子服务 | 输出 |
|---|---|---|---|---|---|---|---|
| Reject (未合并) | REJECT-NO-DROP | 1 | 49 | 0 | +0 | -0 | **49** |
| DouYin | DIRECT | 1 | 34 | 0 | +77 | -0 | **111** |
| Block (未合并) | 全球拦截 | 1 | 137 | 0 | +0 | -0 | **137** |
| AI | 人工智能 | 5 | 272 | 62 | +795 | -0 | **646** |
| Proxy | 节点选择 | 14 | 1138 | 8 | +0 | -0 | **1128** |
| Porn | 节点选择 | 1 | 72 | 1 | +6477 | -0 | **6548** |
| GlobalMedia | 环球影视 | 30 | 2190 | 98 | +579 | -0 | **2621** |
| Music | 无损音乐 | 6 | 88 | 1 | +18 | -0 | **105** |
| Telegram | 电报信息 | 1 | 46 | 0 | +34 | -0 | **80** |
| YouTube | 油管视频 | 2 | 195 | 4 | +21 | -0 | **211** |
| Google | 谷歌服务 | 6 | 771 | 6 | +95 | -197 | **847** |
| TikTok | 国外抖音 | 1 | 40 | 0 | +36 | -0 | **76** |
| Finance | 金融交易 | 2 | 658 | 1 | +143 | -0 | **786** |
| Apple | 苹果服务 | 19 | 4669 | 2868 | +48 | -29 | **1820** |
| Microsoft | 微软服务 | 6 | 969 | 21 | +136 | -91 | **1045** |
| Speedtest (未合并) | 测速软件 | 1 | 9 | 0 | +0 | -0 | **9** |
| Game | 数字游戏 | 18 | 1208 | 401 | +742 | -0 | **1549** |
| Usenet (未合并) | Usenet | 1 | 11 | 0 | +0 | -0 | **11** |
| PrivateTracker (未合并) | PT下载 | 1 | 544 | 0 | +0 | -0 | **544** |
| Direct (未合并) | 全球直连 | 1 | 120 | 0 | +0 | -0 | **120** |
| China | 全球直连 | 34 | 3986 | 402 | +3455 | -0 | **7039** |
| ChinaMax_Domain | 全球直连 | 2 | 219032 | 105577 | +0 | -0 | **111433** |
| ASN.China | DIRECT | 3 | 15647 | 10124 | +0 | -0 | **5446** |

## 合并组成

- **AI** (人工智能): OpenAI, Claude, Copilot, Gemini, AI
- **Proxy** (节点选择): GitHub, Discord, Docker, Rarbg, LastFM, Proxy, Scholar, Instagram, Facebook, Twitter, Wikimedia, Whatsapp, Ubuntu, Reddit
- **GlobalMedia** (环球影视): MovieTV, Netflix, Disney, IMDB, Tmdb, Bahamut, AppleTV, BBC, DAZN, DiscoveryPlus, TVB, EncoreTVB, FOXNOW, FOXPlus, Fox, Max, Hulu, HuluJP, HuluUSA, JOOX, KKBOX, KKTV, LineTV, myTVSUPER, PandoraTV, PBS, ViuTV, AbemaTV, AmazonPrimeVideo, Amazon
- **Music** (无损音乐): Spotify, TIDAL, AppleMusic, Qobuz, Pandora, SoundCloud
- **YouTube** (油管视频): YouTubeMusic, YouTube
- **Google** (谷歌服务): Google, GoogleDrive, GoogleVoice, Chromecast, GoogleFCM, GoogleEarth
- **Finance** (金融交易): PayPal, Crypto
- **Apple** (苹果服务): Apple, Apple_All, AppStore, iCloud, SystemOTA, AppleID, TestFlight, AppleMail, AppleNews, AppleFirmware, AppleHardware, AppleDaily, AppleDev, AppleMedia, Apple_Domain, FitnessPlus, Siri, AppleProxy, Beats
- **Microsoft** (微软服务): Microsoft, MicrosoftEdge, OneDrive, Bing, Teams, Intel
- **Game** (数字游戏): Steam, SteamCN, Game, Blizzard, Rockstar, PlayStation, Epic, WildRift, Supercell, EA, Garena, Gog, HoYoverse, Assassin'sCreed-Origins, NGA, GameDownload, Sony, Xbox
- **China** (全球直连): TencentLoLMobile, GameDownloadCN, 12306, KugouKuwo, Alibaba_Domain, Baidu, BaiDuTieBa, iQIYI, LeTV, MOOMusic, NetEaseMusic, NetEase, TencentVideo, Tencent, Youku, WeTV, ABC, CCTV, DingTalk, Hupu, AliPay, DouBan, GaoDe, JingDong, MeiTuan, Sina, SMZDM, Weibo, BiliBili, WeChat, ChinaMedia, Pinduoduo, XiaoMi, ByteDance
- **ChinaMax_Domain** (全球直连): ChinaMax_Domain, ChinaMax_Domain
- **ASN.China** (DIRECT): ASN.China, ASN.China, ASN.China

## 从大厂合集中剔除的子服务规则

### Google (剔除 YouTube, YouTubeMusic, Gemini 共 197 条)

- `DOMAIN-SUFFIX,ai.dev`
- `DOMAIN-SUFFIX,ai.studio`
- `DOMAIN-SUFFIX,deepmind.com`
- `DOMAIN-SUFFIX,g.ai`
- `DOMAIN-SUFFIX,gemma.ai`
- `DOMAIN-SUFFIX,ggpht.cn`
- `DOMAIN-SUFFIX,ggpht.com`
- `DOMAIN-SUFFIX,google.ai`
- `DOMAIN-SUFFIX,googlevideo.com`
- `DOMAIN-SUFFIX,gvt1.com`
- `DOMAIN-SUFFIX,gvt2.com`
- `DOMAIN-SUFFIX,withyoutube.com`
- `DOMAIN-SUFFIX,youtu.be`
- `DOMAIN-SUFFIX,youtube`
- `DOMAIN-SUFFIX,youtube-3rd-party.com`
- `DOMAIN-SUFFIX,youtube-nocookie.com`
- `DOMAIN-SUFFIX,youtube.ae`
- `DOMAIN-SUFFIX,youtube.al`
- `DOMAIN-SUFFIX,youtube.am`
- `DOMAIN-SUFFIX,youtube.at`
- `DOMAIN-SUFFIX,youtube.az`
- `DOMAIN-SUFFIX,youtube.ba`
- `DOMAIN-SUFFIX,youtube.be`
- `DOMAIN-SUFFIX,youtube.bg`
- `DOMAIN-SUFFIX,youtube.bh`
- `DOMAIN-SUFFIX,youtube.bo`
- `DOMAIN-SUFFIX,youtube.by`
- `DOMAIN-SUFFIX,youtube.ca`
- `DOMAIN-SUFFIX,youtube.cat`
- `DOMAIN-SUFFIX,youtube.ch`
- `DOMAIN-SUFFIX,youtube.cl`
- `DOMAIN-SUFFIX,youtube.co`
- `DOMAIN-SUFFIX,youtube.co.ae`
- `DOMAIN-SUFFIX,youtube.co.at`
- `DOMAIN-SUFFIX,youtube.co.cr`
- `DOMAIN-SUFFIX,youtube.co.hu`
- `DOMAIN-SUFFIX,youtube.co.id`
- `DOMAIN-SUFFIX,youtube.co.il`
- `DOMAIN-SUFFIX,youtube.co.in`
- `DOMAIN-SUFFIX,youtube.co.it`
- `DOMAIN-SUFFIX,youtube.co.jp`
- `DOMAIN-SUFFIX,youtube.co.ke`
- `DOMAIN-SUFFIX,youtube.co.kr`
- `DOMAIN-SUFFIX,youtube.co.ma`
- `DOMAIN-SUFFIX,youtube.co.me`
- `DOMAIN-SUFFIX,youtube.co.ni`
- `DOMAIN-SUFFIX,youtube.co.nl`
- `DOMAIN-SUFFIX,youtube.co.nz`
- `DOMAIN-SUFFIX,youtube.co.rs`
- `DOMAIN-SUFFIX,youtube.co.th`
- `DOMAIN-SUFFIX,youtube.co.tz`
- `DOMAIN-SUFFIX,youtube.co.ug`
- `DOMAIN-SUFFIX,youtube.co.uk`
- `DOMAIN-SUFFIX,youtube.co.ve`
- `DOMAIN-SUFFIX,youtube.co.za`
- `DOMAIN-SUFFIX,youtube.co.zw`
- `DOMAIN-SUFFIX,youtube.com`
- `DOMAIN-SUFFIX,youtube.com.ar`
- `DOMAIN-SUFFIX,youtube.com.au`
- `DOMAIN-SUFFIX,youtube.com.az`
- `DOMAIN-SUFFIX,youtube.com.bd`
- `DOMAIN-SUFFIX,youtube.com.bh`
- `DOMAIN-SUFFIX,youtube.com.bo`
- `DOMAIN-SUFFIX,youtube.com.br`
- `DOMAIN-SUFFIX,youtube.com.by`
- `DOMAIN-SUFFIX,youtube.com.co`
- `DOMAIN-SUFFIX,youtube.com.cy`
- `DOMAIN-SUFFIX,youtube.com.do`
- `DOMAIN-SUFFIX,youtube.com.ec`
- `DOMAIN-SUFFIX,youtube.com.ee`
- `DOMAIN-SUFFIX,youtube.com.eg`
- `DOMAIN-SUFFIX,youtube.com.es`
- `DOMAIN-SUFFIX,youtube.com.gh`
- `DOMAIN-SUFFIX,youtube.com.gr`
- `DOMAIN-SUFFIX,youtube.com.gt`
- `DOMAIN-SUFFIX,youtube.com.hk`
- `DOMAIN-SUFFIX,youtube.com.hn`
- `DOMAIN-SUFFIX,youtube.com.hr`
- `DOMAIN-SUFFIX,youtube.com.jm`
- `DOMAIN-SUFFIX,youtube.com.jo`
- `DOMAIN-SUFFIX,youtube.com.kh`
- `DOMAIN-SUFFIX,youtube.com.kw`
- `DOMAIN-SUFFIX,youtube.com.lb`
- `DOMAIN-SUFFIX,youtube.com.lv`
- `DOMAIN-SUFFIX,youtube.com.ly`
- `DOMAIN-SUFFIX,youtube.com.mk`
- `DOMAIN-SUFFIX,youtube.com.mt`
- `DOMAIN-SUFFIX,youtube.com.mx`
- `DOMAIN-SUFFIX,youtube.com.my`
- `DOMAIN-SUFFIX,youtube.com.ng`
- `DOMAIN-SUFFIX,youtube.com.ni`
- `DOMAIN-SUFFIX,youtube.com.om`
- `DOMAIN-SUFFIX,youtube.com.pa`
- `DOMAIN-SUFFIX,youtube.com.pe`
- `DOMAIN-SUFFIX,youtube.com.ph`
- `DOMAIN-SUFFIX,youtube.com.pk`
- `DOMAIN-SUFFIX,youtube.com.pt`
- `DOMAIN-SUFFIX,youtube.com.py`
- `DOMAIN-SUFFIX,youtube.com.qa`
- `DOMAIN-SUFFIX,youtube.com.ro`
- `DOMAIN-SUFFIX,youtube.com.sa`
- `DOMAIN-SUFFIX,youtube.com.sg`
- `DOMAIN-SUFFIX,youtube.com.sv`
- `DOMAIN-SUFFIX,youtube.com.tn`
- `DOMAIN-SUFFIX,youtube.com.tr`
- `DOMAIN-SUFFIX,youtube.com.tw`
- `DOMAIN-SUFFIX,youtube.com.ua`
- `DOMAIN-SUFFIX,youtube.com.uy`
- `DOMAIN-SUFFIX,youtube.com.ve`
- `DOMAIN-SUFFIX,youtube.cr`
- `DOMAIN-SUFFIX,youtube.cz`
- `DOMAIN-SUFFIX,youtube.de`
- `DOMAIN-SUFFIX,youtube.dk`
- `DOMAIN-SUFFIX,youtube.ec`
- `DOMAIN-SUFFIX,youtube.ee`
- `DOMAIN-SUFFIX,youtube.es`
- `DOMAIN-SUFFIX,youtube.fi`
- `DOMAIN-SUFFIX,youtube.fr`
- `DOMAIN-SUFFIX,youtube.ge`
- `DOMAIN-SUFFIX,youtube.gr`
- `DOMAIN-SUFFIX,youtube.gt`
- `DOMAIN-SUFFIX,youtube.hk`
- `DOMAIN-SUFFIX,youtube.hn`
- `DOMAIN-SUFFIX,youtube.hr`
- `DOMAIN-SUFFIX,youtube.hu`
- `DOMAIN-SUFFIX,youtube.id`
- `DOMAIN-SUFFIX,youtube.ie`
- `DOMAIN-SUFFIX,youtube.in`
- `DOMAIN-SUFFIX,youtube.iq`
- `DOMAIN-SUFFIX,youtube.is`
- `DOMAIN-SUFFIX,youtube.it`
- `DOMAIN-SUFFIX,youtube.jo`
- `DOMAIN-SUFFIX,youtube.jp`
- `DOMAIN-SUFFIX,youtube.kr`
- `DOMAIN-SUFFIX,youtube.kz`
- `DOMAIN-SUFFIX,youtube.la`
- `DOMAIN-SUFFIX,youtube.li`
- `DOMAIN-SUFFIX,youtube.lk`
- `DOMAIN-SUFFIX,youtube.lt`
- `DOMAIN-SUFFIX,youtube.lu`
- `DOMAIN-SUFFIX,youtube.lv`
- `DOMAIN-SUFFIX,youtube.ly`
- `DOMAIN-SUFFIX,youtube.ma`
- `DOMAIN-SUFFIX,youtube.md`
- `DOMAIN-SUFFIX,youtube.me`
- `DOMAIN-SUFFIX,youtube.mk`
- `DOMAIN-SUFFIX,youtube.mn`
- `DOMAIN-SUFFIX,youtube.mx`
- `DOMAIN-SUFFIX,youtube.my`
- `DOMAIN-SUFFIX,youtube.ng`
- `DOMAIN-SUFFIX,youtube.ni`
- `DOMAIN-SUFFIX,youtube.nl`
- `DOMAIN-SUFFIX,youtube.no`
- `DOMAIN-SUFFIX,youtube.pa`
- `DOMAIN-SUFFIX,youtube.pe`
- `DOMAIN-SUFFIX,youtube.ph`
- `DOMAIN-SUFFIX,youtube.pk`
- `DOMAIN-SUFFIX,youtube.pl`
- `DOMAIN-SUFFIX,youtube.pr`
- `DOMAIN-SUFFIX,youtube.pt`
- `DOMAIN-SUFFIX,youtube.qa`
- `DOMAIN-SUFFIX,youtube.ro`
- `DOMAIN-SUFFIX,youtube.rs`
- `DOMAIN-SUFFIX,youtube.ru`
- `DOMAIN-SUFFIX,youtube.sa`
- `DOMAIN-SUFFIX,youtube.se`
- `DOMAIN-SUFFIX,youtube.sg`
- `DOMAIN-SUFFIX,youtube.si`
- `DOMAIN-SUFFIX,youtube.sk`
- `DOMAIN-SUFFIX,youtube.sn`
- `DOMAIN-SUFFIX,youtube.soy`
- `DOMAIN-SUFFIX,youtube.sv`
- `DOMAIN-SUFFIX,youtube.tn`
- `DOMAIN-SUFFIX,youtube.tv`
- `DOMAIN-SUFFIX,youtube.ua`
- `DOMAIN-SUFFIX,youtube.ug`
- `DOMAIN-SUFFIX,youtube.uy`
- `DOMAIN-SUFFIX,youtube.vn`
- `DOMAIN-SUFFIX,youtubebrandcast.com`
- `DOMAIN-SUFFIX,youtubeeducation.com`
- `DOMAIN-SUFFIX,youtubefanfest.com`
- `DOMAIN-SUFFIX,youtubegaming.com`
- `DOMAIN-SUFFIX,youtubego.co.id`
- `DOMAIN-SUFFIX,youtubego.co.in`
- `DOMAIN-SUFFIX,youtubego.com`
- `DOMAIN-SUFFIX,youtubego.com.br`
- `DOMAIN-SUFFIX,youtubego.id`
- `DOMAIN-SUFFIX,youtubego.in`
- `DOMAIN-SUFFIX,youtubekids.com`
- `DOMAIN-SUFFIX,youtubemobilesupport.com`
- `DOMAIN-SUFFIX,youtubemusic.com`
- `DOMAIN-SUFFIX,youtubetv.com`
- `DOMAIN-SUFFIX,yt.be`
- `DOMAIN-SUFFIX,ytimg.com`
- `IP-CIDR,172.110.32.0/21,no-resolve`
- `IP-CIDR,216.73.80.0/20,no-resolve`
- `IP-CIDR6,2620:120:e000::/40,no-resolve`

### Microsoft (剔除 Copilot, GitHub, Xbox 共 91 条)

- `DOMAIN-KEYWORD,xbox`
- `DOMAIN-KEYWORD,xbox360`
- `DOMAIN-KEYWORD,xboxlive`
- `DOMAIN-KEYWORD,xboxone`
- `DOMAIN-SUFFIX,atom.io`
- `DOMAIN-SUFFIX,beth.games`
- `DOMAIN-SUFFIX,bethesda.net`
- `DOMAIN-SUFFIX,bethesdagamestudios.com`
- `DOMAIN-SUFFIX,bethsoft.com`
- `DOMAIN-SUFFIX,callersbane.com`
- `DOMAIN-SUFFIX,copilot-stg.com`
- `DOMAIN-SUFFIX,copilot.cloud.microsoft`
- `DOMAIN-SUFFIX,copilot.com`
- `DOMAIN-SUFFIX,copilot.microsoft.com`
- `DOMAIN-SUFFIX,dependabot.com`
- `DOMAIN-SUFFIX,doom.com`
- `DOMAIN-SUFFIX,elderscrolls.com`
- `DOMAIN-SUFFIX,forza.net`
- `DOMAIN-SUFFIX,forzamotorsport.net`
- `DOMAIN-SUFFIX,forzaracingchampionship.com`
- `DOMAIN-SUFFIX,forzarc.com`
- `DOMAIN-SUFFIX,gamepass.com`
- `DOMAIN-SUFFIX,gh.io`
- `DOMAIN-SUFFIX,ghcr.io`
- `DOMAIN-SUFFIX,ghe.com`
- `DOMAIN-SUFFIX,git.io`
- `DOMAIN-SUFFIX,github.ai`
- `DOMAIN-SUFFIX,github.blog`
- `DOMAIN-SUFFIX,github.career`
- `DOMAIN-SUFFIX,github.com`
- `DOMAIN-SUFFIX,github.community`
- `DOMAIN-SUFFIX,github.dev`
- `DOMAIN-SUFFIX,github.io`
- `DOMAIN-SUFFIX,githubapp.com`
- `DOMAIN-SUFFIX,githubassets.com`
- `DOMAIN-SUFFIX,githubcopilot.com`
- `DOMAIN-SUFFIX,githubhackathon.com`
- `DOMAIN-SUFFIX,githubnext.com`
- `DOMAIN-SUFFIX,githubpreview.dev`
- `DOMAIN-SUFFIX,githubstatus.com`
- `DOMAIN-SUFFIX,githubsupport.com`
- `DOMAIN-SUFFIX,githubuniverse.com`
- `DOMAIN-SUFFIX,githubusercontent.com`
- `DOMAIN-SUFFIX,img-prod-cms-rt-microsoft-com.akamaized.net`
- `DOMAIN-SUFFIX,minecraft-services.net`
- `DOMAIN-SUFFIX,minecraft.net`
- `DOMAIN-SUFFIX,minecraftservices.com`
- `DOMAIN-SUFFIX,minecraftshop.com`
- `DOMAIN-SUFFIX,mojang.com`
- `DOMAIN-SUFFIX,msgamestudios.com`
- `DOMAIN-SUFFIX,myoctocat.com`
- `DOMAIN-SUFFIX,npm.community`
- `DOMAIN-SUFFIX,npmjs.com`
- `DOMAIN-SUFFIX,npmjs.org`
- `DOMAIN-SUFFIX,octocaptcha.com`
- `DOMAIN-SUFFIX,opensource.guide`
- `DOMAIN-SUFFIX,orithegame.com`
- `DOMAIN-SUFFIX,renovacionxboxlive.com`
- `DOMAIN-SUFFIX,repo.new`
- `DOMAIN-SUFFIX,tellmewhygame.com`
- `DOMAIN-SUFFIX,thegithubshop.com`
- `DOMAIN-SUFFIX,xbox`
- `DOMAIN-SUFFIX,xbox.co`
- `DOMAIN-SUFFIX,xbox.com`
- `DOMAIN-SUFFIX,xbox.eu`
- `DOMAIN-SUFFIX,xbox.org`
- `DOMAIN-SUFFIX,xbox360.co`
- `DOMAIN-SUFFIX,xbox360.com`
- `DOMAIN-SUFFIX,xbox360.eu`
- `DOMAIN-SUFFIX,xbox360.org`
- `DOMAIN-SUFFIX,xboxab.com`
- `DOMAIN-SUFFIX,xboxgamepass.com`
- `DOMAIN-SUFFIX,xboxgamestudios.com`
- `DOMAIN-SUFFIX,xboxlive.cn`
- `DOMAIN-SUFFIX,xboxlive.com`
- `DOMAIN-SUFFIX,xboxone.co`
- `DOMAIN-SUFFIX,xboxone.com`
- `DOMAIN-SUFFIX,xboxone.eu`
- `DOMAIN-SUFFIX,xboxplayanywhere.com`
- `DOMAIN-SUFFIX,xboxservices.com`
- `DOMAIN-SUFFIX,xboxstudios.com`
- `DOMAIN-SUFFIX,xbx.lv`
- `DOMAIN,github-api.arkoselabs.com`
- `DOMAIN,github-cloud.s3.amazonaws.com`
- `DOMAIN,github-production-release-asset-2e65be.s3.amazonaws.com`
- `DOMAIN,github-production-repository-file-5c1aeb.s3.amazonaws.com`
- `DOMAIN,github-production-repository-image-32fea6.s3.amazonaws.com`
- `DOMAIN,github-production-upload-manifest-file-7fdce7.s3.amazonaws.com`
- `DOMAIN,github-production-user-asset-6210df.s3.amazonaws.com`
- `DOMAIN,location.microsoft.com`
- `URL-REGEX,^https?://productionresultssa\d+\.blob\.core\.windows\.net(?::\d+)?(?:/|$)`

### Apple (剔除 AppleMusic, AppleTV 共 29 条)

- `DOMAIN-SUFFIX,aod.itunes.apple.com`
- `DOMAIN-SUFFIX,applemusic.berlin`
- `DOMAIN-SUFFIX,applemusic.co`
- `DOMAIN-SUFFIX,applemusic.com`
- `DOMAIN-SUFFIX,applemusic.com.au`
- `DOMAIN-SUFFIX,applemusic.hamburg`
- `DOMAIN-SUFFIX,applemusic.wang`
- `DOMAIN-SUFFIX,applemusicconnect.com`
- `DOMAIN-SUFFIX,applemusicfestival.com`
- `DOMAIN-SUFFIX,audio-ssl.itunes.apple.com`
- `DOMAIN-SUFFIX,audio.itunes.apple.com`
- `DOMAIN-SUFFIX,blobstore.apple.com`
- `DOMAIN-SUFFIX,hls-amt.itunes.apple.com`
- `DOMAIN-SUFFIX,hls.itunes.apple.com`
- `DOMAIN-SUFFIX,musickit.net`
- `DOMAIN-SUFFIX,mvod.itunes.apple.com`
- `DOMAIN-SUFFIX,play-edge.itunes.apple.com`
- `DOMAIN-SUFFIX,streamingaudio.itunes.apple.com`
- `DOMAIN-SUFFIX,tv.apple.com`
- `DOMAIN-SUFFIX,wwwapplemusic.com`
- `DOMAIN,np-edge.itunes.apple.com`
- `DOMAIN,play-edge.itunes.apple.com`
- `DOMAIN,tv.applemusic.com`
- `DOMAIN,uts-api.itunes.apple.com`
- `PROCESS-NAME,Music`
- `PROCESS-NAME,TV`
- `USER-AGENT,AppleTV*`
- `USER-AGENT,com.apple.tv*`
- `USER-AGENT,Music*`


## 自定义规则汇总与跨组冲突检查

### AI (人工智能)

- **已新增 (3)**：`DOMAIN-SUFFIX,vidu.com`、`DOMAIN-SUFFIX,vidu.studio`、`DOMAIN-SUFFIX,vidu.zone`
- **已删除 (13)**：`DOMAIN-SUFFIX,modelscope.com`、`DOMAIN-SUFFIX,peiyine.com`、`DOMAIN-SUFFIX,peiyinshenqi.com`、`DOMAIN-SUFFIX,qwen.com`、`DOMAIN-SUFFIX,siliconflow.com`、`DOMAIN-SUFFIX,stepfun.ai`、`DOMAIN,biz.peiyinapp.com`、`DOMAIN,token-plan.maas.qwencloudapi.com`、`DOMAIN,tokenhub.tencentmaas.com`、`DOMAIN,txcdn.peiyinapp.com`、`IP-ASN,14061,no-resolve`、`IP-ASN,20473,no-resolve`、`OR,((IP-ASN,14061,no-resolve),(IP-ASN,20473,no-resolve))`

### Proxy (节点选择)

- **已新增 (1)**：`DOMAIN-SUFFIX,nodeseek.org`

### Microsoft (微软服务)

- **已删除 (1)**：`DOMAIN-KEYWORD,Here`

跨组冲突检查：无冲突。

