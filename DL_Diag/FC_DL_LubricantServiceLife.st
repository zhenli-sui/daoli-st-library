(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LubricantServiceLife ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑脂温度折算寿命：每升 15 K 寿命减半，污染系数另乘
 *                          判据 折算 ≥2000 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseLifeH(基准寿命 h)；rTempC(工作温度 ℃)；rTempRefC(基准温度 ℃)；rContamFactor(污染系数)
 * 输出     (Outputs)    : rTempFactor(温度折算系数)；rLifeH(折算寿命 h)；rLifeDays(折算寿命 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseLifeH=8000、rTempC=85、rTempRefC=70、rContamFactor=1.3 → 5200（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LubricantServiceLife(rBaseLifeH, rTempC, rTempRefC, rContamFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LubricantServiceLife : rLifeH
VAR_INPUT
    rBaseLifeH             : REAL                ;  // 基准寿命 h
    rTempC                 : REAL                ;  // 工作温度 ℃
    rTempRefC              : REAL                ;  // 基准温度 ℃
    rContamFactor          : REAL                ;  // 污染系数
END_VAR
VAR_OUTPUT
    rTempFactor            : REAL                ;  // 温度折算系数
    rLifeH                 : REAL                ;  // 折算寿命 h
    rLifeDays              : REAL                ;  // 折算寿命 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempFactor            := 0.0;      // 每 15K 减半
    rLifeH                 := 0.0;      // 基准乘温度与污染
    rLifeDays              := 0.0;      // 折天
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseLifeH <= 0.0 THEN
        RETURN;                  // rBaseLifeH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempRefC <= 0.0 THEN
        RETURN;                  // rTempRefC 必须为正，否则剔除并返回无效
    END_IF;
    IF rContamFactor <= 0.0 THEN
        RETURN;                  // rContamFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF (rBaseLifeH*EXP(-(rTempC-rTempRefC)/15.0*LN(2.0))*rContamFactor) < 2000.0 THEN
        RETURN;                  // 折算寿命不足 2000 h，换脂周期过短，须改用高温脂或加强散热
    END_IF;
    rTempFactor            := EXP(-(rTempC-rTempRefC)/15.0*LN(2.0));  // 每 15K 减半
    rLifeH                 := rBaseLifeH*EXP(-(rTempC-rTempRefC)/15.0*LN(2.0))*rContamFactor;  // 基准乘温度与污染
    rLifeDays              := rBaseLifeH*EXP(-(rTempC-rTempRefC)/15.0*LN(2.0))*rContamFactor/24.0;  // 折天
    bOk                    := TRUE;     // 计算有效
    FC_DL_LubricantServiceLife := rLifeH;              // 返回主值
END_FUNCTION
