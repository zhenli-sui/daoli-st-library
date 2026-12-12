# -*- coding: utf-8 -*-
"""R180 班3 · E2 包：现场总线段长/时序/帧结构 15 件（全闭式，无位迭代）"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_CcLinkFrameLenCalc", "DL_Comm", "CC-Link 帧字节长度",
      ["帧长 = 4 + 2n（标志 1 + 从站数据 2n + CRC 2 + 结束 1），n 为从站占用站数。",
       "帧长决定刷新时间与掉帧概率，超过 254 字节须拆分扫描。"],
      [("rNStations", "REAL", "占用从站数 n")],
      [("rLen_byte", "REAL", "帧总字节数"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rNStations < 1.0) OR (rNStations > 64.0) THEN
        RETURN;                            // 站数越界：组态表与实盘不符
    END_IF;
    rLen_byte := 4.0 + 2.0 * rNStations;   // 帧长
    bOk := TRUE;""",
      py="4.0+2.0*rNStations",
      vec=dict(rNStations=8.0),
      tags=["cclink", "frame", "length"], sid="VS-CCL-LEN-01",
      boundary=["站数越 [1,64] 返回 0 且 ok=FALSE",
                "只算标准帧；扩展帧与瞬时传送帧长不同，须按协议版本另算"],
      example="rL := FC_DL_CcLinkFrameLenCalc(8.0, rOut, bOk);"),

    Q("FC_DL_ProfinetFrameLenCalc", "DL_Comm", "PROFINET 实时帧长度",
      ["帧长 = 14 以太网头 + 4 VLAN + 40 RT 头 + 用户数据 + 4 FCS，字节。",
       "帧长逼近 MTU 会触发分片，实时性断崖式恶化。"],
      [("rPayload_byte", "REAL", "用户数据字节数"), ("rVlan", "BOOL", "是否带 VLAN 标签")],
      [("rLen_byte", "REAL", "帧总字节数"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rPayload_byte <= 0.0) OR (rPayload_byte > 1400.0) THEN
        RETURN;                            // 用户数据越界：IO 组态错
    END_IF;
    rLen_byte := 14.0 + 40.0 + 4.0 + rPayload_byte;   // 基础帧长
    IF rVlan THEN
        rLen_byte := rLen_byte + 4.0;      // VLAN 标签 4 字节
    END_IF;
    bOk := TRUE;""",
      py="14.0+40.0+4.0+rPayload_byte+(4.0 if rVlan else 0.0)",
      vec=dict(rPayload_byte=200.0, rVlan=True),
      tags=["profinet", "frame", "length"], sid="VS-PN-LEN-01",
      boundary=["用户数据越 (0,1400] 返回 0 且 ok=FALSE",
                "40 字节为 RT_CLASS_1 帧头；IRT 与 RT_CLASS_3 帧头长度不同，不可套用"],
      example="rL := FC_DL_ProfinetFrameLenCalc(200.0, TRUE, rOut, bOk);"),

    Q("FC_DL_LinFramePidCalc", "DL_Comm", "LIN 受保护标识符",
      ["PID = ID + P0·64 + P1·128；P0 = ID0⊕ID1⊕ID2⊕ID4，P1 = ¬(ID1⊕ID3⊕ID4⊕ID5)。",
       "PID 算错从站直接不应答，是 LIN 调试最常见的接线以外故障。"],
      [("rId", "REAL", "帧 ID 0~63")],
      [("rPid", "REAL", "受保护标识符 0~255"), ("bOk", "BOOL", "数据有效")],
      """    rPid := 0.0;                           // 默认出口
    bOk := FALSE;
    iId := 0;                              // 局部量初值
    iP0 := 0;
    iP1 := 0;
    IF (rId < 0.0) OR (rId > 63.0) THEN
        RETURN;                            // ID 越界：LDF 文件与实车不符
    END_IF;
    iId := REAL_TO_INT(rId);               // 转整型后做位提取
    iP0 := ((iId MOD 2) + ((iId / 2) MOD 2) + ((iId / 4) MOD 2) + ((iId / 16) MOD 2)) MOD 2;   // P0 偶校验
    iP1 := (((iId / 2) MOD 2) + ((iId / 8) MOD 2) + ((iId / 16) MOD 2) + ((iId / 32) MOD 2)) MOD 2;   // P1 偶校验
    rPid := INT_TO_REAL(iId) + 64.0 * INT_TO_REAL(1 - iP0) + 128.0 * INT_TO_REAL(1 - iP1);   // 拼 PID
    bOk := TRUE;""",
      locs=[("iId", "INT", "帧 ID 整型副本"), ("iP0", "INT", "奇偶位 P0"),
            ("iP1", "INT", "奇偶位 P1")],
      py="rId+64.0*(1-((int(rId)+int(rId/2)+int(rId/4)+int(rId/16))%2))+128.0*(1-((int(rId/2)+int(rId/8)+int(rId/16)+int(rId/32))%2))",
      vec=dict(rId=19.0),
      tags=["lin", "frame", "pid"], sid="VS-LIN-PID-01",
      boundary=["帧 ID 越 [0,63] 返回 0 且 ok=FALSE",
                "奇偶位取自 ID 的固定比特：P0 覆盖 bit0/1/2/4、P1 覆盖 bit1/3/4/5，顺序错则 PID 全错"],
      example="rP := FC_DL_LinFramePidCalc(19.0, rOut, bOk);"),

    Q("FC_DL_HdlcFrameStuffCalc", "DL_Comm", "HDLC 位填充数",
      ["连续 k 个 1 需插入 floor((k−1)/5) 个 0；本件按单段连续 1 计数。",
       "填充数决定帧实际位长，估错会让波特率裕量算虚。"],
      [("rOnes", "REAL", "单段连续 1 的个数")],
      [("rStuff", "REAL", "需插入的 0 个数"), ("bOk", "BOOL", "数据有效")],
      """    rStuff := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rOnes < 0.0) OR (rOnes > 1000.0) THEN
        RETURN;                            // 计数越界：位流分析错
    END_IF;
    IF rOnes < 6.0 THEN
        bOk := TRUE;                       // 不足 6 个 1：无需填充
        RETURN;
    END_IF;
    rStuff := TRUNC((rOnes - 1.0) / 5.0);   // 向下取整 (k-1)/5
    bOk := TRUE;""",
      py="math.floor((rOnes-1.0)/5.0)",
      vec=dict(rOnes=17.0),
      tags=["hdlc", "frame", "stuff"], sid="VS-HDLC-STUFF-01",
      boundary=["连续 1 计数越 [0,1000] 返回 0 且 ok=FALSE；不足 6 个 1 时填充数为 0",
                "只对单段计数；整帧须按段累加，跨段不合并（0 会打断连续计数）"],
      example="rS := FC_DL_HdlcFrameStuffCalc(17.0, rOut, bOk);"),

    Q("FC_DL_FieldbusFrameSlotCalc", "DL_Comm", "现场总线时隙占用",
      ["时隙 μs = 帧位长 / 波特率 × 1e6 + 站间间隔；位长含起始、停止与填充。",
       "时隙累加超周期即为组态超载，须降站点数或提波特率。"],
      [("rBits", "REAL", "帧总位数"), ("rBaud_kbps", "REAL", "波特率 kbit/s"),
       ("rGap_us", "REAL", "站间间隔 μs")],
      [("rSlot_us", "REAL", "单站时隙 μs"), ("bOk", "BOOL", "数据有效")],
      """    rSlot_us := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rBits <= 0.0) OR (rBits > 5000.0) THEN
        RETURN;                            // 位数越界：帧结构解析错
    END_IF;
    IF (rBaud_kbps <= 0.0) OR (rBaud_kbps > 12000.0) THEN
        RETURN;                            // 波特率越界
    END_IF;
    IF (rGap_us < 0.0) OR (rGap_us > 5000.0) THEN
        RETURN;                            // 间隔越界
    END_IF;
    rSlot_us := rBits / (rBaud_kbps * 1000.0) * 1000000.0 + rGap_us;   // 时隙
    bOk := TRUE;""",
      py="rBits/(rBaud_kbps*1000.0)*1000000.0+rGap_us",
      vec=dict(rBits=280.0, rBaud_kbps=500.0, rGap_us=100.0),
      tags=["fieldbus", "tdma", "slot"], sid="VS-FB-SLOT-01",
      boundary=["位数越 (0,5000]、波特率越 (0,12000] kbit/s、间隔越 [0,5000] μs 返回 0 且 ok=FALSE",
                "位长为线上实际位数（含填充与 CRC）；用净荷长度会低估时隙 15~25%"],
      example="rS := FC_DL_FieldbusFrameSlotCalc(280.0, 500.0, 100.0, rOut, bOk);"),

    Q("FC_DL_CanFrameLoadCalc", "DL_Comm", "CAN 总线负载率",
      ["负载率 = 每帧位数 × 帧率 / 波特率 × 100，% ；含 3 位帧间空间。",
       "超过 70% 时低优先级帧延迟骤增，是隐性丢帧的根因。"],
      [("rBits", "REAL", "单帧位数（含填充与帧间隔）"), ("rFps", "REAL", "帧率 帧/s"),
       ("rBaud_kbps", "REAL", "波特率 kbit/s")],
      [("rLoad_pct", "REAL", "总线负载 %"), ("bOk", "BOOL", "数据有效")],
      """    rLoad_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rBits <= 0.0) OR (rBits > 200.0) THEN
        RETURN;                            // 位数越界：非 CAN 帧
    END_IF;
    IF rFps < 0.0 THEN
        RETURN;                            // 帧率为负：统计错
    END_IF;
    IF (rBaud_kbps <= 0.0) OR (rBaud_kbps > 1000.0) THEN
        RETURN;                            // 波特率越界
    END_IF;
    rLoad_pct := 100.0 * rBits * rFps / (rBaud_kbps * 1000.0);   // 负载率
    IF rLoad_pct > 100.0 THEN
        rLoad_pct := 0.0;                  // 超 100%：帧率或位数统计错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rBits*rFps/(rBaud_kbps*1000.0)",
      vec=dict(rBits=130.0, rFps=500.0, rBaud_kbps=500.0),
      tags=["canbus", "bandwidth", "load"], sid="VS-CAN-LOAD-01",
      boundary=["位数越 (0,200]、帧率为负、波特率越 (0,1000] 返回 0 且 ok=FALSE",
                "经典 CAN 标准帧最长 111 位、扩展帧 131 位（含填充与间隔）；只算数据位会低估 30%"],
      example="rL := FC_DL_CanFrameLoadCalc(130.0, 500.0, 500.0, rOut, bOk);"),

    Q("FC_DL_EthercatFrameDelayCalc", "DL_Comm", "EtherCAT 环路传播延时",
      ["延时 = 2 × 线长 × 5 ns/m + 从站数 × 单站转发延时，ns；5 ns/m 为铜缆光速近似值。",
       "延时决定分布式时钟补偿量，估错会使多轴同步误差超 1 μs。"],
      [("rLen_m", "REAL", "单程线缆长度 m"), ("rN_slaves", "REAL", "从站数"),
       ("rFwd_ns", "REAL", "单站转发延时 ns")],
      [("rDelay_ns", "REAL", "环路总延时 ns"), ("bOk", "BOOL", "数据有效")],
      """    rDelay_ns := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rLen_m < 0.0) OR (rLen_m > 2000.0) THEN
        RETURN;                            // 线长越界：超出 100BASE-TX 段长
    END_IF;
    IF (rN_slaves < 1.0) OR (rN_slaves > 512.0) THEN
        RETURN;                            // 从站数越界：组态表错
    END_IF;
    IF (rFwd_ns <= 0.0) OR (rFwd_ns > 5000.0) THEN
        RETURN;                            // 转发延时越界
    END_IF;
    rDelay_ns := 2.0 * rLen_m * 5.0 + rN_slaves * rFwd_ns;   // 环路延时
    bOk := TRUE;""",
      py="2.0*rLen_m*5.0+rN_slaves*rFwd_ns",
      vec=dict(rLen_m=100.0, rN_slaves=16.0, rFwd_ns=300.0),
      tags=["ethercat", "propagation", "delay"], sid="VS-ECAT-DLY-01",
      boundary=["线长越 [0,2000] m、从站数越 [1,512]、转发延时越 (0,5000] ns 返回 0 且 ok=FALSE",
                "5 ns/m 按铜缆 0.2c 近似；光纤段须改 5 ns/m→5.0 及以上并按实际折射率修正"],
      example="rD := FC_DL_EthercatFrameDelayCalc(100.0, 16.0, 300.0, rOut, bOk);"),

    Q("FC_DL_InterbusFrameLenCalc", "DL_Comm", "INTERBUS 环路帧长",
      ["环路帧长 = 3 + 2n（帧头 2 + 回路数据 2n + 校验 1），字节。",
       "帧长直接决定 2 ms 级刷新能否达成，超限须分区。"],
      [("rN_slaves", "REAL", "从站数 n")],
      [("rLen_byte", "REAL", "环路帧字节数"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rN_slaves < 1.0) OR (rN_slaves > 256.0) THEN
        RETURN;                            // 从站数越界：组态表与实盘不符
    END_IF;
    rLen_byte := 3.0 + 2.0 * rN_slaves;    // 帧长
    bOk := TRUE;""",
      py="3.0+2.0*rN_slaves",
      vec=dict(rN_slaves=32.0),
      tags=["interbus", "frame", "length"], sid="VS-IBS-LEN-01",
      boundary=["从站数越 [1,256] 返回 0 且 ok=FALSE",
                "按每站 2 字节过程数据计；带参数通道或 PCP 通道时每站再增 2~8 字节"],
      example="rL := FC_DL_InterbusFrameLenCalc(32.0, rOut, bOk);"),

    Q("FC_DL_BacnetCovIncrementCalc", "DL_Comm", "BACnet COV 增量阈值",
      ["COV 增量 = 量程 × 死区百分比 / 100；低于此值不上报，用于抑制报文风暴。",
       "阈值取太小会把总线打满，取太大则楼控失去响应性。"],
      [("rSpan", "REAL", "工程量程"), ("rDeadband_pct", "REAL", "死区百分比 %")],
      [("rCovInc", "REAL", "COV 增量阈值（工程量）"), ("bOk", "BOOL", "数据有效")],
      """    rCovInc := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rSpan <= 0.0 THEN
        RETURN;                            // 量程非正：点位表缺失
    END_IF;
    IF (rDeadband_pct < 0.1) OR (rDeadband_pct > 10.0) THEN
        RETURN;                            // 死区越界：调试参数失当
    END_IF;
    rCovInc := rSpan * rDeadband_pct / 100.0;   // 增量阈值
    bOk := TRUE;""",
      py="rSpan*rDeadband_pct/100.0",
      vec=dict(rSpan=50.0, rDeadband_pct=2.0),
      tags=["bacnet", "frame", "cov"], sid="VS-BAC-COV-01",
      boundary=["量程非正、死区越 [0.1,10]% 返回 0 且 ok=FALSE",
                "死区按工程量百分比；温度点常用 0.5 K 绝对值，须先换算为百分比再代入"],
      example="rC := FC_DL_BacnetCovIncrementCalc(50.0, 2.0, rOut, bOk);"),

    Q("FC_DL_SercosFrameCycleCalc", "DL_Comm", "SERCOS 周期时隙",
      ["时隙 = 周期时间 / 从站数 − 单帧传输时间，μs；负值说明组态超载。",
       "时隙持平才能保证等时同步，是产线节拍精度下限。"],
      [("rCycle_us", "REAL", "通信周期 μs"), ("rN_slaves", "REAL", "从站数"),
       ("rFrame_us", "REAL", "单帧传输时间 μs")],
      [("rSlot_us", "REAL", "每站可用时隙 μs"), ("bOk", "BOOL", "数据有效")],
      """    rSlot_us := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rCycle_us <= 0.0) OR (rCycle_us > 100000.0) THEN
        RETURN;                            // 周期越界：主站配置错
    END_IF;
    IF (rN_slaves < 1.0) OR (rN_slaves > 254.0) THEN
        RETURN;                            // 从站数越界
    END_IF;
    IF (rFrame_us <= 0.0) THEN
        RETURN;                            // 帧时为非正：波特率未设
    END_IF;
    rSlot_us := rCycle_us / rN_slaves - rFrame_us;   // 时隙
    IF rSlot_us < 0.0 THEN
        rSlot_us := 0.0;                   // 组态超载
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rCycle_us/rN_slaves-rFrame_us",
      vec=dict(rCycle_us=1000.0, rN_slaves=8.0, rFrame_us=40.0),
      tags=["sercos", "frame", "cycle"], sid="VS-SERCOS-SLOT-01",
      boundary=["周期越 (0,100000] μs、从站数越 [1,254]、帧时非正返回 0 且 ok=FALSE",
                "时隙为 0 即超载，必须减站或延周期；靠加大周期硬扛会破坏等时性"],
      example="rS := FC_DL_SercosFrameCycleCalc(1000.0, 8.0, 40.0, rOut, bOk);"),

    Q("FC_DL_IpFrameFragmentCalc", "DL_Comm", "IP 分片净荷上限",
      ["分片净荷 = floor((MTU − 20)/8) × 8，字节；8 字节对齐是片偏移字段的单位要求。",
       "非对齐会导致分片偏移错位，接收端重组失败且无明确报错。"],
      [("rMtu", "REAL", "链路 MTU 字节")],
      [("rFragPayload", "REAL", "单片净荷字节数"), ("bOk", "BOOL", "数据有效")],
      """    rFragPayload := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rMtu < 68.0) OR (rMtu > 9000.0) THEN
        RETURN;                            // MTU 越界：低于 IPv4 最小 68 或超巨帧
    END_IF;
    rFragPayload := TRUNC((rMtu - 20.0) / 8.0) * 8.0;   // 8 字节对齐
    bOk := TRUE;""",
      py="math.floor((rMtu-20.0)/8.0)*8.0",
      vec=dict(rMtu=1500.0),
      tags=["ipv4", "frame", "fragment"], sid="VS-IP-FRAG-01",
      boundary=["MTU 越 [68,9000] 返回 0 且 ok=FALSE",
                "20 字节为 IPv4 头；带选项时头长可达 60，须改为 60 后重算"],
      example="rF := FC_DL_IpFrameFragmentCalc(1500.0, rOut, bOk);"),

    Q("FC_DL_MqttRemainLenBytesCalc", "DL_Comm", "MQTT 剩余长度编码字节数",
      ["剩余长度用 7 位变长编码：<128 1 字节、<16384 2 字节、<2097152 3 字节、否则 4 字节。",
       "报文字节数估错会让边缘网关的缓冲深度不足，出现截断丢包。"],
      [("rLen", "REAL", "剩余长度（字节）")],
      [("rBytes", "REAL", "编码占用字节数 1~4"), ("bOk", "BOOL", "数据有效")],
      """    rBytes := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rLen < 0.0) OR (rLen > 268435455.0) THEN
        RETURN;                            // 超 MQTT 规定最大剩余长度
    END_IF;
    IF rLen < 128.0 THEN
        rBytes := 1.0;                     // 单字节
    ELSIF rLen < 16384.0 THEN
        rBytes := 2.0;                     // 双字节
    ELSIF rLen < 2097152.0 THEN
        rBytes := 3.0;                     // 三字节
    ELSE
        rBytes := 4.0;                     // 四字节
    END_IF;
    bOk := TRUE;""",
      py="1.0 if rLen<128.0 else (2.0 if rLen<16384.0 else (3.0 if rLen<2097152.0 else 4.0))",
      vec=dict(rLen=300.0),
      tags=["mqtt", "varlen", "encode"], sid="VS-MQTT-RL-01",
      boundary=["剩余长度越 [0,268435455] 返回 0 且 ok=FALSE",
                "剩余长度不含固定头首字节与这 1~4 字节本身；整帧长须再加 1+rBytes"],
      example="rB := FC_DL_MqttRemainLenBytesCalc(300.0, rOut, bOk);"),

    Q("FC_DL_SerialFrameTimeCalc", "DL_Comm", "串口单字符传输时间",
      ["字符时间 μs = 位数 / 波特率 × 1e6；位数 = 1 起始 + 数据位 + 校验位 + 停止位。",
       "这是 Modbus RTU 3.5 字符定时与超时判定的计算基础。"],
      [("rBaud", "REAL", "波特率 bit/s"), ("rDataBits", "REAL", "数据位 5~8"),
       ("rParity", "REAL", "校验位 0 或 1"), ("rStopBits", "REAL", "停止位 1 或 2")],
      [("rChar_us", "REAL", "单字符时间 μs"), ("rGap35_us", "REAL", "3.5 字符间隔 μs"),
       ("bOk", "BOOL", "数据有效")],
      """    rChar_us := 0.0;                       // 默认出口
    rGap35_us := 0.0;
    bOk := FALSE;
    IF (rBaud < 1200.0) OR (rBaud > 921600.0) THEN
        RETURN;                            // 波特率越界：串口配置错
    END_IF;
    IF (rDataBits < 5.0) OR (rDataBits > 8.0) THEN
        RETURN;                            // 数据位越界
    END_IF;
    IF (rStopBits < 1.0) OR (rStopBits > 2.0) THEN
        RETURN;                            // 停止位越界
    END_IF;
    rChar_us := (1.0 + rDataBits + rParity + rStopBits) / rBaud * 1000000.0;   // 字符时间
    rGap35_us := 3.5 * rChar_us;           // 3.5 字符间隔
    bOk := TRUE;""",
      py="3.5*(1.0+rDataBits+rParity+rStopBits)/rBaud*1000000.0",
      vec=dict(rBaud=9600.0, rDataBits=8.0, rParity=1.0, rStopBits=1.0),
      tags=["serial", "baud", "chartime"], sid="VS-SER-CHR-01",
      boundary=["波特率越 [1200,921600]、数据位越 [5,8]、停止位越 [1,2] 返回 0 且 ok=FALSE",
                "高于 19200 bit/s 时按协议固定取 1750 μs，不可用 3.5 字符实算（会过短）"],
      example="rT := FC_DL_SerialFrameTimeCalc(9600.0, 8.0, 1.0, 1.0, rChar, rGap, bOk);"),

    Q("FC_DL_UdpPayloadLenCalc", "DL_Comm", "UDP 最大净荷长度",
      ["净荷上限 = MTU − 20（IP 头）− 8（UDP 头），字节；超限即分片。",
       "工业采集常用 1400 字节保守值，正是由 1500 MTU 推得。"],
      [("rMtu", "REAL", "链路 MTU 字节")],
      [("rMaxPayload", "REAL", "UDP 净荷上限字节"), ("bOk", "BOOL", "数据有效")],
      """    rMaxPayload := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rMtu < 68.0) OR (rMtu > 9000.0) THEN
        RETURN;                            // MTU 越界
    END_IF;
    rMaxPayload := rMtu - 20.0 - 8.0;      // 净荷上限
    IF rMaxPayload <= 0.0 THEN
        rMaxPayload := 0.0;                // MTU 过小：无法承载 UDP
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rMtu-20.0-8.0",
      vec=dict(rMtu=1500.0),
      tags=["udp", "mtu", "payload"], sid="VS-UDP-LEN-01",
      boundary=["MTU 越 [68,9000] 返回 0 且 ok=FALSE；净荷上限为负时归零",
                "含 IP 选项时 IP 头可到 60 字节；VLAN 标签另占 4 字节，须一并扣除"],
      example="rM := FC_DL_UdpPayloadLenCalc(1500.0, rOut, bOk);"),

    Q("FC_DL_TcpWindowScaleCalc", "DL_Comm", "TCP 窗口缩放有效窗口",
      ["有效接收窗口 = 65535 × 2^scale，字节；scale 在握手时协商，上限 14。",
       "跨广域采集吞吐上不去，八成是窗口缩放未生效而不是带宽不足。"],
      [("rWnd", "REAL", "通告窗口 0~65535"), ("rScale", "REAL", "窗口缩放因子 0~14")],
      [("rEffWnd", "REAL", "有效窗口字节"), ("bOk", "BOOL", "数据有效")],
      """    rEffWnd := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rWnd < 0.0) OR (rWnd > 65535.0) THEN
        RETURN;                            // 窗口越界：报文解析错
    END_IF;
    IF (rScale < 0.0) OR (rScale > 14.0) THEN
        RETURN;                            // 缩放因子越界：握手选项异常
    END_IF;
    rEffWnd := rWnd * EXPT(2.0, rScale);   // 有效窗口
    bOk := TRUE;""",
      py="rWnd*2.0**rScale",
      vec=dict(rWnd=65535.0, rScale=7.0),
      tags=["tcp", "frame", "window"], sid="VS-TCP-WSCALE-01",
      boundary=["窗口越 [0,65535]、缩放因子越 [0,14] 返回 0 且 ok=FALSE",
                "缩放是单方向协商；收发两端须各自生效，只改一端不产生效果"],
      example="rW := FC_DL_TcpWindowScaleCalc(65535.0, 7.0, rOut, bOk);"),
]
