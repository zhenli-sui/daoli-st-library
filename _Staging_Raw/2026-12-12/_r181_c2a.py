# -*- coding: utf-8 -*-
"""R181 班1 · C2a 包：B4 零覆盖协议族 18 件（DeviceNet/ControlNet/EtherNet-IP/ICCP/AFDX/1553B/
RS232/I2C/TACACS+/LDAP/SASL/WebSocket/protobuf/CBOR/BSON/MessagePack）
选题依据：registry 协议词探针 —— devicenet 0 / controlnet 0 / ethernetip 0 / iccp 0 / afdx 0 /
mil1553 0 / rs232 0 / i2c 0 / tacacs 0 / ldap 0 / sasl 0 / websocket 0 / protobuf 0 / cbor 0 / bson 0 / msgpack 0。
"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_DeviceNetExplicitFrameLenCalc", "DL_Comm", "DeviceNet 显式报文帧长度",
      ["显式报文净荷 = 服务码 1 + 类 ID 2 + 实例 ID 2 + 属性 ID 1 + 数据 n；",
       "CAN 帧总长 = 29 位标识头 22 字节 + 净荷，用于核算单次显式连接的往返时延。"],
      [("rPayload_byte", "REAL", "属性数据字节数"), ("rPaths_byte", "REAL", "附加连接路径字节数")],
      [("rLen_byte", "REAL", "显式报文总字节"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 500.0) THEN
        RETURN;                            // 净荷越界：单帧超 CAN 承载
    END_IF;
    IF (rPaths_byte < 0.0) OR (rPaths_byte > 10.0) THEN
        RETURN;                            // 路径越界
    END_IF;
    rLen_byte := 22.0 + 6.0 + rPaths_byte + rPayload_byte;   // CAN 头 + 显式头 + 路径 + 数据
    IF rLen_byte > 8.0 * 8.0 THEN
        bOk := FALSE;                      // 超 8 字节须分段，调用方须走分段组装
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="22.0+6.0+rPaths_byte+rPayload_byte",
      vec=dict(rPayload_byte=4.0, rPaths_byte=1.0),
      tags=["devicenet", "frame", "explicit"], sid="VS-DNET-EXP-01",
      boundary=["净荷越 [0,500]、路径越 [0,10] 返回 0 且 ok=FALSE；总长超 64 字节置 ok=FALSE",
                "DeviceNet 单帧仅 8 字节数据，超长须显式分段；本件给的是逻辑报文长度，非物理帧长"],
      example="rL := FC_DL_DeviceNetExplicitFrameLenCalc(4.0, 1.0, rOut, bOk);"),

    Q("FC_DL_DeviceNetPollFrameBudgetCalc", "DL_Comm", "DeviceNet 轮询帧带宽占用",
      ["轮询带宽 = 站数 × 单站帧时间；占用率 = 轮询带宽 / 网络周期 × 100%。",
       "占用率超 70% 时显式报文被挤占，组态下载与诊断会超时。"],
      [("rStations", "REAL", "轮询站数"), ("rFrame_us", "REAL", "单站帧时间 μs"),
       ("rCycle_ms", "REAL", "网络周期 ms")],
      [("rUtil_pct", "REAL", "带宽占用率 %"), ("bOk", "BOOL", "数据有效")],
      """    rUtil_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rStations < 1.0) OR (rStations > 63.0) THEN
        RETURN;                            // 站数越界：DeviceNet 最多 63 站
    END_IF;
    IF (rFrame_us <= 0.0) OR (rFrame_us > 5000.0) THEN
        RETURN;                            // 帧时间越界
    END_IF;
    IF (rCycle_ms <= 0.0) OR (rCycle_ms > 1000.0) THEN
        RETURN;                            // 周期越界
    END_IF;
    rUtil_pct := rStations * rFrame_us / (rCycle_ms * 1000.0) * 100.0;   // μs 归一
    bOk := TRUE;""",
      py="rStations*rFrame_us/(rCycle_ms*1000.0)*100.0",
      vec=dict(rStations=20.0, rFrame_us=350.0, rCycle_ms=20.0),
      tags=["devicenet", "frame", "polling", "带宽"], sid="VS-DNET-POLL-01",
      boundary=["站数越 [1,63]、帧时间越 (0,5000] μs、周期越 (0,1000] ms 返回 0 且 ok=FALSE",
                "不含位填充与仲裁开销；500 kbps 网络实际占用比计算值高 8~12%"],
      example="rU := FC_DL_DeviceNetPollFrameBudgetCalc(20.0, 350.0, 20.0, rOut, bOk);"),

    Q("FC_DL_ControlNetSlotFrameBudgetCalc", "DL_Comm", "ControlNet 时隙帧预算",
      ["单站时隙 = 帧位数 / 速率 + 网络更新开销；总时隙 = 站数 × 单站时隙。",
       "ControlNet 采用确定性令牌，时隙之和必须小于 NUT（网络更新时间）才可调度。"],
      [("rStations", "REAL", "节点数"), ("rBits", "REAL", "单站帧位数"),
       ("rRate_Mbps", "REAL", "速率 Mbit/s"), ("rNut_ms", "REAL", "网络更新时间 ms")],
      [("rSlotSum_ms", "REAL", "时隙总和 ms"), ("bOk", "BOOL", "可调度")],
      """    rSlotSum_ms := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rStations < 1.0) OR (rStations > 99.0) THEN
        RETURN;                            // 节点数越界：ControlNet 最大 99
    END_IF;
    IF (rBits <= 0.0) OR (rBits > 5000.0) THEN
        RETURN;                            // 位数越界
    END_IF;
    IF (rRate_Mbps <= 0.0) OR (rRate_Mbps > 5.0) THEN
        RETURN;                            // 速率越界
    END_IF;
    IF (rNut_ms <= 0.0) OR (rNut_ms > 100.0) THEN
        RETURN;                            // NUT 越界
    END_IF;
    rSlotSum_ms := rStations * rBits / (rRate_Mbps * 1000.0);   // Mbit/s→bit/ms
    bOk := (rSlotSum_ms < rNut_ms);        // 时隙总和须小于 NUT
""",
      py="rStations*rBits/(rRate_Mbps*1000.0)",
      vec=dict(rStations=12.0, rBits=800.0, rRate_Mbps=5.0, rNut_ms=10.0),
      tags=["controlnet", "frame", "bandwidth", "nut"], sid="VS-CNET-SLOT-01",
      boundary=["节点数越 [1,99]、位数越 (0,5000]、速率越 (0,5] Mbit/s、NUT 越 (0,100] ms 返回 0 且 ok=FALSE",
                "时隙总和不含令牌传递与调度开销（约 5%）；临界工况须留 15% 余量"],
      example="rS := FC_DL_ControlNetSlotFrameBudgetCalc(12.0, 800.0, 5.0, 10.0, rOut, bOk);"),

    Q("FC_DL_EnipEncapsulationHeaderCalc", "DL_Comm", "EtherNet/IP 封装头长度",
      ["封装头固定 24 字节（命令 2 + 长度 2 + 会话 4 + 状态 4 + 发送方上下文 8 + 选项 4）。",
       "封装头之后才是 CIP 报文，抓包解析时偏移错 24 字节会整包误读。"],
      [("rCip_byte", "REAL", "CIP 报文字节数"), ("rHasAddrItem", "BOOL", "是否带地址项")],
      [("rFrame_byte", "REAL", "封装帧总字节"), ("bOk", "BOOL", "数据有效")],
      """    rFrame_byte := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rCip_byte <= 0.0) OR (rCip_byte > 1400.0) THEN
        RETURN;                            // CIP 长度越界
    END_IF;
    rFrame_byte := 24.0 + rCip_byte;       // 固定封装头
    IF rHasAddrItem THEN
        rFrame_byte := rFrame_byte + 8.0;  // 地址项 8 字节
    END_IF;
    bOk := TRUE;""",
      py="24.0+rCip_byte+(8.0 if rHasAddrItem else 0.0)",
      vec=dict(rCip_byte=120.0, rHasAddrItem=True),
      tags=["ethernetip", "frame", "encapsulation", "cip"], sid="VS-ENIP-HDR-01",
      boundary=["CIP 长度越 (0,1400] 返回 0 且 ok=FALSE",
                "封装头固定 24 字节，与 CIP 报文长度字段无关；长度字段只描述其后的数据"],
      example="rF := FC_DL_EnipEncapsulationHeaderCalc(120.0, TRUE, rOut, bOk);"),

    Q("FC_DL_EnipCipConnectionSizeCalc", "DL_Comm", "EtherNet/IP 连接尺寸计算",
      ["连接尺寸 = 2（序列号）+ 数据长度 + 2（运行时头）；",
       "连接尺寸是 Forward Open 的协商参数，两侧不一致会直接连接失败。"],
      [("rData_byte", "REAL", "过程数据字节数"), ("rRunHeader", "BOOL", "是否带运行时头")],
      [("rConnSize_byte", "REAL", "连接尺寸字节"), ("bOk", "BOOL", "数据有效")],
      """    rConnSize_byte := 0.0;                 // 默认安全出口
    bOk := FALSE;
    IF (rData_byte < 0.0) OR (rData_byte > 1444.0) THEN
        RETURN;                            // 数据越界：超出标准帧承载
    END_IF;
    IF rData_byte > 500.0 THEN
        bOk := FALSE;                      // 大批量须走大连接
        RETURN;
    END_IF;
    rConnSize_byte := 2.0 + rData_byte;    // 序列号 2 字节
    IF rRunHeader THEN
        rConnSize_byte := rConnSize_byte + 2.0;   // 运行时头
    END_IF;
    bOk := TRUE;""",
      py="2.0+rData_byte+(2.0 if rRunHeader else 0.0)",
      vec=dict(rData_byte=32.0, rRunHeader=True),
      tags=["ethernetip", "cip", "connection", "frame"], sid="VS-ENIP-CONN-01",
      boundary=["数据越 [0,1444]、超 500 字节返回 0 且 ok=FALSE（须改用大连接）",
                "标准连接口径；大连接（Large Forward Open）头结构不同，不可套用"],
      example="rC := FC_DL_EnipCipConnectionSizeCalc(32.0, TRUE, rOut, bOk);"),

    Q("FC_DL_IccpTase2BlockFrameLenCalc", "DL_Comm", "ICCP TASE.2 数据块长度",
      ["块长 = 8（块头）+ 值数 × 4（每个值固定 4 字节 IEEE 754 或整型）。",
       "ICCP 块过大导致 MMS 分段，控制中心侧刷新会丢块，是跨控制区互联的常见故障。"],
      [("rValues", "REAL", "数据点个数")],
      [("rLen_byte", "REAL", "块总字节"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rValues < 1.0) OR (rValues > 10000.0) THEN
        RETURN;                            // 点数越界：超出单块合理范围
    END_IF;
    rLen_byte := 8.0 + rValues * 4.0;      // 块头 + 定长值
    IF rLen_byte > 65000.0 THEN
        bOk := FALSE;                      // 超 MMS 单块上限
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="8.0+rValues*4.0",
      vec=dict(rValues=250.0),
      tags=["iccp", "tase2", "frame", "mms"], sid="VS-ICCP-BLK-01",
      boundary=["点数越 [1,10000] 返回 0 且 ok=FALSE；块长超 65000 字节置 ok=FALSE",
                "假定值域为 4 字节标量；含时标（+8 字节）或品质位时须另加"],
      example="rL := FC_DL_IccpTase2BlockFrameLenCalc(250.0, rOut, bOk);"),

    Q("FC_DL_AfdxVirtualLinkFrameJitterCalc", "DL_Comm", "AFDX 虚拟链路抖动",
      ["抖动 = 最大帧长 8L / 链路速率 − BAG 周期；负值表示链路有余量。",
       "AFDX 以虚拟链路做带宽隔离，抖动超限即触发完整性检查丢弃，航电网络必须逐链路核验。"],
      [("rLmax_byte", "REAL", "最大帧字节"), ("rRate_Mbps", "REAL", "链路速率 Mbit/s"),
       ("rBag_ms", "REAL", "BAG 带宽分配间隔 ms")],
      [("rJitter_ms", "REAL", "抖动 ms"), ("bOk", "BOOL", "可接受")],
      """    rJitter_ms := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rLmax_byte <= 0.0) OR (rLmax_byte > 1518.0) THEN
        RETURN;                            // 帧长越界
    END_IF;
    IF (rRate_Mbps <= 0.0) OR (rRate_Mbps > 1000.0) THEN
        RETURN;                            // 速率越界
    END_IF;
    IF (rBag_ms <= 0.0) OR (rBag_ms > 128.0) THEN
        RETURN;                            // BAG 越界：AFDX 标准值 1~128 ms
    END_IF;
    rJitter_ms := rLmax_byte * 8.0 / (rRate_Mbps * 1000.0) - rBag_ms;   // Mbit/s→bit/ms
    bOk := (rJitter_ms <= 0.0);            // 帧传输时间须小于 BAG
""",
      py="rLmax_byte*8.0/(rRate_Mbps*1000.0)-rBag_ms",
      vec=dict(rLmax_byte=800.0, rRate_Mbps=100.0, rBag_ms=2.0),
      tags=["afdx", "jitter", "frame", "arinc664"], sid="VS-AFDX-JIT-01",
      boundary=["帧长越 (0,1518]、速率越 (0,1000] Mbit/s、BAG 越 (0,128] ms 返回 0 且 ok=FALSE",
                "抖动为负值表示满足 BAG 约束；未计交换机内部排队时延（典型 100~250 μs）"],
      example="rJ := FC_DL_AfdxVirtualLinkFrameJitterCalc(800.0, 100.0, 2.0, rOut, bOk);"),

    Q("FC_DL_Mil1553BlockFrameTimeCalc", "DL_Comm", "MIL-STD-1553 块传输时间",
      ["消息时间 μs = (命令字 20 + 数据字 × 20 + 状态字 20) / 1（1 Mbit/s 下 1 bit = 1 μs）+ 间隔。",
       "块传输时间决定总线负载率，1553B 要求总负载 < 70% 才留出紧急消息窗口。"],
      [("rWords", "REAL", "每消息数据字数"), ("rMsgs", "REAL", "消息条数"),
       ("rGap_us", "REAL", "消息间隔 μs")],
      [("rBlock_us", "REAL", "块传输时间 μs"), ("bOk", "BOOL", "数据有效")],
      """    rBlock_us := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rWords < 1.0) OR (rWords > 32.0) THEN
        RETURN;                            // 字数越界：1553B 单消息最多 32 字
    END_IF;
    IF (rMsgs < 1.0) OR (rMsgs > 1000.0) THEN
        RETURN;                            // 消息数越界
    END_IF;
    IF (rGap_us < 0.0) OR (rGap_us > 100.0) THEN
        RETURN;                            // 间隔越界
    END_IF;
    rBlock_us := rMsgs * (60.0 + rWords * 20.0 + rGap_us);   // 命令+数据+状态+间隔
    bOk := TRUE;""",
      py="rMsgs*(60.0+rWords*20.0+rGap_us)",
      vec=dict(rWords=32.0, rMsgs=10.0, rGap_us=4.0),
      tags=["mil1553", "block", "frame", "航电"], sid="VS-1553-BLK-01",
      boundary=["字数越 [1,32]、消息数越 [1,1000]、间隔越 [0,100] μs 返回 0 且 ok=FALSE",
                "按 1 Mbit/s 计，1 bit = 1 μs；含曼彻斯特编码每字 20 bit（16 数据 + 4 同步）"],
      example="rT := FC_DL_Mil1553BlockFrameTimeCalc(32.0, 10.0, 4.0, rOut, bOk);"),

    Q("FC_DL_Rs232SerialCharTimeCalc", "DL_Comm", "RS232 单字符传输时间",
      ["字符时间 ms = 位数 / 波特率 × 1000；位数 = 1 起始 + 数据位 + 校验位 + 停止位。",
       "字符时间决定串口轮询最小周期，10 位 9600 bps 即 1.04 ms/字符。"],
      [("rBaud", "REAL", "波特率 bps"), ("rDataBits", "REAL", "数据位数 5~8"),
       ("rParity", "REAL", "校验位数 0 或 1"), ("rStopBits", "REAL", "停止位数 1 或 2")],
      [("rChar_ms", "REAL", "单字符时间 ms"), ("bOk", "BOOL", "数据有效")],
      """    rChar_ms := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rBaud <= 0.0) OR (rBaud > 1000000.0) THEN
        RETURN;                            // 波特率越界
    END_IF;
    IF (rDataBits < 5.0) OR (rDataBits > 8.0) THEN
        RETURN;                            // 数据位越界
    END_IF;
    IF (rParity < 0.0) OR (rParity > 1.0) THEN
        RETURN;                            // 校验位非法
    END_IF;
    IF (rStopBits < 1.0) OR (rStopBits > 2.0) THEN
        RETURN;                            // 停止位非法
    END_IF;
    rChar_ms := (1.0 + rDataBits + rParity + rStopBits) / rBaud * 1000.0;   // 含起始位
    bOk := TRUE;""",
      py="(1.0+rDataBits+rParity+rStopBits)/rBaud*1000.0",
      vec=dict(rBaud=9600.0, rDataBits=8.0, rParity=1.0, rStopBits=1.0),
      tags=["rs232", "serial", "char", "时序"], sid="VS-232-CHAR-01",
      boundary=["波特率越 (0,1e6]、数据位越 [5,8]、校验位越 [0,1]、停止位越 [1,2] 返回 0 且 ok=FALSE",
                "不含字符间空闲；实际轮询须再留 1~2 字符时间作从站处理窗口"],
      example="rT := FC_DL_Rs232SerialCharTimeCalc(9600.0, 8.0, 1.0, 1.0, rOut, bOk);"),

    Q("FC_DL_I2cSerialClockStretchChk", "DL_Comm", "I2C 从机时钟拉伸判据",
      ["有效速率 = 1 / (标称周期 + 最大拉伸时间)；占用率 = 有效速率 / 标称速率。",
       "从机拉伸超过标称周期 30% 时主机须降速，否则数据位被误采样。"],
      [("rFnom_kHz", "REAL", "标称时钟 kHz"), ("rStretch_us", "REAL", "从机最大拉伸 μs")],
      [("rFeff_kHz", "REAL", "实际有效时钟 kHz"), ("bOk", "BOOL", "拉伸在容忍范围")],
      """    rFeff_kHz := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rFnom_kHz <= 0.0) OR (rFnom_kHz > 1000.0) THEN
        RETURN;                            // 标称频率越界
    END_IF;
    IF (rStretch_us < 0.0) OR (rStretch_us > 1000.0) THEN
        RETURN;                            // 拉伸时间越界
    END_IF;
    rFeff_kHz := 1.0 / (1.0 / rFnom_kHz / 1000.0 + rStretch_us) / 1000.0;   // 周期相加后取倒数
    bOk := (rFeff_kHz >= 0.7 * rFnom_kHz); // 有效速率不低于标称 70%
""",
      py="1.0/(1.0/rFnom_kHz/1000.0+rStretch_us)/1000.0",
      vec=dict(rFnom_kHz=400.0, rStretch_us=1.0),
      tags=["i2c", "serial", "clock", "stretch"], sid="VS-I2C-STR-01",
      boundary=["标称频率越 (0,1000] kHz、拉伸越 [0,1000] μs 返回 0 且 ok=FALSE",
                "按单周期拉伸估算；连续多周期拉伸须按最坏位累加，本件给出的是平均值口径"],
      example="rF := FC_DL_I2cSerialClockStretchChk(400.0, 1.0, rOut, bOk);"),

    Q("FC_DL_TacacsPacketFrameLenCalc", "DL_Comm", "TACACS+ 报文帧长度",
      ["帧长 = 12（头：版本 1 + 类型 1 + 序号 1 + 标志 1 + 会话 4 + 长度 4）+ 体长度。",
       "帧头长度字段与实际体长度不符时，AAA 认证会被静默丢弃，是运维审计断链的主因。"],
      [("rBody_byte", "REAL", "报文体字节")],
      [("rLen_byte", "REAL", "帧总字节"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBody_byte < 0.0) OR (rBody_byte > 65000.0) THEN
        RETURN;                            // 体长度越界：超 TCP 单段承载
    END_IF;
    rLen_byte := 12.0 + rBody_byte;        // 固定 12 字节头
    bOk := TRUE;""",
      py="12.0+rBody_byte",
      vec=dict(rBody_byte=48.0),
      tags=["tacacs", "frame", "aaa", "审计"], sid="VS-TACACS-LEN-01",
      boundary=["体长度越 [0,65000] 返回 0 且 ok=FALSE",
                "TACACS+ 头部明文、体可加密；加密不影响帧长，但填充会使体长度按 4 字节对齐"],
      example="rL := FC_DL_TacacsPacketFrameLenCalc(48.0, rOut, bOk);"),

    Q("FC_DL_LdapBerFrameLenCalc", "DL_Comm", "LDAP BER 长度编码",
      ["短形式 1 字节；长形式 1 + n 字节（n = ceil(有效位宽/8)）；总长 = 1（标签）+ 长度域 + 内容。",
       "长度编码算错是 LDAP 分页查询失败的首要原因，尤其超过 127 字节时。"],
      [("rContent_byte", "REAL", "内容字节数")],
      [("rBer_byte", "REAL", "BER 编码总字节"), ("bOk", "BOOL", "数据有效")],
      """    rBer_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    iLenBytes := 1;                        // 短形式默认 1 字节
    IF (rContent_byte < 0.0) OR (rContent_byte > 1000000.0) THEN
        RETURN;                            // 内容长度越界
    END_IF;
    IF rContent_byte <= 127.0 THEN
        iLenBytes := 1;                    // 短形式
    ELSIF rContent_byte <= 255.0 THEN
        iLenBytes := 2;                    // 1 长度字节 + 1 计数
    ELSIF rContent_byte <= 65535.0 THEN
        iLenBytes := 3;                    // 2 长度字节 + 1 计数
    ELSE
        iLenBytes := 4;                    // 3 长度字节 + 1 计数
    END_IF;
    rBer_byte := 1.0 + INT_TO_REAL(iLenBytes) + rContent_byte;   // 标签 + 长度域 + 内容
    bOk := TRUE;""",
      locs=[("iLenBytes", "INT", "长度域字节数")],
      py="1.0+(1 if rContent_byte<=127 else (2 if rContent_byte<=255 else (3 if rContent_byte<=65535 else 4)))+rContent_byte",
      vec=dict(rContent_byte=300.0),
      tags=["ldap", "ber", "frame", "asn1"], sid="VS-LDAP-BER-01",
      boundary=["内容长度越 [0,1e6] 返回 0 且 ok=FALSE",
                "只支持确定长度形式；不定长（0x80 + 结束符）在 LDAP 响应中少见但合法，须另分支"],
      example="rB := FC_DL_LdapBerFrameLenCalc(300.0, rOut, bOk);"),

    Q("FC_DL_SaslChallengeFrameLenCalc", "DL_Comm", "SASL 挑战响应帧长度",
      ["帧长 = 4（机制长度 1 + 挑战长度 3 大端）+ 机制名 + 挑战数据。",
       "长度字段为 3 字节大端，按 4 字节解析会错位，导致后续所有绑定失败。"],
      [("rMechLen", "REAL", "机制名字符数"), ("rChallenge_byte", "REAL", "挑战数据字节")],
      [("rLen_byte", "REAL", "帧总字节"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rMechLen < 1.0) OR (rMechLen > 20.0) THEN
        RETURN;                            // 机制名长度越界
    END_IF;
    IF (rChallenge_byte < 0.0) OR (rChallenge_byte > 1000.0) THEN
        RETURN;                            // 挑战数据越界
    END_IF;
    rLen_byte := 4.0 + rMechLen + rChallenge_byte;   // 头 + 机制 + 挑战
    bOk := TRUE;""",
      py="4.0+rMechLen+rChallenge_byte",
      vec=dict(rMechLen=5.0, rChallenge_byte=64.0),
      tags=["sasl", "frame", "auth", "challenge"], sid="VS-SASL-LEN-01",
      boundary=["机制名长度越 [1,20]、挑战数据越 [0,1000] 返回 0 且 ok=FALSE",
                "按 SASL 明文挑战帧；GSSAPI 封装时外层另有 4 字节长度，须叠加"],
      example="rL := FC_DL_SaslChallengeFrameLenCalc(5.0, 64.0, rOut, bOk);"),

    Q("FC_DL_WebsocketFrameMaskCalc", "DL_Comm", "WebSocket 帧头与掩码长度",
      ["帧头 = 2 + 扩展长度（≤125 为 0；≤65535 为 2；更大为 8）+ 掩码 4（客户端发）。",
       "服务端漏算 4 字节掩码是自研网关最常见的解析错位，表现为消息截断。"],
      [("rPayload_byte", "REAL", "载荷字节"), ("rFromClient", "BOOL", "是否客户端发出")],
      [("rHeader_byte", "REAL", "帧头总字节"), ("bOk", "BOOL", "数据有效")],
      """    rHeader_byte := 0.0;                   // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 1048576.0) THEN
        RETURN;                            // 载荷越界
    END_IF;
    rHeader_byte := 2.0;                   // 基础头
    IF rPayload_byte > 125.0 THEN
        IF rPayload_byte <= 65535.0 THEN
            rHeader_byte := rHeader_byte + 2.0;   // 16 位扩展
        ELSE
            rHeader_byte := rHeader_byte + 8.0;   // 64 位扩展
        END_IF;
    END_IF;
    IF rFromClient THEN
        rHeader_byte := rHeader_byte + 4.0;       // 客户端掩码键
    END_IF;
    bOk := TRUE;""",
      py="2.0+(0.0 if rPayload_byte<=125 else (2.0 if rPayload_byte<=65535 else 8.0))+(4.0 if rFromClient else 0.0)",
      vec=dict(rPayload_byte=300.0, rFromClient=True),
      tags=["websocket", "frame", "mask", "掩码键"], sid="VS-WS-HDR-01",
      boundary=["载荷越 [0,1e6] 返回 0 且 ok=FALSE",
                "服务端到客户端不掩码；本件按 RFC6455 客户端必须掩码，服务端帧不加 4 字节"],
      example="rH := FC_DL_WebsocketFrameMaskCalc(300.0, TRUE, rOut, bOk);"),

    Q("FC_DL_ProtobufVarintFrameLenCalc", "DL_Comm", "Protobuf Varint 编码长度",
      ["Varint 每字节承载 7 位，长度 = ceil(有效位宽 / 7)，最小 1 字节。",
       "字段标签与长度都用 Varint，估错 1 字节会让流式解码整体偏移。"],
      [("rValue", "REAL", "待编码无符号整数值")],
      [("rLen_byte", "REAL", "Varint 字节数"), ("bOk", "BOOL", "数据有效")],
      """    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    diV := 0;                              // 局部量初值
    IF (rValue < 0.0) OR (rValue > 2147483647.0) THEN
        RETURN;                            // 值越界：超出 32 位有符号范围
    END_IF;
    diV := REAL_TO_DINT(rValue);           // 转整型
    rLen_byte := 1.0;                      // 最小 1 字节
    WHILE diV > 127 DO
        diV := diV / 128;                  // 每字节 7 位
        rLen_byte := rLen_byte + 1.0;
    END_WHILE;
    bOk := TRUE;""",
      locs=[("diV", "DINT", "整型副本")],
      py="1.0+math.floor(math.log(max(rValue,0)+1e-9,128)) if rValue>0 else 1.0",
      vec=dict(rValue=300000.0),
      tags=["protobuf", "varint", "frame", "序列化"], sid="VS-PB-VARINT-01",
      boundary=["值越 [0,2147483647] 返回 0 且 ok=FALSE",
                "按 32 位有符号；负数为 10 字节定长编码（补码），本件不接受负数"],
      example="rL := FC_DL_ProtobufVarintFrameLenCalc(300000.0, rOut, bOk);"),

    Q("FC_DL_CborHeadFrameLenCalc", "DL_Comm", "CBOR 头字节长度",
      ["附加信息 0~23 时头 1 字节；24/25/26/27 分别追加 1/2/4/8 字节载荷。",
       "CBOR 头长度决定后续解析偏移，物联网紧凑协议中错 1 字节即整包失真。"],
      [("rPayload_byte", "REAL", "载荷字节数")],
      [("rHead_byte", "REAL", "头字节数"), ("bOk", "BOOL", "数据有效")],
      """    rHead_byte := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 4294967295.0) THEN
        RETURN;                            // 载荷越界
    END_IF;
    IF rPayload_byte <= 23.0 THEN
        rHead_byte := 1.0;                 // 内联值
    ELSIF rPayload_byte <= 255.0 THEN
        rHead_byte := 2.0;                 // uint8 长度
    ELSIF rPayload_byte <= 65535.0 THEN
        rHead_byte := 3.0;                 // uint16 长度
    ELSIF rPayload_byte <= 4294967295.0 THEN
        rHead_byte := 5.0;                 // uint32 长度
    END_IF;
    bOk := TRUE;""",
      py="1.0 if rPayload_byte<=23 else (2.0 if rPayload_byte<=255 else (3.0 if rPayload_byte<=65535 else 5.0))",
      vec=dict(rPayload_byte=600.0),
      tags=["cbor", "head", "frame", "序列化"], sid="VS-CBOR-HDR-01",
      boundary=["载荷越 [0,4294967295] 返回 0 且 ok=FALSE",
                "只覆盖主类型 0~3 的长度编码；8 字节长度形式（附加信息 27）未实现，超 4 GB 不适用"],
      example="rH := FC_DL_CborHeadFrameLenCalc(600.0, rOut, bOk);"),

    Q("FC_DL_BsonDocFrameLenCalc", "DL_Comm", "BSON 文档帧长度",
      ["文档总长 = 4（长度前缀）+ Σ 元素字节 + 1（结束符 0x00）。",
       "长度前缀含自身 4 字节，漏算会导致 MongoDB 侧解析拒绝，属典型自研驱动缺陷。"],
      [("rElem_byte", "REAL", "元素字节合计")],
      [("rDoc_byte", "REAL", "文档总字节"), ("bOk", "BOOL", "数据有效")],
      """    rDoc_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rElem_byte <= 0.0) OR (rElem_byte > 16000000.0) THEN
        RETURN;                            // 元素长度越界：接近 16 MB 文档上限
    END_IF;
    rDoc_byte := 4.0 + rElem_byte + 1.0;   // 前缀含自身 + 结束符
    bOk := TRUE;""",
      py="4.0+rElem_byte+1.0",
      vec=dict(rElem_byte=120.0),
      tags=["bson", "doc", "frame", "mongodb"], sid="VS-BSON-DOC-01",
      boundary=["元素长度越 (0,1.6e7] 返回 0 且 ok=FALSE",
                "长度前缀为含自身的总长（非元素长）；写成元素长是最常见的互操作错误"],
      example="rD := FC_DL_BsonDocFrameLenCalc(120.0, rOut, bOk);"),

    Q("FC_DL_MsgpackExtFrameLenCalc", "DL_Comm", "MessagePack 扩展类型帧长度",
      ["fixext1/2/4/8/16 头 2 字节；ext8/16/32 头 3/4/6 字节，均再加类型码 1 字节。",
       "扩展类型用于时间戳与自定义结构，头长算错会使后续数组长度整体错位。"],
      [("rPayload_byte", "REAL", "扩展数据字节")],
      [("rHead_byte", "REAL", "头字节数含类型码"), ("bOk", "BOOL", "数据有效")],
      """    rHead_byte := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 1.0) OR (rPayload_byte > 4294967295.0) THEN
        RETURN;                            // 扩展数据越界
    END_IF;
    IF (rPayload_byte = 1.0) OR (rPayload_byte = 2.0) OR (rPayload_byte = 4.0)
       OR (rPayload_byte = 8.0) OR (rPayload_byte = 16.0) THEN
        rHead_byte := 2.0;                 // fixext：类型码 1 + 长度内联 1
    ELSIF rPayload_byte <= 255.0 THEN
        rHead_byte := 3.0;                 // ext8
    ELSIF rPayload_byte <= 65535.0 THEN
        rHead_byte := 4.0;                 // ext16
    ELSE
        rHead_byte := 6.0;                 // ext32
    END_IF;
    bOk := TRUE;""",
      py="2.0 if rPayload_byte in (1.0,2.0,4.0,8.0,16.0) else (3.0 if rPayload_byte<=255 else (4.0 if rPayload_byte<=65535 else 6.0))",
      vec=dict(rPayload_byte=9.0),
      tags=["msgpack", "ext", "frame", "序列化"], sid="VS-MPK-EXT-01",
      boundary=["扩展数据越 [1,4294967295] 返回 0 且 ok=FALSE",
                "fixext 仅 1/2/4/8/16 四种定长；其余走 ext8/16/32，长度字段本身占 1/2/4 字节"],
      example="rH := FC_DL_MsgpackExtFrameLenCalc(9.0, rOut, bOk);"),
]
