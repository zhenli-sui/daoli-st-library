# -*- coding: utf-8 -*-
"""R139 飞书战报（代码群，--as bot）"""
import subprocess

CLI = r"C:\Users\Administrator\.workbuddy\binaries\node\cli-connector-packages\lark-cli.cmd"
CHAT = "oc_b6dc42f025f2c6850b550e12f21c5526"

text = """【道莅 ST 库 · R139 AUTHOR 班战报】2026-12-04 09:28~10:1x

独立语义净增 +30（3,971 → 4,001，40.0%）
T2+ 占比 100%（30/30 全 T2，新增欠账 0）
桶增量 B4+10 B7+30（含口径修正位移 B6−10，总数不变）
死链 0 ｜ 重复组 378 未变 ｜ 对账 OK（registry 4,600 ≡ 可读 4,600 ≡ counts 4,600）

三包（全 clean-room · MIT）：
· B4 IEC 61850 报文层 10（DL_MathData，此前全库 0 件）— BER-TLV 头编解码（拒收不定长/前导 0/长式非最短）/ MMS Initiate（localDetail 补前导 0、85 位服务位串）/ Read 五层套标签 / Write 三类 Data 最短编码 / ObjectName 三 choice / GOOSE 头（Length 从 APPID 起算）/ SV ASDU（smpCnt 按每秒样本数回绕）/ GOOSE 2 倍退避封顶 T0 / UtcTime 2^-24 秒分数
· B7 制药·口服固体制剂 10（DL_Process）— 制粒粘合剂配比 / 流化床干燥终点（温度差+保持双条件）/ Ergun 最小流化速度 / 总混均匀度（n−1 标准差）/ 包衣增重（分母片芯）/ 喷雾热平衡 / 压片剔废延时（整圈进位+扣阀响应）/ 除尘吸风（实测风量比对）/ 清洁验证 MACO 三判据 / 干法制粒带密度与滚压比
· B7 铸造·熔炼与造型 10（DL_Process）— 收得率反算配料 / CE 与共晶度 Sc / 液相线与过热度 / 球化剂（先脱硫再加残余镁）/ 孕育随流给料 / 型砂灼失补充 / 旧砂回用率 / 抛丸循环（泊松未击中）/ 冒口模数反解（含端面项）/ 落砂前冷却时间（Bi 判据）

质量：闸门 30/30 ｜ 独立复核 30/30（另起进程直调 plc.exe）｜ 负向 3/3（E007/E048/E004）｜ 示例联合编译 30/30 ｜ norm_key 撞键 0 ｜ 新件 30/30 T2

撞库与让位：09:24 磁盘出现另一会话写入的 10 件 DNP3（未登记、口径不同），本班主动撤掉自写 4 件 DNP3 让位，不登记不计入；另撤 1 件砂铁比（与既有 SandToMetalRatio 同义）、1 件紧实率改冒口件补位。

自审修 5 处：MMS Initiate 内容长度与 nGap 三处连带错 / invokeID>127 未升 2 字节（会被读成负数）/ 除尘 bAdequate 自证判据 / 滚压比无来源系数 0.01 / 流化床保持判据用常量 TRUE。

口径：unit_audit 归桶词补 61850/mms/goose（B4，零位移）与 casting/铸造/foundry（B7，10 件 B6→B7 位移，均为铸造型砂件，总数不变）。

班型：当日 IMPORT=0、队列 89 仓未收割，字面命中 IMPORT，但连续第 9 班导入净增 0，按 IMPORT 班第 6 条转 AUTHOR。

进度：中期 5,000 还差 999（约 34 班）；10,000 还差 5,999（约 200 班）。"""

r = subprocess.run([CLI, "--as", "bot", "im", "+messages-send", "--chat-id", CHAT,
                    "--text", text],
                   capture_output=True, text=True, encoding="utf-8", errors="ignore", timeout=180)
print("rc", r.returncode)
print((r.stdout or "")[:800])
print((r.stderr or "")[:400])
