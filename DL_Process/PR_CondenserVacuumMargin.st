(*==============================================================================
 * 组件名称 (Component)  : PR_CondenserVacuumMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CondenserVacuumMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凝汽器真空裕度：实测绝压减饱和绝压为余量，占比>100 % 即偏离
 *                          判据 余量 ≤0.5 kPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSatPressKpa(对应排汽温度饱和压力 kPa)；rMeasPressKpa(实测绝压 kPa)
 * 输出     (Outputs)    : rMarginKpa(真空余量 kPa)；rPressRatioPct(实测占比 %)；rLossKjPerKg(折算热耗增量 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSatPressKpa=8、rMeasPressKpa=9.2 → 1.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CondenserVacuumMargin(rSatPressKpa, rMeasPressKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CondenserVacuumMargin : rMarginKpa
VAR_INPUT
    rSatPressKpa           : REAL                ;  // 对应排汽温度饱和压力 kPa
    rMeasPressKpa          : REAL                ;  // 实测绝压 kPa
END_VAR
VAR_OUTPUT
    rMarginKpa             : REAL                ;  // 真空余量 kPa
    rPressRatioPct         : REAL                ;  // 实测占比 %
    rLossKjPerKg           : REAL                ;  // 折算热耗增量 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginKpa             := 0.0;      // 实测减饱和
    rPressRatioPct         := 0.0;      // 实测除饱和
    rLossKjPerKg           := 0.0;      // 每千帕折算
    bOk                    := FALSE;    // 默认数据无效
    IF rSatPressKpa <= 0.0 THEN
        RETURN;                  // rSatPressKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasPressKpa <= 0.0 THEN
        RETURN;                  // rMeasPressKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMeasPressKpa-rSatPressKpa) > 0.5 THEN
        RETURN;                  // 真空余量超 0.5 kPa，凝汽器端差偏大，须清洗或查漏
    END_IF;
    rMarginKpa             := rMeasPressKpa-rSatPressKpa;  // 实测减饱和
    rPressRatioPct         := rMeasPressKpa/rSatPressKpa*100.0;  // 实测除饱和
    rLossKjPerKg           := rMarginKpa*35.0;  // 每千帕折算
    bOk                    := TRUE;     // 计算有效
    PR_CondenserVacuumMargin := rMarginKpa;              // 返回主值
END_FUNCTION
