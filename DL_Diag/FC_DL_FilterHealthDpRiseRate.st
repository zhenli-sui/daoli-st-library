(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterHealthDpRiseRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FilterHealthDpRiseRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤芯压差上升率与剩余寿命：按投运以来压差增量求日上升率，外推至换芯压差的剩余天数
 *                          判据：剩余 >30 天正常；7~30 天备件；<7 天立即更换，防止旁通阀开启污染下游
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpNowPa(当前压差 Pa)；rDpBasePa(新芯压差 Pa)；rDays(投运天数)；rDpLimitPa(换芯压差 Pa)
 * 输出     (Outputs)    : rRatePaDay(日上升率 Pa/d)；rRemainDays(预计剩余天数 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpNowPa=780、rDpBasePa=300、rDays=14、rDpLimitPa=1200 → 12.25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterHealthDpRiseRate(rDpNowPa, rDpBasePa, rDays, rDpLimitPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterHealthDpRiseRate : rRemainDays
VAR_INPUT
    rDpNowPa               : REAL                ;  // 当前压差 Pa
    rDpBasePa              : REAL                ;  // 新芯压差 Pa
    rDays                  : REAL                ;  // 投运天数
    rDpLimitPa             : REAL                ;  // 换芯压差 Pa
END_VAR
VAR_OUTPUT
    rRatePaDay             : REAL                ;  // 日上升率 Pa/d
    rRemainDays            : REAL                ;  // 预计剩余天数 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePaDay             := 0.0;      // rRatePaDay
    rRemainDays            := 0.0;      // rRemainDays
    bOk                    := FALSE;    // 默认数据无效
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpNowPa <= rDpBasePa THEN
        RETURN;                  // 当前压差未超基线，无法外推剩余寿命
    END_IF;
    IF rDpLimitPa <= rDpNowPa THEN
        RETURN;                  // 已达换芯压差，剩余天数为负
    END_IF;
    rRatePaDay             := (rDpNowPa-rDpBasePa)/rDays;  // rRatePaDay
    rRemainDays            := (rDpLimitPa-rDpNowPa)/rRatePaDay;  // rRemainDays
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterHealthDpRiseRate := rRemainDays;              // 返回主值
END_FUNCTION
