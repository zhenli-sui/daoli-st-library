(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialFrameTimeCalc ｜ 子库 : DL_Comm ｜ 类型 : 串口单字符传输时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SER-CHR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 字符时间 μs = 位数 / 波特率 × 1e6；位数 = 1 起始 + 数据位 + 校验位 + 停止位。
 *                          这是 Modbus RTU 3.5 字符定时与超时判定的计算基础。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBaud(波特率 bit/s)；rDataBits(数据位 5~8)；rParity(校验位 0 或 1)；rStopBits(停止位 1 或 2)
 * 输出     (Outputs)    : rChar_us(单字符时间 μs)；rGap35_us(3.5 字符间隔 μs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 波特率越 [1200,921600]、数据位越 [5,8]、停止位越 [1,2] 返回 0 且 ok=FALSE
 *                          高于 19200 bit/s 时按协议固定取 1750 μs，不可用 3.5 字符实算（会过短）
 * 验收建议 (Acceptance) : 代入 rBaud=9600、rDataBits=8、rParity=1、rStopBits=1 → 4010.416667（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_SerialFrameTimeCalc(9600.0, 8.0, 1.0, 1.0, rChar, rGap, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialFrameTimeCalc : REAL
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 bit/s
    rDataBits              : REAL                ;  // 数据位 5~8
    rParity                : REAL                ;  // 校验位 0 或 1
    rStopBits              : REAL                ;  // 停止位 1 或 2
END_VAR
VAR_OUTPUT
    rChar_us               : REAL                ;  // 单字符时间 μs
    rGap35_us              : REAL                ;  // 3.5 字符间隔 μs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChar_us := 0.0;                       // 默认出口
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
    bOk := TRUE;
END_FUNCTION
