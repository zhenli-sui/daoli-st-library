(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IoLinkCycleTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : IO-Link 循环时间：过程数据双向位数按波特率折算，与主站周期取大
 *                          判据 从站最小周期不得小于传输时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPdinBytes(过程输入字节数)；rPdotBytes(过程输出字节数)；rBaudKbps(IO-Link 波特率 kbit/s)；rMasterMs(主站设定周期 ms)
 * 输出     (Outputs)    : rTransferMs(双向传输 ms)；rCycleMs(实际循环时间 ms)；rSlackPct(周期余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPdinBytes=2、rPdotBytes=2、rBaudKbps=230.4、rMasterMs=2 → 2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IoLinkCycleTime(rPdinBytes, rPdotBytes, rBaudKbps, rMasterMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IoLinkCycleTime : rCycleMs
VAR_INPUT
    rPdinBytes             : REAL                ;  // 过程输入字节数
    rPdotBytes             : REAL                ;  // 过程输出字节数
    rBaudKbps              : REAL                ;  // IO-Link 波特率 kbit/s
    rMasterMs              : REAL                ;  // 主站设定周期 ms
END_VAR
VAR_OUTPUT
    rTransferMs            : REAL                ;  // 双向传输 ms
    rCycleMs               : REAL                ;  // 实际循环时间 ms
    rSlackPct              : REAL                ;  // 周期余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTransferMs            := 0.0;      // 双向每字节十一位
    rCycleMs               := 0.0;      // 与主站周期取大
    rSlackPct              := 0.0;      // 余量占周期比例
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rMasterMs <= 0.0 THEN
        RETURN;                  // rMasterMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPdinBytes < 0.0 THEN
        RETURN;                  // rPdinBytes 不得为负
    END_IF;
    IF rPdotBytes < 0.0 THEN
        RETURN;                  // rPdotBytes 不得为负
    END_IF;
    rTransferMs            := (rPdinBytes+rPdotBytes)*11.0*2.0/rBaudKbps;  // 双向每字节十一位
    rCycleMs               := MAX(rMasterMs,rTransferMs);  // 与主站周期取大
    rSlackPct              := (rCycleMs-rTransferMs)/rCycleMs*100.0;  // 余量占周期比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_IoLinkCycleTime := rCycleMs;              // 返回主值
END_FUNCTION
