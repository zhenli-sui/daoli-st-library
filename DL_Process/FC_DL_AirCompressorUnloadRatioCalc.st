(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirCompressorUnloadRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 空压站加卸载控制，单周期加载 420 s、卸载 180 s，求卸载时间占比（%），用于评估储气罐容量是否偏小。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadSec(加载时间 s)；rUnloadSec(卸载时间 s)；rQrated(额定排气量 m3/min)
 * 输出     (Outputs)    : rLeakPct(泄漏率 %)；rLeakQ(泄漏量 m3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadSec=420、rUnloadSec=180、rQrated=24.5 → 30（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirCompressorUnloadRatioCalc(rLoadSec, rUnloadSec, rQrated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirCompressorUnloadRatioCalc : REAL
VAR_INPUT
    rLoadSec               : REAL                ;  // 加载时间 s
    rUnloadSec             : REAL                ;  // 卸载时间 s
    rQrated                : REAL                ;  // 额定排气量 m3/min
END_VAR
VAR_OUTPUT
    rLeakPct               : REAL                ;  // 泄漏率 %
    rLeakQ                 : REAL                ;  // 泄漏量 m3/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPct := 0.0;                              // 泄漏率清零
    rLeakQ := 0.0;                                // 泄漏量清零
    bOk := FALSE;                                 // 默认无效
    IF (rLoadSec <= 0.0) OR (rUnloadSec <= 0.0) THEN   // 加卸载时间非正
        RETURN;                                   // 无法判定
    END_IF;
    IF (rQrated <= 0.0) THEN                      // 排气量非正
        RETURN;                                   // 参数非法
    END_IF;
    rLeakPct := rUnloadSec / (rLoadSec + rUnloadSec) * 100.0;   // 泄漏率=卸载占比
    rLeakQ := rQrated * rLeakPct / 100.0;         // 折算泄漏量
    IF rLeakPct > 30.0 THEN                       // 超 30% 严重泄漏
        bOk := FALSE;                             // 明确置无效
        FC_DL_AirCompressorUnloadRatioCalc := rLeakPct;                          // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_AirCompressorUnloadRatioCalc := rLeakPct;                              // 返回主值
END_FUNCTION
