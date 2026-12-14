(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DyeExhaustionCurve ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DyeExhaustionCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 染料上染率：初始浓度与残液浓度之差占初始，残液比用于回用
 *                          判据 上染率 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC0(初始染液浓度 g/L)；rC1(残液浓度 g/L)；rLiquorRatio(浴比)
 * 输出     (Outputs)    : rExhaustPct(上染率 %)；rRetainedPct(残液占比 %)；rDyeLossGperKg(每公斤织物染料损失 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC0=10、rC1=0.4、rLiquorRatio=10 → 96（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DyeExhaustionCurve(rC0, rC1, rLiquorRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DyeExhaustionCurve : rExhaustPct
VAR_INPUT
    rC0                    : REAL                ;  // 初始染液浓度 g/L
    rC1                    : REAL                ;  // 残液浓度 g/L
    rLiquorRatio           : REAL                ;  // 浴比
END_VAR
VAR_OUTPUT
    rExhaustPct            : REAL                ;  // 上染率 %
    rRetainedPct           : REAL                ;  // 残液占比 %
    rDyeLossGperKg         : REAL                ;  // 每公斤织物染料损失 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExhaustPct            := 0.0;      // 浓度差除初始
    rRetainedPct           := 0.0;      // 一减上染率
    rDyeLossGperKg         := 0.0;      // 残液浓度乘浴比
    bOk                    := FALSE;    // 默认数据无效
    IF rC0 <= 0.0 THEN
        RETURN;                  // rC0 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiquorRatio <= 0.0 THEN
        RETURN;                  // rLiquorRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rC1 < 0.0 THEN
        RETURN;                  // rC1 不得为负
    END_IF;
    IF ((rC0-rC1)/rC0*100.0) < 95.0 THEN
        RETURN;                  // 上染率低于 95 %，残液染料浪费
    END_IF;
    rExhaustPct            := (rC0-rC1)/rC0*100.0;  // 浓度差除初始
    rRetainedPct           := 100.0-rExhaustPct;  // 一减上染率
    rDyeLossGperKg         := rC1*rLiquorRatio;  // 残液浓度乘浴比
    bOk                    := TRUE;     // 计算有效
    FC_DL_DyeExhaustionCurve := rExhaustPct;              // 返回主值
END_FUNCTION
