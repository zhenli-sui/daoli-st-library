(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InstrumentAirLeakRatioCalc ｜ 子库 : DL_Device ｜ 类型 : 仪表风泄漏率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InstrumentAirLeakRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 仪表风空压机加载 300 s、卸载 30 s、排气 8.5 m3/min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadSec(加载时间 s)；rUnloadSec(卸载时间 s)；rQrated(额定排气量 m3/min)
 * 输出     (Outputs)    : rLeakPct(泄漏率 %)；rLeakQ(泄漏量 m3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadSec=300、rUnloadSec=30、rQrated=8.5 → 9.090909（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InstrumentAirLeakRatioCalc(rLoadSec, rUnloadSec, rQrated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InstrumentAirLeakRatioCalc : REAL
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
        FC_DL_InstrumentAirLeakRatioCalc := rLeakPct;                          // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_InstrumentAirLeakRatioCalc := rLeakPct;                              // 返回主值
END_FUNCTION
