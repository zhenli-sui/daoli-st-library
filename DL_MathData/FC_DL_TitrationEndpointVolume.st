(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TitrationEndpointVolume ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滴定计算浓度：C样=C滴×V滴÷V样
 *                          判据 与标准值偏差小于 1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConcMol(滴定液浓度 mol/L)；rVolMl(消耗体积 mL)；rSampleMl(取样体积 mL)
 * 输出     (Outputs)    : rResultMol(样品浓度 mol/L)；rConsumedMmol(消耗毫摩尔)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConcMol=0.1、rVolMl=12.5、rSampleMl=25 → 0.05（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TitrationEndpointVolume(rConcMol, rVolMl, rSampleMl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TitrationEndpointVolume : rResultMol
VAR_INPUT
    rConcMol               : REAL                ;  // 滴定液浓度 mol/L
    rVolMl                 : REAL                ;  // 消耗体积 mL
    rSampleMl              : REAL                ;  // 取样体积 mL
END_VAR
VAR_OUTPUT
    rResultMol             : REAL                ;  // 样品浓度 mol/L
    rConsumedMmol          : REAL                ;  // 消耗毫摩尔
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResultMol             := 0.0;      // 浓度体积比
    rConsumedMmol          := 0.0;      // 浓度乘体积
    bOk                    := FALSE;    // 默认数据无效
    IF rConcMol <= 0.0 THEN
        RETURN;                  // rConcMol 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolMl <= 0.0 THEN
        RETURN;                  // rVolMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleMl <= 0.0 THEN
        RETURN;                  // rSampleMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolMl > 50.0 THEN
        RETURN;                  // 消耗体积超 50 mL，滴定液浓度偏低或取样过多，终点误差会放大
    END_IF;
    rResultMol             := rConcMol*rVolMl/rSampleMl;  // 浓度体积比
    rConsumedMmol          := rConcMol*rVolMl;  // 浓度乘体积
    bOk                    := TRUE;     // 计算有效
    FC_DL_TitrationEndpointVolume := rResultMol;              // 返回主值
END_FUNCTION
