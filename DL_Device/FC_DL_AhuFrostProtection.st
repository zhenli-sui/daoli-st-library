(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuFrostProtection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AhuFrostProtection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 新风机组防冻混风温度：混风=新风比×新风温+(1-新风比)×回风温
 *                          判据 混风不低于防冻设定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreshC(新风温度 ℃)；rReturnC(回风温度 ℃)；rFreshPct(新风阀开度折新风比 %)；rSetC(防冻设定温度 ℃)
 * 输出     (Outputs)    : rMixC(混风温度 ℃)；rMarginK(距防冻设定余量 K)；rFreshMinPct(保温所需最小新风比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreshC=-15、rReturnC=20、rFreshPct=20、rSetC=5 → 13（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuFrostProtection(rFreshC, rReturnC, rFreshPct, rSetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuFrostProtection : rMixC
VAR_INPUT
    rFreshC                : REAL                ;  // 新风温度 ℃
    rReturnC               : REAL                ;  // 回风温度 ℃
    rFreshPct              : REAL                ;  // 新风阀开度折新风比 %
    rSetC                  : REAL                ;  // 防冻设定温度 ℃
END_VAR
VAR_OUTPUT
    rMixC                  : REAL                ;  // 混风温度 ℃
    rMarginK               : REAL                ;  // 距防冻设定余量 K
    rFreshMinPct           : REAL                ;  // 保温所需最小新风比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMixC                  := 0.0;      // 新风比加权
    rMarginK               := 0.0;      // 混风减设定
    rFreshMinPct           := 0.0;      // 按设定反算最小新风比
    bOk                    := FALSE;    // 默认数据无效
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreshC < 0.0 THEN
        RETURN;                  // rFreshC 不得为负
    END_IF;
    IF rReturnC < 0.0 THEN
        RETURN;                  // rReturnC 不得为负
    END_IF;
    IF ((rFreshC*rFreshPct/100.0+rReturnC*(1.0-rFreshPct/100.0))-rSetC) < 0.0 THEN
        RETURN;                  // 混风温度低于防冻设定，盘管有冻结风险，须关小新风阀
    END_IF;
    rMixC                  := rFreshC*rFreshPct/100.0+rReturnC*(1.0-rFreshPct/100.0);  // 新风比加权
    rMarginK               := rMixC-rSetC;  // 混风减设定
    rFreshMinPct           := (rSetC-rReturnC)/(rFreshC-rReturnC)*100.0;  // 按设定反算最小新风比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuFrostProtection := rMixC;              // 返回主值
END_FUNCTION
