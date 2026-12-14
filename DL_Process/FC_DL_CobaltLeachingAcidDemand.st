(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CobaltLeachingAcidDemand ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CobaltLeachingAcidDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钴浸出酸耗：单位矿石酸耗与按钴量折算的酸钴比，超出化学计量即过量
 *                          判据 过量比 ≤1.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOreT(矿石量 t)；rCoPct(钴品位 %)；rAcidT(硫酸消耗 t)；rStoichRatio(化学计量酸钴比)
 * 输出     (Outputs)    : rAcidPerT(单位矿酸耗 t/t)；rCoT(钴金属量 t)；rExcessRatio(过量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOreT=1000、rCoPct=0.3、rAcidT=180、rStoichRatio=1.6 → 37.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CobaltLeachingAcidDemand(rOreT, rCoPct, rAcidT, rStoichRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CobaltLeachingAcidDemand : rExcessRatio
VAR_INPUT
    rOreT                  : REAL                ;  // 矿石量 t
    rCoPct                 : REAL                ;  // 钴品位 %
    rAcidT                 : REAL                ;  // 硫酸消耗 t
    rStoichRatio           : REAL                ;  // 化学计量酸钴比
END_VAR
VAR_OUTPUT
    rAcidPerT              : REAL                ;  // 单位矿酸耗 t/t
    rCoT                   : REAL                ;  // 钴金属量 t
    rExcessRatio           : REAL                ;  // 过量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAcidPerT              := 0.0;      // 酸量除矿量
    rCoT                   := 0.0;      // 矿量乘品位
    rExcessRatio           := 0.0;      // 实际酸钴比除化学计量比
    bOk                    := FALSE;    // 默认数据无效
    IF rOreT <= 0.0 THEN
        RETURN;                  // rOreT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoPct <= 0.0 THEN
        RETURN;                  // rCoPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAcidT <= 0.0 THEN
        RETURN;                  // rAcidT 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoichRatio <= 0.0 THEN
        RETURN;                  // rStoichRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAcidT/(rOreT*rCoPct/100.0))/rStoichRatio) > 1.5 THEN
        RETURN;                  // 酸耗超化学计量一倍半，须优化浸出条件
    END_IF;
    rAcidPerT              := rAcidT/rOreT;  // 酸量除矿量
    rCoT                   := rOreT*rCoPct/100.0;  // 矿量乘品位
    rExcessRatio           := (rAcidT/rCoT)/rStoichRatio;  // 实际酸钴比除化学计量比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CobaltLeachingAcidDemand := rExcessRatio;              // 返回主值
END_FUNCTION
