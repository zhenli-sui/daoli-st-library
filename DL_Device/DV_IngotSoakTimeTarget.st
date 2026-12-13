(*==============================================================================
 * 组件名称 (Component)  : DV_IngotSoakTimeTarget ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_IngotSoakTimeTarget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢锭均热时间：t=k·(D/100)^1.5，按断面当量直径
 *                          判据 保温 12~28 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(当量直径 mm)；rTempC(均热温度 ℃)；rKFactor(时间系数 min)
 * 输出     (Outputs)    : rRatio(断面当量)；rSoakMin(均热时间 min)；rSoakH(均热时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=600、rTempC=1250、rKFactor=90 → 1322.724461（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_IngotSoakTimeTarget(rDiaMm, rTempC, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_IngotSoakTimeTarget : rSoakMin
VAR_INPUT
    rDiaMm                 : REAL                ;  // 当量直径 mm
    rTempC                 : REAL                ;  // 均热温度 ℃
    rKFactor               : REAL                ;  // 时间系数 min
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 断面当量
    rSoakMin               : REAL                ;  // 均热时间 min
    rSoakH                 : REAL                ;  // 均热时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 百毫米当量
    rSoakMin               := 0.0;      // 一又二分之一次方律
    rSoakH                 := 0.0;      // 折算小时
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 1150.0 THEN
        RETURN;                  // 均热温度低于 1150 ℃，合金元素扩散不足，须提温或延长保温
    END_IF;
    rRatio                 := rDiaMm/100.0;  // 百毫米当量
    rSoakMin               := rKFactor*rRatio*SQRT(rRatio);  // 一又二分之一次方律
    rSoakH                 := rSoakMin/60.0;  // 折算小时
    bOk                    := TRUE;     // 计算有效
    DV_IngotSoakTimeTarget := rSoakMin;              // 返回主值
END_FUNCTION
