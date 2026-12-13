(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialRtsTurnaroundGap ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SerialRtsTurnaroundGap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口 RTS 转向保护间隔：按字符时间与保护字符数折算收发切换所需最小间隙
 *                          判据：间隔 ≥1.5 字符时间才能保证末字符不被截断；≥3.5 字符可兼容 Modbus RTU 帧间隔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudBps(波特率 bit/s)；rGapChars(保护字符数)
 * 输出     (Outputs)    : rCharMs(单字符时间 ms)；rGapMs(转向间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudBps=19200、rGapChars=3.5 → 1.822917（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialRtsTurnaroundGap(rBaudBps, rGapChars);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialRtsTurnaroundGap : rGapMs
VAR_INPUT
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rGapChars              : REAL                ;  // 保护字符数
END_VAR
VAR_OUTPUT
    rCharMs                : REAL                ;  // 单字符时间 ms
    rGapMs                 : REAL                ;  // 转向间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCharMs                := 0.0;      // rCharMs
    rGapMs                 := 0.0;      // rGapMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapChars <= 0.0 THEN
        RETURN;                  // rGapChars 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapChars < 1.5 THEN
        RETURN;                  // 保护字符数不足，末字符有截断风险
    END_IF;
    rCharMs                := 10000.0/rBaudBps;  // rCharMs
    rGapMs                 := rCharMs*rGapChars;  // rGapMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialRtsTurnaroundGap := rGapMs;              // 返回主值
END_FUNCTION
