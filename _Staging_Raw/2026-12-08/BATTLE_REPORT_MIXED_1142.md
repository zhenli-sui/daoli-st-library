# BATTLE REPORT · MIXED · R159

独立语义净增 +36（导入 +6 / 自研 +30）
T2+ 占比 100%（本班新增件；导入件记 T1 不计入 T2）
桶增量 B1+4 B2+0 B3+1 B4+10 B5+0 B6+1 B7+20 B8+0
死链 D=0 ｜ 重复 R=378 组（虚增 599）｜ 三方对账 OK

## 一、A 段导入线（本轮最大收获：修掉净增恒 0 的根因）
- 首跑 19 仓 cand=433，accepted=7，**registry 不增长**（复现 R158 现象）。
- 定位：`oss_batch.py` 的「登记前逐件独立复闸」只编单文件；而本轮 accepted 全是**闭包件**
  （self=0，全部来自 clo），单文件必报 E048/E052 → verified 清空 → 登记块整段跳过。
- 修复：复闸改为**带依赖闭包一起编**（`files_of()` 取 work 目录依赖件 + 库内已登记件）。
- 重跑：accepted=6，`registered` 字段首次非空，registry 5,431→5,437。
- 明细：Axc2 4（FTProfile/CLICK/MD5ToStrh1/Sha1ToStrh1）、Srci 1（CombineHalfSints）、
  Tco 1（CoordinatesAreEqual，TcOpen 同名件被去重正确跳过）。
- 卡点如实记：本池 19 仓以 TwinCAT OOP 为主（IMPLEMENTS/EXTENDS/PROPERTY 不可移植），
  通过率 1.4%，天花板由原料结构决定，不是闸门误杀。

## 二、B 段自研 30 件（双包）
- B7 船舶 10：甲板绞车收放索长（分层螺旋线）、船体应变峰值+超限秒、推进轴功率、
  螺旋桨滑失比、甲板吊升沉补偿（含微分超前）、船体板缝温度修正间隙、水尺计重排水量、
  燃油粘度-温度（Walther 双对数）、初稳性高 GM+FSC、舱盖开闭四条件联锁状态机。
- B7 半导体 10：扩散炉三区极差、Deal-Grove 氧化层厚、特气 MFC 配比（5% FS 下限）、
  舟载片位、拉晶提升速率（质量守恒）、熔硅液位（ρ=2.53）、氩气吹扫（含漏率）、
  坩埚余量（绝对 kg 阈值）、硅片 bow 与曲率半径、CMP Preston 去除率。
- B4 帧层 10：EtherCAT ×4（ESM 逐级迁移、DC 四时戳 offset/delay、SM 余量、
  CoE 分段重组）、PROFINET ×2（DCP 帧长、IOPS 状态）、CoAP ×2（选项 Delta 13/14 扩展、
  Observe 24 位序列号回绕）、LoRaWAN ×1（JoinAccept 17/33 字节结构）、EnDat ×1（帧位宽与传输时间）。

## 三、质量闸（逐件，无整批结论）
- 编译闸 30/30 PASS（rc==0、无 `error[`、均 >400 B；stdout 与 stderr 分读并剥 ANSI）。
- 换序复测 8/8 一致（`--check <源> <stub>` 对调）。
- 示例联编 8/8：FC 的 VAR_OUTPUT 用 `=>` 连接、FB 用实例调用，编译通过。
- 负向对照 3/3 出码：E048（未定义符号）、E006+E007（VAR 段缺分号）、E052（未知类型）。
- 撞名三查：开工前 `bucket_of` 预演 30/30 落目标桶；registry 全名 + norm_key 双查 0 命中；
  另做子串爆搜（winch/hull/shaft/propel/heave/semiconductor/ethercat/coap 等 25 词）。
- 测试状态一律写「待执行」；T3 仍为 2（未做实物/在环，不伪造）。

## 四、口径与账
- registry 5,431→5,467；可读文件 5,467；死链 0；独立语义 4,832→4,868（+36）。
- T2 2,819→2,849（+30）；T1 1,430→1,435（+6，导入件）。
- 距 10,000 差 5,132；今日累计（自研 203 + 导入 149）。

## 五、欠账 / 下轮
1. 30 件 T3 运行测试待 MAINTAIN 班补；导入 6 件 T1 需 30 天内补 T2。
2. `_oss_cache` 86 仓已收割见底且以 TwinCAT OOP 为主，导入线要继续放量必须换仓源
   （按「最小 ST 文件数 + 许可证白名单」重新筛，勿再用 `--next` 随机取）。
3. 磁盘 2.5 GB，写入即扣、删除不回收，非产能手段。
