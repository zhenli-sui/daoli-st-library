(*==============================================================================
 * 组件名称 (Component)  : SafetyReactionChainMsDp ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-SafetyReactionChainMsDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·安全功能总响应时间 T_resp=T_sensor+T_logic+T_actuator+T_bus（急停/安全门回路反应链预算校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出传感与逻辑耗时 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTsens(PROFIBUS DP·传感器响应 ms)；rTlogic(PROFIBUS DP·安全逻辑扫描 ms)；rTact(PROFIBUS DP·执行器动作 ms)；rTbus(PROFIBUS DP·安全总线时延 ms)
 * 输出     (Outputs)    : rY(安全链总响应时间 ms)；rAux(传感与逻辑耗时 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTsens=12.5772、rTlogic=41.2873、rTact=72.5914、rTbus=25.0471 → 151.503（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SafetyReactionChainMsDp(rTsens, rTlogic, rTact, rTbus);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SafetyReactionChainMsDp : rY
VAR_INPUT
    rTsens                 : REAL                ;  // PROFIBUS DP·传感器响应 ms
    rTlogic                : REAL                ;  // PROFIBUS DP·安全逻辑扫描 ms
    rTact                  : REAL                ;  // PROFIBUS DP·执行器动作 ms
    rTbus                  : REAL                ;  // PROFIBUS DP·安全总线时延 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 安全链总响应时间 ms
    rAux                   : REAL                ;  // 传感与逻辑耗时 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 安全链总响应时间 ms 初值
    rAux                   := 0.0;     // 传感与逻辑耗时 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTsens <= 0.0 THEN
        RETURN;                  // rTsens 必须为正，否则剔除并返回无效
    END_IF;
    IF rTlogic <= 0.0 THEN
        RETURN;                  // rTlogic 必须为正，否则剔除并返回无效
    END_IF;
    IF rTact <= 0.0 THEN
        RETURN;                  // rTact 必须为正，否则剔除并返回无效
    END_IF;
    IF rTbus <= 0.0 THEN
        RETURN;                  // rTbus 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTsens+rTlogic+rTact+rTbus;  // rY
    rAux                   := rTsens+rTlogic;  // rAux
    bOk                    := TRUE;     // 计算有效
    SafetyReactionChainMsDp := rY;              // 返回主值
END_FUNCTION
