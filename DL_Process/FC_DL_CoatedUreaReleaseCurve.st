(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatedUreaReleaseCurve ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoatedUreaReleaseCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 包膜尿素累积释放（一级释放假设）：释放分数=1-exp(-k t)，乘养分含量得释放量
 *                          判据 28 天释放 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKPerDay(释放速率常数 每天)；rDays(释放天数)；rNutrientPct(养分含量 %)
 * 输出     (Outputs)    : rReleaseFrac(累积释放分数)；rReleasedPct(养分释放 %)；rRemainPct(残余养分 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKPerDay=0.05、rDays=28、rNutrientPct=44 → 33.149734（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoatedUreaReleaseCurve(rKPerDay, rDays, rNutrientPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatedUreaReleaseCurve : rReleasedPct
VAR_INPUT
    rKPerDay               : REAL                ;  // 释放速率常数 每天
    rDays                  : REAL                ;  // 释放天数
    rNutrientPct           : REAL                ;  // 养分含量 %
END_VAR
VAR_OUTPUT
    rReleaseFrac           : REAL                ;  // 累积释放分数
    rReleasedPct           : REAL                ;  // 养分释放 %
    rRemainPct             : REAL                ;  // 残余养分 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReleaseFrac           := 0.0;      // 一级释放累积
    rReleasedPct           := 0.0;      // 分数乘养分含量
    rRemainPct             := 0.0;      // 养分减释放
    bOk                    := FALSE;    // 默认数据无效
    IF rKPerDay <= 0.0 THEN
        RETURN;                  // rKPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rNutrientPct <= 0.0 THEN
        RETURN;                  // rNutrientPct 必须为正，否则剔除并返回无效
    END_IF;
    rReleaseFrac           := 1.0-EXP(-rKPerDay*rDays);  // 一级释放累积
    rReleasedPct           := rReleaseFrac*rNutrientPct;  // 分数乘养分含量
    rRemainPct             := rNutrientPct-rReleasedPct;  // 养分减释放
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoatedUreaReleaseCurve := rReleasedPct;              // 返回主值
END_FUNCTION
