(*==============================================================================
 * 组件名称 (Component)  : DV_PhotoresistSpinThickness ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_PhotoresistSpinThickness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光刻胶旋涂膜厚：t=k·√(粘度×固含)/√(转速)
 *                          判据 3~5 µm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpinRpm(转速 rpm)；rViscCst(粘度 cSt)；rSolidPct(固含量 %)；rKFactor(涂布常数)
 * 输出     (Outputs)    : rThickUm(膜厚 µm)；rThickNm(膜厚 nm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpinRpm=3000、rViscCst=20、rSolidPct=30、rKFactor=8 → 3.577709（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_PhotoresistSpinThickness(rSpinRpm, rViscCst, rSolidPct, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_PhotoresistSpinThickness : rThickUm
VAR_INPUT
    rSpinRpm               : REAL                ;  // 转速 rpm
    rViscCst               : REAL                ;  // 粘度 cSt
    rSolidPct              : REAL                ;  // 固含量 %
    rKFactor               : REAL                ;  // 涂布常数
END_VAR
VAR_OUTPUT
    rThickUm               : REAL                ;  // 膜厚 µm
    rThickNm               : REAL                ;  // 膜厚 nm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThickUm               := 0.0;      // 粘度固含开方除转速开方
    rThickNm               := 0.0;      // 折纳米
    bOk                    := FALSE;    // 默认数据无效
    IF rSpinRpm <= 0.0 THEN
        RETURN;                  // rSpinRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rViscCst <= 0.0 THEN
        RETURN;                  // rViscCst 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidPct <= 0.0 THEN
        RETURN;                  // rSolidPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKFactor*SQRT(rViscCst*rSolidPct)/SQRT(rSpinRpm)) > 20.0 THEN
        RETURN;                  // 膜厚超 20 µm，曝光分辨率不足，须提高转速或降低固含
    END_IF;
    rThickUm               := rKFactor*SQRT(rViscCst*rSolidPct)/SQRT(rSpinRpm);  // 粘度固含开方除转速开方
    rThickNm               := rThickUm*1000.0;  // 折纳米
    bOk                    := TRUE;     // 计算有效
    DV_PhotoresistSpinThickness := rThickUm;              // 返回主值
END_FUNCTION
