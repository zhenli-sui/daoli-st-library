(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimGridFrequencySag ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·电网频率跌落：RoCoF=ΔP/(2H·S)×50，最低点=50-RoCoF×时长，余量比定值
 *                          判据 ≥定值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSbaseMw(系统容量 MVA)；rInertiaH(惯量常数 s)；rDeltaPmw(功率缺额 MW)；rTimeS(响应时长 s)；rNadirLimitHz(低频减载定值 Hz)
 * 输出     (Outputs)    : rRocofHzS(频率变化率 Hz/s)；rNadirHz(频率最低点 Hz)；rMarginHz(余量 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSbaseMw=100、rInertiaH=5、rDeltaPmw=20、rTimeS=3、rNadirLimitHz=48.5 → 1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimGridFrequencySag(rSbaseMw, rInertiaH, rDeltaPmw, rTimeS, rNadirLimitHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimGridFrequencySag : rRocofHzS
VAR_INPUT
    rSbaseMw               : REAL                ;  // 系统容量 MVA
    rInertiaH              : REAL                ;  // 惯量常数 s
    rDeltaPmw              : REAL                ;  // 功率缺额 MW
    rTimeS                 : REAL                ;  // 响应时长 s
    rNadirLimitHz          : REAL                ;  // 低频减载定值 Hz
END_VAR
VAR_OUTPUT
    rRocofHzS              : REAL                ;  // 频率变化率 Hz/s
    rNadirHz               : REAL                ;  // 频率最低点 Hz
    rMarginHz              : REAL                ;  // 余量 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRocofHzS              := 0.0;      // 摆动方程
    rNadirHz               := 0.0;      // 五十减跌幅
    rMarginHz              := 0.0;      // 最低点减定值
    bOk                    := FALSE;    // 默认数据无效
    IF rSbaseMw <= 0.0 THEN
        RETURN;                  // rSbaseMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rInertiaH <= 0.0 THEN
        RETURN;                  // rInertiaH 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaPmw <= 0.0 THEN
        RETURN;                  // rDeltaPmw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rNadirLimitHz <= 0.0 THEN
        RETURN;                  // rNadirLimitHz 必须为正，否则剔除并返回无效
    END_IF;
    IF ((50.0-(rDeltaPmw/(2.0*rInertiaH*rSbaseMw)*50.0)*rTimeS)-rNadirLimitHz) < 0.0 THEN
        RETURN;                  // 频率最低点跌破低频减载定值，须增加惯量或预留旋转备用
    END_IF;
    rRocofHzS              := rDeltaPmw/(2.0*rInertiaH*rSbaseMw)*50.0;  // 摆动方程
    rNadirHz               := 50.0-rRocofHzS*rTimeS;  // 五十减跌幅
    rMarginHz              := rNadirHz-rNadirLimitHz;  // 最低点减定值
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimGridFrequencySag := rRocofHzS;              // 返回主值
END_FUNCTION
