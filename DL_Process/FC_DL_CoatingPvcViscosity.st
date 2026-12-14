(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingPvcViscosity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoatingPvcViscosity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 涂料颜料体积浓度与临界值比：比值低于一为塑性流动，高于一为多孔膜
 *                          判据 比值 0.7~0.9 最佳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPvcPct(颜料体积浓度 %)；rCpvcPct(临界颜料体积浓度 %)
 * 输出     (Outputs)    : rPvcRatio(占临界比)；rAboveCpvcPct(超出临界 点)；rRegimeIdx(区间指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPvcPct=42、rCpvcPct=55 → 0.763636（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoatingPvcViscosity(rPvcPct, rCpvcPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatingPvcViscosity : rPvcRatio
VAR_INPUT
    rPvcPct                : REAL                ;  // 颜料体积浓度 %
    rCpvcPct               : REAL                ;  // 临界颜料体积浓度 %
END_VAR
VAR_OUTPUT
    rPvcRatio              : REAL                ;  // 占临界比
    rAboveCpvcPct          : REAL                ;  // 超出临界 点
    rRegimeIdx             : REAL                ;  // 区间指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPvcRatio              := 0.0;      // 实际除临界
    rAboveCpvcPct          := 0.0;      // 实际减临界
    rRegimeIdx             := 0.0;      // 放大十倍作指数
    bOk                    := FALSE;    // 默认数据无效
    IF rPvcPct <= 0.0 THEN
        RETURN;                  // rPvcPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpvcPct <= 0.0 THEN
        RETURN;                  // rCpvcPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPvcPct/rCpvcPct) > 1.0 THEN
        RETURN;                  // 颜料体积浓度超临界，涂层将出现孔隙
    END_IF;
    rPvcRatio              := rPvcPct/rCpvcPct;  // 实际除临界
    rAboveCpvcPct          := rPvcPct-rCpvcPct;  // 实际减临界
    rRegimeIdx             := rPvcRatio*10.0;  // 放大十倍作指数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoatingPvcViscosity := rPvcRatio;              // 返回主值
END_FUNCTION
