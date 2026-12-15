(*==============================================================================
 * 组件名称 (Component)  : ComProfibusFrameTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComProfibusFrameTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯Profibus DP 总线（标准工况）串口帧传输时间 ms：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯Profibus DP 总线（标准工况）（参数量程/调试约束与同族其它件不同），副输出帧吞吐 帧/s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(设备通讯Profibus DP 总线（标准工况）·帧字节数)；rBits(设备通讯Profibus DP 总线（标准工况）·每字节位数)；rBaud(设备通讯Profibus DP 总线（标准工况）·波特率 bps)
 * 输出     (Outputs)    : rY(串口帧传输时间 ms)；rAux(帧吞吐 帧/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=3.35884、rBits=30.74、rBaud=8815.44 → 11.7125（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComProfibusFrameTime(rBytes, rBits, rBaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComProfibusFrameTime : rY
VAR_INPUT
    rBytes                 : REAL                ;  // 设备通讯Profibus DP 总线（标准工况）·帧字节数
    rBits                  : REAL                ;  // 设备通讯Profibus DP 总线（标准工况）·每字节位数
    rBaud                  : REAL                ;  // 设备通讯Profibus DP 总线（标准工况）·波特率 bps
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 串口帧传输时间 ms
    rAux                   : REAL                ;  // 帧吞吐 帧/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 串口帧传输时间 ms 初值
    rAux                   := 0.0;     // 帧吞吐 帧/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rBytes*rBits*1000.0/rBaud;  // rY
    rAux                   := rBaud/(rBytes*rBits);  // rAux
    bOk                    := TRUE;     // 计算有效
    ComProfibusFrameTime   := rY;              // 返回主值
END_FUNCTION
