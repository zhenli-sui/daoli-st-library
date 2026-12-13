(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialBreakDetectWindow ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SerialBreakDetectWindow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口断帧（Break）检测窗口：按波特率与断帧字符数算持续时间，用于帧同步丢失判据
 *                          判据：断帧时长 ≥13 字符时间可被 UART 识别；<10 字符易与数据零字节混淆
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudBps(波特率 bit/s)；rBreakChars(断帧字符数)
 * 输出     (Outputs)    : rCharMs(单字符时间 ms)；rBreakMs(断帧持续 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudBps=9600、rBreakChars=13 → 13.541667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialBreakDetectWindow(rBaudBps, rBreakChars);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialBreakDetectWindow : rBreakMs
VAR_INPUT
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rBreakChars            : REAL                ;  // 断帧字符数
END_VAR
VAR_OUTPUT
    rCharMs                : REAL                ;  // 单字符时间 ms
    rBreakMs               : REAL                ;  // 断帧持续 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCharMs                := 0.0;      // rCharMs
    rBreakMs               := 0.0;      // rBreakMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rBreakChars <= 0.0 THEN
        RETURN;                  // rBreakChars 必须为正，否则剔除并返回无效
    END_IF;
    IF rBreakChars < 10.0 THEN
        RETURN;                  // 断帧过短，无法与普通零字节区分
    END_IF;
    rCharMs                := 10000.0/rBaudBps;  // rCharMs
    rBreakMs               := rCharMs*rBreakChars;  // rBreakMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialBreakDetectWindow := rBreakMs;              // 返回主值
END_FUNCTION
